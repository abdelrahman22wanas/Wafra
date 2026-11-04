import '../../../shared/data/catalog_repository.dart';
import '../../../shared/models/enums.dart';
import '../../../shared/models/stock_update.dart';
import '../data/sync_repository.dart';

/// What happened to a stock update submission.
enum SubmitOutcome {
  /// Recorded and (mock) synced immediately.
  applied,

  /// Recorded locally and queued; it will sync when back online.
  queued,

  /// The requested status already matches the current one — nothing to do.
  noChange,

  /// The write failed; the caller should surface an error and revert any
  /// optimistic UI.
  failed,
}

/// Result of a submission, with the report that was current beforehand so the
/// caller can offer Undo.
class SubmitResult {
  const SubmitResult(this.outcome, {this.previous});

  final SubmitOutcome outcome;
  final PharmacyStockUpdate? previous;
}

/// Outcome of draining the offline queue.
class SyncResult {
  const SyncResult({required this.synced, required this.dropped});

  final int synced;
  final int dropped;

  static const SyncResult empty = SyncResult(synced: 0, dropped: 0);
}

/// The single writer for a pharmacy's own stock. Every method takes the bound
/// `pharmacyId` from the caller; the UI never lets a pharmacist choose another
/// pharmacy, so a pharmacy can only ever update its own stock.
///
/// Phase 1 is a local mock: "sync" finalises the offline queue against the
/// local catalog with last-write-wins by client timestamp. Kept free of
/// Riverpod so it is directly unit-testable.
class PharmacyTools {
  PharmacyTools({
    required this.catalog,
    required this.sync,
    required this.isOnline,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final CatalogRepository catalog;
  final SyncRepository sync;
  final bool Function() isOnline;
  final DateTime Function() _clock;

  /// Publishes [status] for the pharmacy's own item. A tap on the current
  /// status is a no-op.
  Future<SubmitResult> submitStatus({
    required String pharmacyId,
    required String medicineId,
    required StockStatus status,
  }) async {
    final previous = await catalog.latestUpdate(pharmacyId, medicineId);
    if (previous != null && previous.status == status) {
      return SubmitResult(SubmitOutcome.noChange, previous: previous);
    }
    return _record(pharmacyId, medicineId, status, previous);
  }

  /// Refreshes the timestamp of the current report without changing the status.
  Future<SubmitResult> confirmStillCorrect({
    required String pharmacyId,
    required String medicineId,
  }) async {
    final previous = await catalog.latestUpdate(pharmacyId, medicineId);
    if (previous == null) {
      return const SubmitResult(SubmitOutcome.noChange);
    }
    return _record(pharmacyId, medicineId, previous.status, previous);
  }

  /// Restores [previous] after an optimistic update. A null [previous] cannot
  /// be un-recorded (the store keeps history), so this is a no-op.
  Future<void> undo(PharmacyStockUpdate? previous) async {
    if (previous == null) {
      return;
    }
    await catalog.recordUpdate(previous);
  }

  /// Records [status] unconditionally, refreshing the timestamp. Used when
  /// resolving a patient report so the dispute is cleared even if the status
  /// is unchanged.
  Future<SubmitResult> forceStatus({
    required String pharmacyId,
    required String medicineId,
    required StockStatus status,
  }) async {
    final previous = await catalog.latestUpdate(pharmacyId, medicineId);
    return _record(pharmacyId, medicineId, status, previous);
  }

  /// Drains the offline queue. For each queued update (oldest first): if the
  /// stored report is newer it is dropped (last write wins), otherwise it is
  /// applied. Always removes the item from the queue.
  Future<SyncResult> syncPending() async {
    final queued = [...await sync.pending()]
      ..sort((a, b) => a.reportedAt.compareTo(b.reportedAt));
    var synced = 0;
    var dropped = 0;
    for (final pending in queued) {
      final stored = await catalog.latestUpdate(
        pending.pharmacyId,
        pending.medicineId,
      );
      if (stored != null && stored.reportedAt.isAfter(pending.reportedAt)) {
        dropped++;
      } else {
        await catalog.recordUpdate(pending);
        synced++;
      }
      await sync.remove(pending.pharmacyId, pending.medicineId);
    }
    return SyncResult(synced: synced, dropped: dropped);
  }

  Future<SubmitResult> _record(
    String pharmacyId,
    String medicineId,
    StockStatus status,
    PharmacyStockUpdate? previous,
  ) async {
    final online = isOnline();
    final update = PharmacyStockUpdate(
      pharmacyId: pharmacyId,
      medicineId: medicineId,
      status: status,
      reportedAt: _clock(),
      confirmedByPharmacist: true,
      source: StockUpdateSource.pharmacist,
    );
    try {
      if (!online) {
        await sync.enqueue(update);
      }
      await catalog.recordUpdate(update);
      return SubmitResult(
        online ? SubmitOutcome.applied : SubmitOutcome.queued,
        previous: previous,
      );
    } catch (_) {
      if (!online) {
        await sync.remove(pharmacyId, medicineId);
      }
      return SubmitResult(SubmitOutcome.failed, previous: previous);
    }
  }
}
