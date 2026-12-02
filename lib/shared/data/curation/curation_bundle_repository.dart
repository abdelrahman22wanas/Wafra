import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';

import '../../../core/config/env.dart';
import 'curation_bundle.dart';
import 'equivalence_overrides.dart';
import 'rx_overrides.dart';

const curationBundleCacheFileName = 'curation_bundle_v1.json';

class CurationBundleResponse {
  const CurationBundleResponse({
    required this.bundleVersion,
    required this.schemaVersion,
    required this.payloadText,
    required this.checksum,
    required this.publishedAt,
    required this.upToDate,
  });

  final int? bundleVersion;
  final int? schemaVersion;
  final String? payloadText;
  final String? checksum;
  final DateTime? publishedAt;
  final bool upToDate;
}

abstract interface class CurationBundleApi {
  Future<CurationBundleResponse?> fetch(int clientVersion, Duration timeout);
}

abstract interface class CurationBundleCache {
  Future<String?> readPayload();
  Future<Map<String, dynamic>?> readMetadata();
  Future<void> writeBundle(String payload, Map<String, Object?> metadata);
  Future<void> writeMetadata(Map<String, Object?> metadata);
  Future<void> deleteBundle();
}

class FileCurationBundleCache implements CurationBundleCache {
  FileCurationBundleCache({Future<Directory> Function()? directory})
    : _directory = directory ?? getApplicationSupportDirectory;

  final Future<Directory> Function() _directory;

  Future<File> get _bundleFile async => File(
    '${(await _directory()).path}${Platform.pathSeparator}'
    '$curationBundleCacheFileName',
  );

  Future<File> get _metadataFile async =>
      File('${(await _bundleFile).path}.meta');

  @override
  Future<String?> readPayload() async {
    try {
      final file = await _bundleFile;
      return await file.readAsString();
    } on FileSystemException {
      return null;
    }
  }

  @override
  Future<Map<String, dynamic>?> readMetadata() async {
    try {
      final raw = await (await _metadataFile).readAsString();
      final decoded = jsonDecode(raw);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } on Object {
      return null;
    }
  }

  @override
  Future<void> writeBundle(
    String payload,
    Map<String, Object?> metadata,
  ) async {
    final bundle = await _bundleFile;
    final meta = await _metadataFile;
    await _atomicWrite(bundle, utf8.encode(payload));
    await _atomicWrite(meta, utf8.encode(jsonEncode(metadata)));
  }

  @override
  Future<void> writeMetadata(Map<String, Object?> metadata) async {
    await _atomicWrite(await _metadataFile, utf8.encode(jsonEncode(metadata)));
  }

  @override
  Future<void> deleteBundle() async {
    final bundle = await _bundleFile;
    final metadata = await _metadataFile;
    if (await bundle.exists()) {
      await bundle.delete();
    }
    if (await metadata.exists()) {
      await metadata.delete();
    }
  }

  Future<void> _atomicWrite(File target, List<int> bytes) async {
    await target.parent.create(recursive: true);
    final temporary = File('${target.path}.tmp');
    try {
      await temporary.writeAsBytes(bytes, flush: true);
      await temporary.rename(target.path);
    } finally {
      if (await temporary.exists()) {
        await temporary.delete();
      }
    }
  }
}

class SupabaseCurationBundleApi implements CurationBundleApi {
  SupabaseCurationBundleApi({
    required this.projectUrl,
    required this.anonKey,
    HttpClient? httpClient,
  }) : _httpClient = httpClient ?? HttpClient();

  factory SupabaseCurationBundleApi.fromEnvironment({HttpClient? httpClient}) =>
      SupabaseCurationBundleApi(
        projectUrl: Env.curationSupabaseUrl,
        anonKey: Env.curationSupabaseAnonKey,
        httpClient: httpClient,
      );

  final String projectUrl;
  final String anonKey;
  final HttpClient _httpClient;

  bool get isConfigured => projectUrl.isNotEmpty && anonKey.isNotEmpty;

  @override
  Future<CurationBundleResponse?> fetch(
    int clientVersion,
    Duration timeout,
  ) async {
    if (!isConfigured) return null;

    final base = Uri.parse(projectUrl);
    if (base.scheme != 'https') {
      throw const FormatException('Curation endpoint must use HTTPS');
    }
    final uri = base.replace(
      path: '/rest/v1/rpc/curation_bundle',
      query: null,
      fragment: null,
    );
    final request = await _httpClient.postUrl(uri).timeout(timeout);
    request.headers
      ..set('apikey', anonKey)
      ..set(HttpHeaders.authorizationHeader, 'Bearer $anonKey')
      ..set(HttpHeaders.contentTypeHeader, 'application/json')
      ..set(HttpHeaders.acceptHeader, 'application/json');
    request.write(jsonEncode({'p_client_version': clientVersion}));
    final response = await request.close().timeout(timeout);
    final bodyBytes = await response
        .fold<List<int>>(<int>[], (bytes, chunk) {
          if (bytes.length + chunk.length > 1024 * 1024) {
            throw const FormatException('Curation response exceeds 1 MB');
          }
          bytes.addAll(chunk);
          return bytes;
        })
        .timeout(timeout);
    final body = utf8.decode(bodyBytes);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException(
        'Curation request failed (${response.statusCode})',
        uri: uri,
      );
    }
    final decoded = jsonDecode(body);
    if (decoded is! List || decoded.isEmpty || decoded.first is! Map) {
      throw const FormatException('Invalid curation RPC response');
    }
    final row = Map<String, dynamic>.from(decoded.first as Map);
    final upToDate = row['up_to_date'];
    final version = row['bundle_version'];
    final schema = row['schema_version'];
    final payload = row['payload_text'];
    final checksum = row['checksum'];
    final publishedAt = row['published_at'];
    if (upToDate is! bool ||
        (version != null && version is! int) ||
        (schema != null && schema is! int) ||
        (payload != null && payload is! String) ||
        (checksum != null && checksum is! String) ||
        (publishedAt != null && publishedAt is! String)) {
      throw const FormatException('Invalid curation RPC row');
    }
    return CurationBundleResponse(
      bundleVersion: version as int?,
      schemaVersion: schema as int?,
      payloadText: payload as String?,
      checksum: checksum as String?,
      publishedAt: publishedAt is String
          ? DateTime.tryParse(publishedAt)?.toUtc()
          : null,
      upToDate: upToDate,
    );
  }

  void close() => _httpClient.close(force: true);
}

class CurationBundleRepository {
  CurationBundleRepository({
    required CurationBundleApi api,
    required CurationBundleCache cache,
    Future<String> Function()? loadBundledRx,
    Future<String> Function()? loadBundledEquivalence,
    DateTime Function()? clock,
    Random? random,
    this.requestTimeout = const Duration(seconds: 3),
  }) : _api = api,
       _cache = cache,
       _loadBundledRx =
           loadBundledRx ?? (() => rootBundle.loadString(kRxOverridesAsset)),
       _loadBundledEquivalence =
           loadBundledEquivalence ??
           (() => rootBundle.loadString(kEquivalenceOverridesAsset)),
       _clock = clock ?? DateTime.now,
       _random = random ?? Random();

  final CurationBundleApi _api;
  final CurationBundleCache _cache;
  final Future<String> Function() _loadBundledRx;
  final Future<String> Function() _loadBundledEquivalence;
  final DateTime Function() _clock;
  final Random _random;
  final Duration requestTimeout;

  CurationBundleSnapshot? _current;
  CurationBundleMetadata? _metadata;
  Future<CurationBundleSnapshot>? _refreshing;

  Future<CurationBundleSnapshot> loadInitial() async {
    final rx = await _loadBundledRx()
        .then(RxOverrides.parse)
        .onError((Object _, StackTrace _) => RxOverrides.empty);
    final equivalence = await _loadBundledEquivalence()
        .then(EquivalenceOverrides.parse)
        .onError((Object _, StackTrace _) => EquivalenceOverrides.empty);
    final bundled = CurationBundleSnapshot.bundled(
      rxOverrides: rx,
      equivalenceOverrides: equivalence,
    );
    _current = bundled;

    String? raw;
    Map<String, dynamic>? metadataJson;
    try {
      raw = await _cache.readPayload();
      metadataJson = await _cache.readMetadata();
    } on Object {
      return bundled;
    }
    if (metadataJson == null) return bundled;
    try {
      final metadata = CurationBundleMetadata.fromJson(metadataJson);
      _metadata = metadata;
      if (raw == null) return bundled;
      final cached = CurationBundleSnapshot.parse(
        payloadText: raw,
        expectedBundleVersion: metadata.bundleVersion,
        expectedSchemaVersion: metadata.schemaVersion,
        checksum: metadata.checksum,
        publishedAt: metadata.publishedAt,
      );
      if (cached.bundleVersion > bundled.bundleVersion) {
        _current = cached;
      }
    } on Object {
      _metadata = null;
      try {
        await _cache.deleteBundle();
      } on Object {
        // A failed cache cleanup must not prevent the bundled fallback.
      }
    }
    return _current!;
  }

  Future<CurationBundleSnapshot> refresh() {
    return _refreshing ??= _refresh().whenComplete(() => _refreshing = null);
  }

  Future<CurationBundleSnapshot> _refresh() async {
    final current = _current ?? await loadInitial();
    final now = _clock().toUtc();
    final previous = _metadata;
    if (!_isRetryAllowed(now, previous)) return current;

    final attempted = (previous ?? _emptyMetadata()).copyWith(
      lastAttemptAt: now,
    );
    _metadata = attempted;
    await _writeMetadata(attempted);

    try {
      final response = await _api
          .fetch(current.bundleVersion, requestTimeout)
          .timeout(requestTimeout);
      if (response == null || response.upToDate) {
        final checked = attempted.copyWith(failedAttempts: 0);
        _metadata = checked;
        await _writeMetadata(checked);
        return current;
      }
      final version = response.bundleVersion;
      final schema = response.schemaVersion;
      final payload = response.payloadText;
      final checksum = response.checksum;
      if (version == null ||
          schema == null ||
          payload == null ||
          checksum == null) {
        throw const FormatException('Incomplete curation bundle response');
      }
      if (version <= current.bundleVersion) {
        final checked = attempted.copyWith(failedAttempts: 0);
        _metadata = checked;
        await _writeMetadata(checked);
        return current;
      }
      final next = CurationBundleSnapshot.parse(
        payloadText: payload,
        expectedBundleVersion: version,
        expectedSchemaVersion: schema,
        checksum: checksum,
        publishedAt: response.publishedAt,
      );
      final metadata = CurationBundleMetadata(
        bundleVersion: next.bundleVersion,
        schemaVersion: next.schemaVersion,
        checksum: checksum,
        publishedAt: next.publishedAt,
        lastAttemptAt: now,
        failedAttempts: 0,
      );
      await _cache.writeBundle(payload, metadata.toJson());
      _metadata = metadata;
      _current = next;
      return next;
    } on Object {
      final failed = attempted.copyWith(
        failedAttempts: attempted.failedAttempts + 1,
      );
      _metadata = failed;
      await _writeMetadata(failed);
      return current;
    }
  }

  bool _isRetryAllowed(DateTime now, CurationBundleMetadata? metadata) {
    final lastAttempt = metadata?.lastAttemptAt;
    if (lastAttempt == null) return true;
    final failures = metadata!.failedAttempts;
    if (failures == 0) {
      return now.difference(lastAttempt) >= const Duration(hours: 24);
    }
    const delays = [
      Duration(hours: 1),
      Duration(hours: 6),
      Duration(hours: 24),
    ];
    final base = delays[min(failures - 1, delays.length - 1)];
    final jitter = 0.9 + _random.nextDouble() * 0.2;
    return now.difference(lastAttempt) >= base * jitter;
  }

  CurationBundleMetadata _emptyMetadata() => const CurationBundleMetadata(
    bundleVersion: kBundledCurationVersion,
    schemaVersion: kCurationSchemaVersion,
    checksum: '',
    publishedAt: null,
    lastAttemptAt: null,
    failedAttempts: 0,
  );

  Future<void> _writeMetadata(CurationBundleMetadata metadata) async {
    try {
      await _cache.writeMetadata(metadata.toJson());
    } on Object {
      // Cache metadata is best-effort; bundled and in-memory curation remain safe.
    }
  }
}
