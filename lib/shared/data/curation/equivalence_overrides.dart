import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import '../../../core/utils/search_normalizer.dart';

/// Pharmacist-reviewed adjustments to equivalence matching for the bundled
/// drug catalog.
///
/// Two knobs are supported:
/// * `excluded` — brands (or active-ingredient names) that must never appear as
///   an alternative, e.g. a mis-parsed product or one a pharmacist flagged.
/// * `preferred` — for a given active-ingredient set, the brand to surface
///   first among its equivalents.
const String kEquivalenceOverridesAsset = 'assets/mock/equivalence_overrides.json';

/// A preferred brand for a specific active-ingredient set.
class EquivalenceGroup {
  const EquivalenceGroup({
    required this.ingredients,
    required this.preferredBrand,
  });

  /// Normalised (space-stripped) active-ingredient names.
  final Set<String> ingredients;

  /// The brand to surface first for this active-ingredient set.
  final String preferredBrand;
}

/// Curated equivalence adjustments loaded from the bundled asset.
class EquivalenceOverrides {
  const EquivalenceOverrides({
    this.excluded = const <String>{},
    this.groups = const <EquivalenceGroup>[],
  });

  /// Brands to exclude, normalised with spaces kept (e.g. `nan milk`).
  final Set<String> excluded;

  /// Preferred-brand mappings keyed by active-ingredient set.
  final List<EquivalenceGroup> groups;

  static const EquivalenceOverrides empty = EquivalenceOverrides();

  bool get isEmpty => excluded.isEmpty && groups.isEmpty;

  /// Whether a medicine with [name] and [ingredientNames] must never be shown
  /// as an alternative.
  bool isExcluded({
    required String name,
    required Iterable<String> ingredientNames,
  }) {
    if (excluded.isEmpty) {
      return false;
    }
    final String spacedName = normalizeSearch(name, keepSpaces: true);
    final Set<String> ingredients = {
      for (final ingredient in ingredientNames) normalizeSearch(ingredient),
    };
    for (final entry in excluded) {
      if (_matchesName(spacedName, entry)) {
        return true;
      }
      if (ingredients.contains(entry.replaceAll(' ', ''))) {
        return true;
      }
    }
    return false;
  }

  /// The preferred brand for [ingredientNames], or null when none is configured.
  EquivalenceGroup? groupFor(Iterable<String> ingredientNames) {
    final key = _ingredientKey(ingredientNames);
    if (key.isEmpty) {
      return null;
    }
    for (final group in groups) {
      if (_ingredientKey(group.ingredients) == key) {
        return group;
      }
    }
    return null;
  }

  static String _ingredientKey(Iterable<String> names) {
    final list = <String>[
      for (final name in names)
        if (normalizeSearch(name).isNotEmpty) normalizeSearch(name),
    ]..sort();
    return list.join('|');
  }

  static bool _matchesName(String spacedName, String entry) {
    return spacedName == entry ||
        spacedName.startsWith('$entry ') ||
        spacedName.endsWith(' $entry') ||
        spacedName.contains(' $entry ');
  }

  static EquivalenceOverrides parse(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      return EquivalenceOverrides.empty;
    }

    final excluded = <String>{};
    final excludedRaw = decoded['excluded'];
    if (excludedRaw is List) {
      for (final item in excludedRaw) {
        if (item is String) {
          final key = normalizeSearch(item, keepSpaces: true);
          if (key.isNotEmpty) {
            excluded.add(key);
          }
        }
      }
    }

    final groups = <EquivalenceGroup>[];
    final preferredRaw = decoded['preferred'];
    if (preferredRaw is List) {
      for (final item in preferredRaw) {
        if (item is! Map) {
          continue;
        }
        final Object? brand = item['brand'];
        final Object? ingredients = item['ingredients'];
        if (brand is! String || brand.trim().isEmpty || ingredients is! List) {
          continue;
        }
        final names = <String>[
          for (final name in ingredients)
            if (name is String && name.trim().isNotEmpty) name.trim(),
        ];
        if (names.isEmpty) {
          continue;
        }
        final normalised = {
          for (final name in names)
            if (normalizeSearch(name).isNotEmpty) normalizeSearch(name),
        };
        if (normalised.isEmpty) {
          continue;
        }
        groups.add(
          EquivalenceGroup(
            ingredients: normalised,
            preferredBrand: brand.trim(),
          ),
        );
      }
    }

    return EquivalenceOverrides(excluded: excluded, groups: groups);
  }
}

/// Loads [EquivalenceOverrides] from the bundled curation asset. Returns
/// [EquivalenceOverrides.empty] on any failure.
Future<EquivalenceOverrides> loadEquivalenceOverrides({
  AssetBundle? bundle,
}) async {
  try {
    final raw =
        await (bundle ?? rootBundle).loadString(kEquivalenceOverridesAsset);
    return EquivalenceOverrides.parse(raw);
  } catch (_) {
    return EquivalenceOverrides.empty;
  }
}
