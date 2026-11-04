import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

/// One curated, high-demand product shown under "Common medicines" on Home.
///
/// The curated list lives in `assets/mock/top_medicines.json` and is resolved
/// against the bundled catalog at runtime by brand name, so it stays valid when
/// the underlying dataset is rebuilt.
class TopMedicine {
  const TopMedicine({
    required this.name,
    this.category,
    this.rx = false,
  });

  /// Brand name used to resolve the product in the catalog (English brand).
  final String name;

  /// Coarse therapeutic grouping (e.g. `fever_pain`, `antibiotics`). Display
  /// only; not used for matching.
  final String? category;

  /// True when the product is generally prescription-only.
  final bool rx;

  factory TopMedicine.fromJson(Map<String, Object?> json) {
    return TopMedicine(
      name: (json['name'] as String? ?? '').trim(),
      category: json['category'] as String?,
      rx: json['rx'] == true,
    );
  }
}

const String kTopMedicinesAsset = 'assets/mock/top_medicines.json';

/// Loads and parses the curated list of common medicines.
Future<List<TopMedicine>> loadTopMedicines({AssetBundle? bundle}) async {
  final raw = await (bundle ?? rootBundle).loadString(kTopMedicinesAsset);
  final decoded = jsonDecode(raw);
  if (decoded is! Map || decoded['medicines'] is! List) {
    return const [];
  }
  return [
    for (final entry in decoded['medicines'] as List)
      if (entry is Map<String, dynamic>)
        TopMedicine(
          name: (entry['name'] as String?)?.trim() ?? '',
          category: entry['category'] as String?,
          rx: entry['rx'] == true,
        ),
  ].where((entry) => entry.name.isNotEmpty).toList();
}
