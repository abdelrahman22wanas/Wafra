import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../../core/utils/search_normalizer.dart';
import 'equivalence_overrides.dart';
import 'rx_overrides.dart';

const int kCurationSchemaVersion = 1;
const int kBundledCurationVersion = 1;

/// A complete, validated pair of curation overrides.
///
/// The app swaps this object as one unit so an invalid Rx section can never be
/// combined with a newer equivalence section (or vice versa).
class CurationBundleSnapshot {
  const CurationBundleSnapshot({
    required this.bundleVersion,
    required this.schemaVersion,
    required this.publishedAt,
    required this.checksum,
    required this.payloadText,
    required this.rxOverrides,
    required this.equivalenceOverrides,
  });

  factory CurationBundleSnapshot.bundled({
    required RxOverrides rxOverrides,
    required EquivalenceOverrides equivalenceOverrides,
  }) => CurationBundleSnapshot(
    bundleVersion: kBundledCurationVersion,
    schemaVersion: kCurationSchemaVersion,
    publishedAt: null,
    checksum: null,
    payloadText: null,
    rxOverrides: rxOverrides,
    equivalenceOverrides: equivalenceOverrides,
  );

  final int bundleVersion;
  final int schemaVersion;
  final DateTime? publishedAt;
  final String? checksum;
  final String? payloadText;
  final RxOverrides rxOverrides;
  final EquivalenceOverrides equivalenceOverrides;

  static String checksumFor(String payloadText) =>
      sha256.convert(utf8.encode(payloadText)).toString();

  /// Parses and strictly validates the whole payload before producing either
  /// parser result. Unknown optional keys are ignored by the existing parsers.
  factory CurationBundleSnapshot.parse({
    required String payloadText,
    required int expectedBundleVersion,
    required int expectedSchemaVersion,
    required String checksum,
    DateTime? publishedAt,
  }) {
    if (checksumFor(payloadText).toLowerCase() != checksum.toLowerCase()) {
      throw const FormatException('Curation bundle checksum mismatch');
    }

    final decoded = jsonDecode(payloadText);
    if (decoded is! Map) {
      throw const FormatException('Curation bundle must be a JSON object');
    }
    final payload = Map<String, dynamic>.from(decoded);
    final bundleVersion = _requiredInt(payload, 'bundle_version');
    final schemaVersion = _requiredInt(payload, 'schema_version');
    if (bundleVersion != expectedBundleVersion) {
      throw const FormatException('Curation bundle version mismatch');
    }
    if (schemaVersion != expectedSchemaVersion ||
        schemaVersion != kCurationSchemaVersion) {
      throw const FormatException('Unsupported curation schema version');
    }

    final rx = _requiredObject(payload, 'rx_overrides');
    final equivalence = _requiredObject(payload, 'equivalence_overrides');
    if (_requiredInt(rx, 'version') != bundleVersion ||
        _requiredInt(equivalence, 'version') != bundleVersion) {
      throw const FormatException('Curation section version mismatch');
    }

    final otc = _requiredStringList(rx, 'otc');
    final prescriptionOnly = _requiredStringList(rx, 'prescription_only');
    final otcKeys = otc.map(_normaliseKey).toSet();
    final prescriptionKeys = prescriptionOnly.map(_normaliseKey).toSet();
    if (otcKeys.any((key) => key.isEmpty) ||
        prescriptionKeys.any((key) => key.isEmpty) ||
        otcKeys.length != otc.length ||
        prescriptionKeys.length != prescriptionOnly.length ||
        otcKeys.intersection(prescriptionKeys).isNotEmpty) {
      throw const FormatException('Invalid prescription override groups');
    }

    final excluded = _requiredStringList(equivalence, 'excluded');
    final excludedKeys = excluded.map(_normaliseKey).toSet();
    if (excludedKeys.any((key) => key.isEmpty) ||
        excludedKeys.length != excluded.length) {
      throw const FormatException('Duplicate excluded equivalence keys');
    }
    final preferred = equivalence['preferred'];
    if (preferred is! List) {
      throw const FormatException('Preferred equivalences must be a list');
    }
    final preferredKeys = <String>{};
    for (final item in preferred) {
      if (item is! Map) {
        throw const FormatException('Invalid preferred equivalence group');
      }
      final brand = item['brand'];
      final ingredients = item['ingredients'];
      if (brand is! String ||
          brand.trim().isEmpty ||
          ingredients is! List ||
          ingredients.isEmpty ||
          ingredients.any(
            (value) => value is! String || value.trim().isEmpty,
          )) {
        throw const FormatException('Invalid preferred equivalence group');
      }
      final preferredBrandKey = _normaliseKey(brand);
      if (preferredBrandKey.isEmpty ||
          excludedKeys.contains(preferredBrandKey)) {
        throw const FormatException('Preferred brand is also excluded');
      }
      final normalisedIngredients =
          ingredients
              .cast<String>()
              .map((value) => normalizeSearch(value))
              .toList();
      final ingredientKey = normalisedIngredients.toSet().toList()..sort();
      if (ingredientKey.isEmpty ||
          ingredientKey.any((value) => value.isEmpty) ||
          ingredientKey.length != normalisedIngredients.length ||
          !preferredKeys.add(ingredientKey.join('|'))) {
        throw const FormatException('Duplicate preferred equivalence group');
      }
    }

    return CurationBundleSnapshot(
      bundleVersion: bundleVersion,
      schemaVersion: schemaVersion,
      publishedAt: publishedAt ?? _optionalDate(payload['published_at']),
      checksum: checksum,
      payloadText: payloadText,
      rxOverrides: RxOverrides.parse(jsonEncode(rx)),
      equivalenceOverrides: EquivalenceOverrides.parse(jsonEncode(equivalence)),
    );
  }

  static int _requiredInt(Map<String, dynamic> object, String key) {
    final value = object[key];
    if (value is! int || value < 1) {
      throw FormatException('Invalid curation field: $key');
    }
    return value;
  }

  static Map<String, dynamic> _requiredObject(
    Map<String, dynamic> object,
    String key,
  ) {
    final value = object[key];
    if (value is! Map) {
      throw FormatException('Invalid curation field: $key');
    }
    return Map<String, dynamic>.from(value);
  }

  static List<String> _requiredStringList(
    Map<String, dynamic> object,
    String key,
  ) {
    final value = object[key];
    if (value is! List ||
        value.any((item) => item is! String || item.trim().isEmpty)) {
      throw FormatException('Invalid curation field: $key');
    }
    return value.cast<String>().map((item) => item.trim()).toList();
  }

  static String _normaliseKey(String value) =>
      normalizeSearch(value, keepSpaces: true);

  static DateTime? _optionalDate(Object? value) =>
      value is String ? DateTime.tryParse(value)?.toUtc() : null;
}

class CurationBundleMetadata {
  const CurationBundleMetadata({
    required this.bundleVersion,
    required this.schemaVersion,
    required this.checksum,
    required this.publishedAt,
    required this.lastAttemptAt,
    required this.failedAttempts,
  });

  final int bundleVersion;
  final int schemaVersion;
  final String checksum;
  final DateTime? publishedAt;
  final DateTime? lastAttemptAt;
  final int failedAttempts;

  Map<String, Object?> toJson() => {
    'bundle_version': bundleVersion,
    'schema_version': schemaVersion,
    'checksum': checksum,
    'published_at': publishedAt?.toUtc().toIso8601String(),
    'last_attempt_at': lastAttemptAt?.toUtc().toIso8601String(),
    'failed_attempts': failedAttempts,
  };

  factory CurationBundleMetadata.fromJson(Map<String, dynamic> json) {
    final bundleVersion = json['bundle_version'];
    final schemaVersion = json['schema_version'];
    final checksum = json['checksum'];
    final failedAttempts = json['failed_attempts'] ?? 0;
    if (bundleVersion is! int ||
        schemaVersion is! int ||
        checksum is! String ||
        failedAttempts is! int ||
        failedAttempts < 0) {
      throw const FormatException('Invalid curation cache metadata');
    }
    return CurationBundleMetadata(
      bundleVersion: bundleVersion,
      schemaVersion: schemaVersion,
      checksum: checksum,
      publishedAt: CurationBundleSnapshot._optionalDate(json['published_at']),
      lastAttemptAt: CurationBundleSnapshot._optionalDate(
        json['last_attempt_at'],
      ),
      failedAttempts: failedAttempts,
    );
  }

  CurationBundleMetadata copyWith({
    DateTime? lastAttemptAt,
    int? failedAttempts,
  }) => CurationBundleMetadata(
    bundleVersion: bundleVersion,
    schemaVersion: schemaVersion,
    checksum: checksum,
    publishedAt: publishedAt,
    lastAttemptAt: lastAttemptAt ?? this.lastAttemptAt,
    failedAttempts: failedAttempts ?? this.failedAttempts,
  );
}
