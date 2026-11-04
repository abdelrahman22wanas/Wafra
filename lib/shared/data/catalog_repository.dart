import '../../core/utils/search_normalizer.dart';
import '../domain/stock_types.dart';
import '../models/medicine.dart';
import '../models/opening_hours.dart';
import '../models/stock_dispute.dart';
import '../models/stock_update.dart';
import 'mock_catalog.dart';
import 'pharmacy_hours_store.dart';

/// Outcome of an attempt to record a patient dispute.
enum DisputeReportResult {
  /// The dispute was recorded.
  accepted,

  /// The same user already reported this (pharmacy, medicine) pair today.
  alreadyReportedToday,
}

/// Data source for the catalog. Phase 1 backs everything with [MockCatalog];
/// a networked implementation can satisfy the same contract later.
abstract interface class CatalogRepository {
  Future<List<Medicine>> allMedicines();

  /// Case- and diacritics-insensitive search on name + ingredient names.
  Future<List<Medicine>> searchMedicines(String query);

  Future<Medicine?> medicineById(String id);

  Future<List<Pharmacy>> allPharmacies();

  Future<Pharmacy?> pharmacyById(String id);

  /// Every pharmacy with the latest report for [medicineId] (null when the
  /// pharmacy has never reported stock for it) and any active dispute.
  Future<List<StockCandidate>> stockCandidatesFor(String medicineId);

  Future<PharmacyStockUpdate?> latestUpdate(
    String pharmacyId,
    String medicineId,
  );

  /// Records a fresh confirmed report (pharmacist / POS). Clears any patient
  /// dispute for the pair. Phase 1 keeps history in memory only.
  Future<void> recordUpdate(PharmacyStockUpdate update);

  /// Records a patient dispute. Never sets or refreshes status. Enforces the
  /// one-report-per-user-per-record-per-day limit, keyed by the anonymous
  /// per-install [PharmacyDispute.reporterId].
  Future<DisputeReportResult> reportDispute(PharmacyDispute dispute);

  /// The most recent patient dispute for a pair, active or expired, or null.
  Future<PharmacyDispute?> latestDispute(String pharmacyId, String medicineId);

  /// Every patient dispute recorded for [pharmacyId] (newest first), so a
  /// pharmacy can work through the "Needs check" reports raised against it.
  Future<List<PharmacyDispute>> disputesFor(String pharmacyId);

  /// The pharmacist-saved opening hours for [pharmacyId], or null when the
  /// pharmacy still uses its default schedule.
  Future<OpeningHours?> hoursFor(String pharmacyId);

  /// Persists pharmacist-edited opening hours for [pharmacyId]. The new hours
  /// are overlaid on every pharmacy this repository returns.
  Future<void> setPharmacyHours(String pharmacyId, OpeningHours hours);

  /// Medicines currently confirmed in stock at [pharmacyId] (newest first),
  /// plus a separate "Needs check" group of disputed records. Capped to
  /// [limit] per group so the detail page never renders a huge list.
  Future<PharmacyStockListing> inStockAtPharmacy(
    String pharmacyId, {
    int limit,
  });
}

class MockCatalogRepository implements CatalogRepository {
  MockCatalogRepository({MockCatalog? catalog})
      : _catalog = catalog ?? MockCatalog() {
    _latest = _indexLatest(_catalog.updates);
    _disputes.addAll(_catalog.disputes);
  }

  final MockCatalog _catalog;

  late final Map<(String, String), PharmacyStockUpdate> _latest;
  final List<PharmacyDispute> _disputes = [];
  final PharmacyHoursStore _hours = PharmacyHoursStore();

  static Map<(String, String), PharmacyStockUpdate> _indexLatest(
    List<PharmacyStockUpdate> updates,
  ) {
    final latest = <(String, String), PharmacyStockUpdate>{};
    for (final update in updates) {
      final key = (update.pharmacyId, update.medicineId);
      final existing = latest[key];
      if (existing == null || update.reportedAt.isAfter(existing.reportedAt)) {
        latest[key] = update;
      }
    }
    return latest;
  }

  @override
  Future<List<Medicine>> allMedicines() async => _catalog.medicines;

  @override
  Future<Medicine?> medicineById(String id) async => _catalog.medicine(id);

  @override
  Future<List<Pharmacy>> allPharmacies() async {
    await _hours.ensureLoaded();
    return [for (final pharmacy in _catalog.pharmacies) _hours.overlay(pharmacy)];
  }

  @override
  Future<Pharmacy?> pharmacyById(String id) async {
    await _hours.ensureLoaded();
    final pharmacy = _catalog.pharmacies
        .where((pharmacy) => pharmacy.id == id)
        .firstOrNull;
    return pharmacy == null ? null : _hours.overlay(pharmacy);
  }

  @override
  Future<List<StockCandidate>> stockCandidatesFor(String medicineId) async {
    await _hours.ensureLoaded();
    return _catalog.pharmacies.map((pharmacy) {
      return (
        pharmacy: _hours.overlay(pharmacy),
        update: _latest[(pharmacy.id, medicineId)],
        dispute: _disputeFor(pharmacy.id, medicineId),
      );
    }).toList();
  }

  @override
  Future<PharmacyStockUpdate?> latestUpdate(
    String pharmacyId,
    String medicineId,
  ) async {
    return _latest[(pharmacyId, medicineId)];
  }

  @override
  Future<void> recordUpdate(PharmacyStockUpdate update) async {
    _catalog.updates.add(update);
    // A direct write is authoritative (the offline queue is guarded separately
    // by timestamp), so it always becomes the latest report. This is what lets
    // Undo restore the previous status *and* timestamp.
    _latest[(update.pharmacyId, update.medicineId)] = update;
    // A confirmed update clears any patient dispute for the pair.
    _disputes.removeWhere(
      (d) => d.pharmacyId == update.pharmacyId && d.medicineId == update.medicineId,
    );
  }

  @override
  Future<DisputeReportResult> reportDispute(PharmacyDispute dispute) async {
    if (_hasReportedToday(dispute)) {
      return DisputeReportResult.alreadyReportedToday;
    }
    _disputes.add(dispute);
    return DisputeReportResult.accepted;
  }

  @override
  Future<PharmacyDispute?> latestDispute(
    String pharmacyId,
    String medicineId,
  ) async {
    return _disputeFor(pharmacyId, medicineId);
  }

  @override
  Future<List<PharmacyDispute>> disputesFor(String pharmacyId) async {
    final matching = [
      for (final dispute in _disputes)
        if (dispute.pharmacyId == pharmacyId) dispute,
    ]..sort((a, b) => b.reportedAt.compareTo(a.reportedAt));
    return matching;
  }

  @override
  Future<OpeningHours?> hoursFor(String pharmacyId) async {
    await _hours.ensureLoaded();
    return _hours.hoursFor(pharmacyId);
  }

  @override
  Future<void> setPharmacyHours(String pharmacyId, OpeningHours hours) {
    return _hours.setHours(pharmacyId, hours);
  }

  @override
  Future<PharmacyStockListing> inStockAtPharmacy(
    String pharmacyId, {
    int limit = 20,
  }) async {
    final now = DateTime.now();
    final inStock = <PharmacyMedicine>[];
    final needsCheck = <PharmacyMedicine>[];
    for (final medicine in _catalog.medicines) {
      final update = _latest[(pharmacyId, medicine.id)];
      final dispute = _disputeFor(pharmacyId, medicine.id);
      if (dispute != null && dispute.isActiveAt(now)) {
        needsCheck.add((
          medicine: medicine,
          update: update,
          dispute: dispute,
        ));
      } else if (update != null && update.status.isAvailable) {
        inStock.add((medicine: medicine, update: update, dispute: null));
      }
    }
    inStock.sort(_byNewestConfirmed);
    needsCheck.sort(_byNewestConfirmed);
    return PharmacyStockListing(
      inStock: inStock.take(limit).toList(),
      needsCheck: needsCheck.take(limit).toList(),
    );
  }

  @override
  Future<List<Medicine>> searchMedicines(String query) async {
    final needle = normalizeSearch(query);
    if (needle.isEmpty) {
      return allMedicines();
    }
    bool matches(String? value) =>
        value != null && normalizeSearch(value).contains(needle);

    return _catalog.medicines.where((medicine) {
      if (matches(medicine.name) || matches(medicine.arabicName)) {
        return true;
      }
      return medicine.activeIngredients.any(
        (ingredient) =>
            matches(ingredient.name) || matches(ingredient.arabicName),
      );
    }).toList();
  }

  PharmacyDispute? _disputeFor(String pharmacyId, String medicineId) {
    PharmacyDispute? latest;
    for (final dispute in _disputes) {
      if (dispute.pharmacyId != pharmacyId ||
          dispute.medicineId != medicineId) {
        continue;
      }
      if (latest == null || dispute.reportedAt.isAfter(latest.reportedAt)) {
        latest = dispute;
      }
    }
    return latest;
  }

  bool _hasReportedToday(PharmacyDispute dispute) {
    return _disputes.any(
      (other) =>
          other.reporterId == dispute.reporterId &&
          other.pharmacyId == dispute.pharmacyId &&
          other.medicineId == dispute.medicineId &&
          _isSameDay(other.reportedAt, dispute.reportedAt),
    );
  }

  static int _byNewestConfirmed(PharmacyMedicine a, PharmacyMedicine b) {
    final at = a.update?.reportedAt;
    final bt = b.update?.reportedAt;
    if (at != null && bt != null && at != bt) {
      return bt.compareTo(at);
    }
    return a.medicine.id.compareTo(b.medicine.id);
  }

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
