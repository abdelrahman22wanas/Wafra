import '../domain/stock_types.dart';
import '../models/enums.dart';
import '../models/medicine.dart';
import '../models/opening_hours.dart';
import '../models/stock_dispute.dart';
import '../models/stock_update.dart';
import 'catalog_repository.dart';
import 'curation/rx_overrides.dart';
import 'db/catalog_database.dart';
import 'mock_pharmacies.dart';
import 'pharmacy_hours_store.dart';

/// The real Phase 1b catalog: medicines come from the bundled Egyptian drug
/// database (CC0), pharmacies and stock reports are clearly-labelled mocks.
///
/// The database is opened lazily on first use and reused for the app's
/// lifetime. Stock is generated deterministically per (pharmacy, medicine) so
/// the same product always shows the same picture; portal reports recorded in
/// the session take precedence.
class SqliteCatalogRepository implements CatalogRepository {
  SqliteCatalogRepository({
    Future<CatalogDatabase> Function()? open,
    Future<RxOverrides> Function()? loadRx,
  })  : _open = open ?? (() => CatalogDatabase.open()),
        _loadRx = loadRx ?? loadRxOverrides;

  final Future<CatalogDatabase> Function() _open;
  final Future<RxOverrides> Function() _loadRx;
  final MockStockGenerator _stock = const MockStockGenerator();

  Future<CatalogDatabase>? _database;
  Future<RxOverrides>? _rx;
  List<Medicine>? _allCache;
  final Map<(String, String), PharmacyStockUpdate> _recorded = {};
  final List<PharmacyDispute> _disputes = [];
  final PharmacyHoursStore _hours = PharmacyHoursStore();

  Future<CatalogDatabase> get _db => _database ??= _open();

  Future<RxOverrides> get _rxOverrides => _rx ??= _loadRx();

  /// Swaps prescription overrides only after an entire curation bundle has
  /// passed validation. Existing search rules and medicine data are unchanged.
  void updateRxOverrides(RxOverrides overrides) {
    _rx = Future.value(overrides);
    _allCache = null;
  }

  /// Applies the curated prescription status; unlisted medicines stay unknown.
  Medicine _withRx(Medicine medicine, RxOverrides overrides) {
    final status = overrides.statusFor(medicine.brand ?? medicine.name);
    if (status == RxStatus.unknown || status == medicine.rxStatus) {
      return medicine;
    }
    return medicine.copyWith(rxStatus: status);
  }

  @override
  Future<List<Medicine>> allMedicines() async {
    if (_allCache != null) {
      return _allCache!;
    }
    final overrides = await _rxOverrides;
    final rows = await (await _db).all();
    return _allCache = [for (final row in rows) _withRx(row, overrides)];
  }

  @override
  Future<List<Medicine>> searchMedicines(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return allMedicines();
    }
    final overrides = await _rxOverrides;
    final rows = await (await _db).search(trimmed);
    return [for (final row in rows) _withRx(row, overrides)];
  }

  @override
  Future<Medicine?> medicineById(String id) async {
    final overrides = await _rxOverrides;
    final medicine = await (await _db).byId(id);
    return medicine == null ? null : _withRx(medicine, overrides);
  }

  @override
  Future<List<Pharmacy>> allPharmacies() async {
    await _hours.ensureLoaded();
    return List.unmodifiable(
      [for (final pharmacy in MockPharmacies.all) _hours.overlay(pharmacy)],
    );
  }

  @override
  Future<Pharmacy?> pharmacyById(String id) async {
    await _hours.ensureLoaded();
    for (final pharmacy in MockPharmacies.all) {
      if (pharmacy.id == id) {
        return _hours.overlay(pharmacy);
      }
    }
    return null;
  }

  @override
  Future<List<StockCandidate>> stockCandidatesFor(String medicineId) async {
    final now = DateTime.now();
    await _hours.ensureLoaded();
    return [
      for (final pharmacy in MockPharmacies.all)
        (
          pharmacy: _hours.overlay(pharmacy),
          update: _latestFor(pharmacy.id, medicineId, now),
          dispute: _disputeFor(pharmacy.id, medicineId),
        ),
    ];
  }

  @override
  Future<PharmacyStockUpdate?> latestUpdate(
    String pharmacyId,
    String medicineId,
  ) async {
    return _latestFor(pharmacyId, medicineId, DateTime.now());
  }

  @override
  Future<void> recordUpdate(PharmacyStockUpdate update) async {
    _recorded[(update.pharmacyId, update.medicineId)] = update;
    // A confirmed update clears any patient dispute for the pair.
    _disputes.removeWhere(
      (d) =>
          d.pharmacyId == update.pharmacyId && d.medicineId == update.medicineId,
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
    for (final medicine in await allMedicines()) {
      final update = _latestFor(pharmacyId, medicine.id, now);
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

  PharmacyStockUpdate? _latestFor(
    String pharmacyId,
    String medicineId,
    DateTime now,
  ) {
    final recorded = _recorded[(pharmacyId, medicineId)];
    // Once a report is recorded it is authoritative, so an Undo can restore an
    // earlier status and timestamp. Generated stock is only the seed shown
    // before anything is recorded.
    if (recorded != null) {
      return recorded;
    }
    return _stock.generate(pharmacyId: pharmacyId, medicineId: medicineId, now: now);
  }
}
