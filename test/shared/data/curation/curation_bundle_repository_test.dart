import 'package:flutter_test/flutter_test.dart';
import 'package:wafra/shared/data/curation/curation_bundle.dart';
import 'package:wafra/shared/data/curation/curation_bundle_repository.dart';

void main() {
  group('CurationBundleRepository', () {
    test('starts from bundled data when offline', () async {
      final cache = _MemoryCache();
      final api = _FakeApi(null);
      final repository = _repository(api, cache);

      final initial = await repository.loadInitial();
      final refreshed = await repository.refresh();

      expect(initial.bundleVersion, 1);
      expect(refreshed.rxOverrides.isEmpty, isFalse);
      expect(api.requestedVersions, [1]);
      expect(cache.payload, isNull);
    });

    test('uses a valid newer cached bundle without fetching', () async {
      final cache = _MemoryCache();
      final payload = _payload(2);
      cache.payload = payload;
      cache.metadata = {
        'bundle_version': 2,
        'schema_version': 1,
        'checksum': CurationBundleSnapshot.checksumFor(payload),
        'failed_attempts': 0,
      };
      final api = _FakeApi(null);
      final repository = _repository(api, cache);

      final initial = await repository.loadInitial();

      expect(initial.bundleVersion, 2);
      expect(api.requestedVersions, isEmpty);
    });

    test('applies and caches a valid newer server bundle', () async {
      final payload = _payload(2);
      final api = _FakeApi(_response(2, payload));
      final cache = _MemoryCache();
      final repository = _repository(api, cache);
      await repository.loadInitial();

      final next = await repository.refresh();

      expect(next.bundleVersion, 2);
      expect(cache.payload, payload);
      expect(cache.metadata?['bundle_version'], 2);
      expect(api.requestedVersions, [1]);
    });

    test('ignores an older server bundle', () async {
      final api = _FakeApi(_response(1, _payload(1)));
      final repository = _repository(api, _MemoryCache());
      await repository.loadInitial();

      final current = await repository.refresh();

      expect(current.bundleVersion, 1);
    });

    test('rejects checksum mismatch and preserves current data', () async {
      final response = _response(2, _payload(2), checksum: 'bad');
      final repository = _repository(_FakeApi(response), _MemoryCache());
      await repository.loadInitial();

      final current = await repository.refresh();

      expect(current.bundleVersion, 1);
    });

    test(
      'rejects an unsupported schema without replacing current data',
      () async {
        final payload = _payload(2, schemaVersion: 2);
        final repository = _repository(
          _FakeApi(_response(2, payload, schemaVersion: 2)),
          _MemoryCache(),
        );
        await repository.loadInitial();

        final current = await repository.refresh();

        expect(current.bundleVersion, 1);
      },
    );

    test('discards a corrupt cache and uses bundled data', () async {
      final cache = _MemoryCache()
        ..payload = _payload(2)
        ..metadata = {
          'bundle_version': 2,
          'schema_version': 1,
          'checksum': 'corrupt',
          'failed_attempts': 0,
        };

      final current = await _repository(_FakeApi(null), cache).loadInitial();

      expect(current.bundleVersion, 1);
      expect(cache.payload, isNull);
      expect(cache.metadata, isNull);
    });
  });
}

CurationBundleRepository _repository(_FakeApi api, _MemoryCache cache) =>
    CurationBundleRepository(
      api: api,
      cache: cache,
      loadBundledRx: () async =>
          '{"version":1,"otc":["PANADOL"],"prescription_only":[]}',
      loadBundledEquivalence: () async =>
          '{"version":1,"excluded":[],"preferred":[]}',
      clock: () => DateTime.utc(2026, 1, 1),
    );

CurationBundleResponse _response(
  int version,
  String payload, {
  int schemaVersion = 1,
  String? checksum,
}) => CurationBundleResponse(
  bundleVersion: version,
  schemaVersion: schemaVersion,
  payloadText: payload,
  checksum: checksum ?? CurationBundleSnapshot.checksumFor(payload),
  publishedAt: null,
  upToDate: false,
);

String _payload(int version, {int schemaVersion = 1}) =>
    '{"bundle_version":$version,"schema_version":$schemaVersion,'
    '"rx_overrides":{"version":$version,"otc":["PANADOL"],"prescription_only":[]},'
    '"equivalence_overrides":{"version":$version,"excluded":[],"preferred":[]}}';

class _FakeApi implements CurationBundleApi {
  _FakeApi(this.response);

  final CurationBundleResponse? response;
  final requestedVersions = <int>[];

  @override
  Future<CurationBundleResponse?> fetch(
    int clientVersion,
    Duration timeout,
  ) async {
    requestedVersions.add(clientVersion);
    return response;
  }
}

class _MemoryCache implements CurationBundleCache {
  String? payload;
  Map<String, dynamic>? metadata;

  @override
  Future<String?> readPayload() async => payload;

  @override
  Future<Map<String, dynamic>?> readMetadata() async => metadata;

  @override
  Future<void> writeBundle(
    String payload,
    Map<String, Object?> metadata,
  ) async {
    this.payload = payload;
    this.metadata = Map<String, dynamic>.from(metadata);
  }

  @override
  Future<void> writeMetadata(Map<String, Object?> metadata) async {
    this.metadata = Map<String, dynamic>.from(metadata);
  }

  @override
  Future<void> deleteBundle() async {
    payload = null;
    metadata = null;
  }
}
