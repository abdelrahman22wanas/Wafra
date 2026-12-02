import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/constants.dart';
import '../../core/utils/search_normalizer.dart';
import '../domain/medicine_matching.dart';
import '../domain/ranking.dart';
import '../domain/stock_types.dart';
import '../models/medicine.dart';
import '../models/stock_update.dart';
import 'catalog_repository.dart';
import 'catalog_repository_factory.dart';
import 'curation/curation_bundle.dart';
import 'curation/curation_bundle_providers.dart';
import 'curation/equivalence_overrides.dart';
import 'curation/top_medicines.dart';
import 'sqlite_catalog_repository.dart';

/// Current user location. Phase 1 uses the mock city centre; later phases
/// replace this with GPS-sourced coordinates.
final userLocationProvider = Provider<GeoPoint>((ref) {
  return kMockCityCenter;
});

const _anonymousInstallIdKey = 'anonymous_install_id';

/// A stable, anonymous per-install id (never the phone number or any account
/// detail). Used only to enforce the one-report-per-record-per-day limit on
/// patient reports.
final anonymousInstallIdProvider = FutureProvider<String>((ref) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(_anonymousInstallIdKey);
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }
    final generated = _generateInstallId();
    await prefs.setString(_anonymousInstallIdKey, generated);
    return generated;
  } catch (_) {
    // Best-effort: fall back to a per-session id so reporting still works.
    return _generateInstallId();
  }
});

String _generateInstallId() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}

/// The catalog data source: the bundled Egyptian drug database (CC0) for
/// medicines, with clearly-labelled mock pharmacies and stock. Override in
/// tests with [MockCatalogRepository].
final Provider<CatalogRepository> catalogRepositoryProvider =
    Provider<CatalogRepository>((ref) {
  final repository = createCatalogRepository();
  void applyBundle(CurationBundleSnapshot bundle) {
    if (repository is SqliteCatalogRepository) {
      repository.updateRxOverrides(bundle.rxOverrides);
      ref.invalidate(allMedicinesProvider);
    }
  }

  ref.read(curationBundleProvider).whenData(applyBundle);
  ref.listen(curationBundleProvider, (previous, next) {
    next.whenData(applyBundle);
  });
  return repository;
});

/// Pharmacist-reviewed equivalence amendments (exclusions + preferred brand).
/// Loaded from `assets/mock/equivalence_overrides.json`; empty on failure.
final equivalenceOverridesProvider = FutureProvider<EquivalenceOverrides>(
  (ref) => ref.watch(
    curationBundleProvider.selectAsync(
      (bundle) => bundle.equivalenceOverrides,
    ),
  ),
);

final FutureProvider<List<Medicine>> allMedicinesProvider =
    FutureProvider<List<Medicine>>((ref) {
  return ref.watch(catalogRepositoryProvider).allMedicines();
});

/// Maximum number of curated "common medicines" shown on the home tab.
const int kCommonMedicinesLimit = 8;

/// A curated, de-duplicated slice of common medicines for the home tab.
///
/// Resolved from `assets/mock/top_medicines.json` against the bundled catalog,
/// so the home screen never has to load the full 25k-row catalog.
final commonMedicinesProvider = FutureProvider<List<Medicine>>((ref) async {
  final repo = ref.watch(catalogRepositoryProvider);
  final entries = await loadTopMedicines();
  final seen = <String>{};
  final result = <Medicine>[];
  for (final entry in entries) {
    final matches = await repo.searchMedicines(entry.name);
    if (matches.isEmpty) {
      continue;
    }
    final match = matches.first;
    if (seen.add(match.id)) {
      result.add(match);
    }
    if (result.length >= kCommonMedicinesLimit) {
      break;
    }
  }
  return result;
});

final medicineByIdProvider = FutureProvider.family<Medicine?, String>((
  ref,
  id,
) {
  return ref.watch(catalogRepositoryProvider).medicineById(id);
});

final allPharmaciesProvider = FutureProvider<List<Pharmacy>>((ref) {
  ref.watch(hoursVersionProvider);
  return ref.watch(catalogRepositoryProvider).allPharmacies();
});

final pharmacyByIdProvider = FutureProvider.family<Pharmacy?, String>((
  ref,
  id,
) {
  ref.watch(hoursVersionProvider);
  return ref.watch(catalogRepositoryProvider).pharmacyById(id);
});

/// Monotonic version counter bumped whenever a new stock report is recorded.
/// Providers that produce stock-derived values watch it to invalidate.
class StockVersionController extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state = state + 1;
}

final stockVersionProvider = NotifierProvider<StockVersionController, int>(
  StockVersionController.new,
);

/// Monotonic version counter bumped whenever pharmacist-edited opening hours
/// change. Providers that return pharmacies watch it so the patient side picks
/// up the new schedule (the repository overlays the stored hours).
class HoursVersionController extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state = state + 1;
}

final hoursVersionProvider = NotifierProvider<HoursVersionController, int>(
  HoursVersionController.new,
);

/// Every pharmacy with the latest report for [medicineId].
///
/// Watched by ranking and search so they refresh after a portal submission.
final stockCandidatesProvider =
    FutureProvider.family<List<StockCandidate>, String>((ref, medicineId) {
      ref.watch(stockVersionProvider);
      ref.watch(hoursVersionProvider);
      return ref
          .watch(catalogRepositoryProvider)
          .stockCandidatesFor(medicineId);
    });

/// Pharmacies ranked for [medicineId] against the current user location.
final rankedPharmaciesProvider =
    FutureProvider.family<List<RankedPharmacy>, String>((ref, medicineId) {
      final entries =
          ref.watch(stockCandidatesProvider(medicineId)).value ?? const [];
      final anchor = ref.watch(userLocationProvider);
      final now = DateTime.now();
      return rankStockEntries(entries: entries, anchor: anchor, now: now);
    });

/// The most recent report for one (pharmacy, medicine) pair.
typedef MedicineStockKey = ({String pharmacyId, String medicineId});

final latestUpdateProvider =
    FutureProvider.family<PharmacyStockUpdate?, MedicineStockKey>((
      ref,
      key,
    ) async {
      ref.watch(stockVersionProvider);
      return ref
          .watch(catalogRepositoryProvider)
          .latestUpdate(key.pharmacyId, key.medicineId);
    });

/// Maximum number of medicines listed for a single pharmacy lookup.
const int kPharmacyMedicineSearchLimit = 20;

/// Maximum number of medicines listed in the pharmacy detail page's "In stock
/// here" section (per group).
const int kPharmacyInStockLimit = 20;

/// Medicines matching [query] and their latest report at [pharmacyId].
///
/// Powers the pharmacy detail page: the pharmacist/patient searches a medicine
/// to see (or correct) the stock reported for that pharmacy. Returns an empty
/// list until a query is entered so no large list is rendered.
final pharmacyMedicinesProvider =
    FutureProvider.family<
      List<PharmacyMedicine>,
      ({String pharmacyId, String query})
    >((ref, arg) async {
      ref.watch(stockVersionProvider);
      final query = arg.query.trim();
      if (query.isEmpty) {
        return const [];
      }
      final repo = ref.watch(catalogRepositoryProvider);
      final medicines = (await repo.searchMedicines(query))
          .take(kPharmacyMedicineSearchLimit);
      final results = <PharmacyMedicine>[];
      for (final medicine in medicines) {
        results.add((
          medicine: medicine,
          update: await repo.latestUpdate(arg.pharmacyId, medicine.id),
          dispute: await repo.latestDispute(arg.pharmacyId, medicine.id),
        ));
      }
      return results;
    });

/// What a pharmacy currently has in stock (confirmed, newest first) and a
/// separate "Needs check" group of disputed records, for the detail page.
final pharmacyInStockProvider =
    FutureProvider.family<PharmacyStockListing, String>((ref, pharmacyId) {
      ref.watch(stockVersionProvider);
      return ref
          .watch(catalogRepositoryProvider)
          .inStockAtPharmacy(pharmacyId);
    });

/// Search/visibility filters used by the search tab.
@immutable
class SearchQuery {
  const SearchQuery({
    this.query = '',
    this.inStockOnly = false,
    this.openNowOnly = false,
    this.ingredientOnly = false,
  });

  final String query;
  final bool inStockOnly;
  final bool openNowOnly;

  /// Restricts matching to active-ingredient names (used by "Search by active
  /// ingredient" when a brand name yields nothing).
  final bool ingredientOnly;

  bool get isEmpty =>
      query.trim().isEmpty && !inStockOnly && !openNowOnly && !ingredientOnly;

  SearchQuery copyWith({
    String? query,
    bool? inStockOnly,
    bool? openNowOnly,
    bool? ingredientOnly,
  }) {
    return SearchQuery(
      query: query ?? this.query,
      inStockOnly: inStockOnly ?? this.inStockOnly,
      openNowOnly: openNowOnly ?? this.openNowOnly,
      ingredientOnly: ingredientOnly ?? this.ingredientOnly,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is SearchQuery &&
        other.query == query &&
        other.inStockOnly == inStockOnly &&
        other.openNowOnly == openNowOnly &&
        other.ingredientOnly == ingredientOnly;
  }

  @override
  int get hashCode =>
      Object.hash(query, inStockOnly, openNowOnly, ingredientOnly);
}

/// One medicine with the pharmacies that currently carry it.
@immutable
class MedicineSearchResult {
  const MedicineSearchResult({
    required this.medicine,
    required this.confirmedFresh,
    required this.availableButStale,
    this.needsCheck = const [],
  });

  final Medicine medicine;

  /// Pharmacies with a fresh available report (eligible for "In stock now").
  /// Excludes any record flagged "Needs check" by an active dispute.
  final List<StockCandidate> confirmedFresh;

  /// Pharmacies with an available report older than the freshness window.
  final List<StockCandidate> availableButStale;

  /// Records flagged "Needs check" (an active patient dispute). Listed
  /// separately, never counted as confirmed stock.
  final List<StockCandidate> needsCheck;

  int get availableCount => confirmedFresh.length;
  int get inStockThresholdCount => availableButStale.length;
  int get needsCheckCount => needsCheck.length;

  @override
  bool operator ==(Object other) {
    return other is MedicineSearchResult && other.medicine == medicine;
  }

  @override
  int get hashCode => medicine.hashCode;
}

final searchResultsProvider =
    FutureProvider.family<List<MedicineSearchResult>, SearchQuery>((
      ref,
      filters,
    ) async {
      final repo = ref.watch(catalogRepositoryProvider);
      ref.watch(stockVersionProvider);
      ref.watch(hoursVersionProvider);

      final query = filters.query.trim();
      final List<Medicine> medicines;
      if (query.isEmpty) {
        medicines = await repo.allMedicines();
      } else if (filters.ingredientOnly) {
        final needle = _normalizeSearch(query);
        medicines = (await repo.allMedicines())
            .where(
              (medicine) => medicine.activeIngredients.any(
                (ingredient) =>
                    _normalizeSearch(ingredient.name).contains(needle) ||
                    (ingredient.arabicName != null &&
                        _normalizeSearch(
                          ingredient.arabicName!,
                        ).contains(needle)),
              ),
            )
            .toList();
      } else {
        medicines = await repo.searchMedicines(query);
      }

      final now = DateTime.now();
      final results = <MedicineSearchResult>[];

      for (final medicine in medicines) {
        final candidates = await repo.stockCandidatesFor(medicine.id);
        final split = _partitionCandidates(candidates, now);
        results.add(
          MedicineSearchResult(
            medicine: medicine,
            confirmedFresh: split.fresh,
            availableButStale: split.stale,
            needsCheck: split.needsCheck,
          ),
        );
      }

      Iterable<MedicineSearchResult> filtered = results;
      if (filters.inStockOnly) {
        filtered = filtered.where((r) => r.availableCount > 0);
      }
      if (filters.openNowOnly) {
        filtered = filtered.where(
          (r) => [...r.confirmedFresh, ...r.availableButStale]
              .any((c) => c.pharmacy.isOpenAt(now)),
        );
      }
      return filtered.toList();
    });

/// Splits [candidates] into fresh available, stale available and "needs check"
/// buckets using the shared [classifyCandidate] signal so search, ranking and
/// alerts agree on what counts as confirmed stock.
_CandidateSplit _partitionCandidates(
  List<StockCandidate> candidates,
  DateTime now,
) {
  final fresh = <StockCandidate>[];
  final stale = <StockCandidate>[];
  final needsCheck = <StockCandidate>[];
  for (final candidate in candidates) {
    switch (classifyCandidate(candidate, now)) {
      case StockSignal.confirmedFresh:
        fresh.add(candidate);
      case StockSignal.confirmedStale:
        stale.add(candidate);
      case StockSignal.needsCheck:
        needsCheck.add(candidate);
      case StockSignal.none:
        break;
    }
  }
  return (
    fresh: fresh,
    stale: stale,
    needsCheck: needsCheck,
  );
}

typedef _CandidateSplit = ({
  List<StockCandidate> fresh,
  List<StockCandidate> stale,
  List<StockCandidate> needsCheck,
});

/// Lowercased, whitespace-collapsed search key built with the shared
/// [normalizeSearch] helper (Arabic diacritics, alef variants and Arabic-Indic
/// digits folded to a canonical form).
String _normalizeSearch(String value) => normalizeSearch(value);

/// Exact equivalents for [medicineId] that a pharmacy actually has in stock.
///
/// Uses the exact-only rule from [MedicineMatching], then applies the curated
/// [EquivalenceOverrides] (exclusions and preferred-brand ordering) and enriches
/// each result with its current stock so the UI can count in-stock items.
final equivalentOptionsProvider =
    FutureProvider.family<List<MedicineSearchResult>, String>((
      ref,
      medicineId,
    ) async {
      final medicine = await ref.watch(medicineByIdProvider(medicineId).future);
      if (medicine == null) {
        return const [];
      }
      final overrides = await ref.watch(equivalenceOverridesProvider.future);
      final catalog = await ref.watch(allMedicinesProvider.future);
      final now = DateTime.now();

      final preferred =
          overrides
                  .groupFor(
                    medicine.activeIngredients.map((i) => i.name),
                  )
                  ?.preferredBrand
                  .toUpperCase() ??
              '';

      final results = <MedicineSearchResult>[];
      for (final candidate in MedicineMatching.exactAlternatives(
        medicine,
        catalog,
      )) {
        if (overrides.isExcluded(
          name: candidate.name,
          ingredientNames: candidate.activeIngredients.map((i) => i.name),
        )) {
          continue;
        }
        final split = _partitionCandidates(
          await ref.watch(stockCandidatesProvider(candidate.id).future),
          now,
        );
        results.add(
          MedicineSearchResult(
            medicine: candidate,
            confirmedFresh: split.fresh,
            availableButStale: split.stale,
            needsCheck: split.needsCheck,
          ),
        );
      }

      if (preferred.isNotEmpty) {
        results.sort((a, b) {
          final aPreferred = a.medicine.name.toUpperCase() == preferred ? 0 : 1;
          final bPreferred = b.medicine.name.toUpperCase() == preferred ? 0 : 1;
          return aPreferred.compareTo(bPreferred);
        });
      }
      return results;
    });

/// Related alternatives (same active ingredient but a different strength, form
/// or ingredient set) for the "ask your pharmacist" list. These are **never**
/// counted as equivalents.
final relatedOptionsProvider =
    FutureProvider.family<List<Medicine>, String>((ref, medicineId) async {
      final medicine = await ref.watch(medicineByIdProvider(medicineId).future);
      if (medicine == null) {
        return const [];
      }
      final overrides = await ref.watch(equivalenceOverridesProvider.future);
      final catalog = await ref.watch(allMedicinesProvider.future);
      return MedicineMatching.relatedAlternatives(medicine, catalog)
          .where(
            (candidate) => !overrides.isExcluded(
              name: candidate.name,
              ingredientNames: candidate.activeIngredients.map((i) => i.name),
            ),
          )
          .toList();
    });

const _recentSearchesKey = 'recent_searches_v2';
const _legacyRecentSearchesKey = 'recent_searches_v1';
const int _recentSearchesLimit = 10;

/// Recent medicine searches (newest first), stored on-device only.
///
/// Stage 2 moved display names to English, so old entries stored in Arabic no
/// longer matched what the UI shows. On first load each legacy entry is
/// resolved through the catalog and replaced by the English display name (the
/// raw value is kept when it cannot be resolved).
class RecentSearchesNotifier extends AsyncNotifier<List<String>> {
  @override
  Future<List<String>> build() => _load();

  Future<List<String>> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.containsKey(_recentSearchesKey)) {
        final stored = prefs.getStringList(_recentSearchesKey) ?? const [];
        if (prefs.containsKey(_legacyRecentSearchesKey)) {
          await prefs.remove(_legacyRecentSearchesKey);
        }
        return stored;
      }
      final legacy = prefs.getStringList(_legacyRecentSearchesKey);
      if (legacy == null) {
        return const [];
      }
      final migrated = await _migrateLegacy(legacy);
      await prefs.setStringList(_recentSearchesKey, migrated);
      await prefs.remove(_legacyRecentSearchesKey);
      return migrated;
    } catch (_) {
      return const [];
    }
  }

  Future<List<String>> _migrateLegacy(List<String> legacy) async {
    final repository = ref.read(catalogRepositoryProvider);
    final migrated = <String>[];
    for (final entry in legacy) {
      final trimmed = entry.trim();
      if (trimmed.isEmpty) continue;
      String resolved = trimmed;
      try {
        final matches = await repository.searchMedicines(trimmed);
        if (matches.isNotEmpty) {
          resolved = matches.first.name;
        }
      } catch (_) {
        // Keep the raw entry when the catalog cannot be queried.
      }
      if (!migrated.contains(resolved)) {
        migrated.add(resolved);
      }
    }
    return migrated.take(_recentSearchesLimit).toList();
  }

  Future<void> addSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    state = const AsyncLoading();
    final current = state.value ?? const <String>[];
    final next = [
      trimmed,
      ...current.where((item) => item != trimmed),
    ].take(_recentSearchesLimit).toList();
    state = AsyncData(next);
    await _save(next);
  }

  Future<void> removeSearch(String query) async {
    state = const AsyncLoading();
    final current = state.value ?? const <String>[];
    final next = current.where((item) => item != query).toList();
    state = AsyncData(next);
    await _save(next);
  }

  Future<void> clearSearches() async {
    state = const AsyncData([]);
    await _save(const []);
  }

  Future<void> _save(List<String> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (items.isEmpty) {
        await prefs.remove(_recentSearchesKey);
      } else {
        await prefs.setStringList(_recentSearchesKey, items);
      }
    } catch (_) {
      // Best-effort persistence.
    }
  }
}

final recentSearchesProvider =
    AsyncNotifierProvider<RecentSearchesNotifier, List<String>>(
      RecentSearchesNotifier.new,
    );
