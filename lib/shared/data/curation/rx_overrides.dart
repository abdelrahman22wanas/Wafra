import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import '../../../core/utils/search_normalizer.dart';
import '../../models/enums.dart';

/// Curated prescription-status overrides for the bundled drug catalog.
///
/// The dataset carries no OTC/prescription flag, so every medicine defaults to
/// [RxStatus.unknown] and is never shown as OTC. This file lists the brands a
/// pharmacist has reviewed; anything not listed stays unknown and safe.
const String kRxOverridesAsset = 'assets/mock/rx_overrides.json';

/// Brand → prescription status, resolved by a normalised brand prefix match so
/// a single entry (e.g. `PANADOL`) covers a whole family (`PANADOL EXTRA`).
///
/// The longest matching entry wins, which lets a specific product override its
/// family default.
class RxOverrides {
  const RxOverrides(this._entries);

  /// Brand key (normalised, spaces kept) → status.
  final Map<String, RxStatus> _entries;

  static const RxOverrides empty = RxOverrides(<String, RxStatus>{});

  bool get isEmpty => _entries.isEmpty;

  /// The curated status for [brand], or [RxStatus.unknown] when not listed.
  RxStatus statusFor(String brand) {
    final String norm = normalizeSearch(brand, keepSpaces: true);
    if (norm.isEmpty) {
      return RxStatus.unknown;
    }
    String? best;
    for (final key in _entries.keys) {
      if (norm == key || norm.startsWith('$key ')) {
        if (best == null || key.length > best.length) {
          best = key;
        }
      }
    }
    return best == null ? RxStatus.unknown : _entries[best]!;
  }

  /// Builds the override map from a brand list per status.
  factory RxOverrides.fromLists({
    List<String> otc = const [],
    List<String> prescriptionOnly = const [],
  }) {
    final entries = <String, RxStatus>{};
    void addAll(List<String> brands, RxStatus status) {
      for (final brand in brands) {
        final key = normalizeSearch(brand, keepSpaces: true);
        if (key.isNotEmpty) {
          entries[key] = status;
        }
      }
    }

    // OTC first, then prescription-only overwrites: an entry in both lists is
    // treated as prescription-only (the safer assumption).
    addAll(otc, RxStatus.otc);
    addAll(prescriptionOnly, RxStatus.prescriptionOnly);
    return RxOverrides(entries);
  }

  static RxOverrides parse(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      return RxOverrides.empty;
    }
    return RxOverrides.fromLists(
      otc: _stringList(decoded['otc']),
      prescriptionOnly: _stringList(decoded['prescription_only']),
    );
  }

  static List<String> _stringList(Object? value) {
    if (value is! List) {
      return const [];
    }
    return [
      for (final item in value)
        if (item is String && item.trim().isNotEmpty) item.trim(),
    ];
  }
}

/// Loads [RxOverrides] from the bundled curation asset. Returns
/// [RxOverrides.empty] on any failure so the app never blocks on curation.
Future<RxOverrides> loadRxOverrides({AssetBundle? bundle}) async {
  try {
    final raw = await (bundle ?? rootBundle).loadString(kRxOverridesAsset);
    return RxOverrides.parse(raw);
  } catch (_) {
    return RxOverrides.empty;
  }
}
