import 'package:flutter_test/flutter_test.dart';
import 'package:wafra/features/pharmacy_portal/application/pharmacy_tools.dart';
import 'package:wafra/features/pharmacy_portal/data/sync_repository.dart';
import 'package:wafra/shared/data/catalog_repository.dart';
import 'package:wafra/shared/data/mock_catalog.dart';
import 'package:wafra/shared/models/enums.dart';
import 'package:wafra/shared/models/stock_update.dart';

/// In-memory [SyncRepository] so the tools can be tested without
/// SharedPreferences.
class _FakeSyncRepository implements SyncRepository {
  _FakeSyncRepository([List<PharmacyStockUpdate> seed = const []])
      : _items = [...seed];

  final List<PharmacyStockUpdate> _items;

  @override
  Future<List<PharmacyStockUpdate>> pending() async => [..._items];

  @override
  Future<void> enqueue(PharmacyStockUpdate update) async {
    _items
      ..removeWhere(
        (existing) =>
            existing.pharmacyId == update.pharmacyId &&
            existing.medicineId == update.medicineId,
      )
      ..add(update);
  }

  @override
  Future<void> remove(String pharmacyId, String medicineId) async {
    _items.removeWhere(
      (existing) =>
          existing.pharmacyId == pharmacyId &&
          existing.medicineId == medicineId,
    );
  }

  @override
  Future<void> clear() async => _items.clear();
}

void main() {
  final base = DateTime(2026, 10, 9, 12);
  late MockCatalogRepository catalog;
  late _FakeSyncRepository sync;
  late DateTime clock;
  late bool online;
  late PharmacyTools tools;

  setUp(() {
    clock = base;
    online = true;
    catalog = MockCatalogRepository(catalog: MockCatalog(now: base));
    sync = _FakeSyncRepository();
    tools = PharmacyTools(
      catalog: catalog,
      sync: sync,
      isOnline: () => online,
      clock: () => clock,
    );
  });

  group('submitStatus', () {
    test('records a new status and returns the previous report', () async {
      final previous = await catalog.latestUpdate('ph-alnour', 'med-panadol-extra');
      final result = await tools.submitStatus(
        pharmacyId: 'ph-alnour',
        medicineId: 'med-panadol-extra',
        status: StockStatus.out,
      );
      expect(result.outcome, SubmitOutcome.applied);
      expect(result.previous, previous);
      final latest = await catalog.latestUpdate('ph-alnour', 'med-panadol-extra');
      expect(latest?.status, StockStatus.out);
      expect(latest?.reportedAt, clock);
      expect(await sync.pending(), isEmpty);
    });

    test('tapping the current status is a no-op', () async {
      final before = await catalog.latestUpdate('ph-alnour', 'med-panadol-extra');
      final result = await tools.submitStatus(
        pharmacyId: 'ph-alnour',
        medicineId: 'med-panadol-extra',
        status: StockStatus.inStock,
      );
      expect(result.outcome, SubmitOutcome.noChange);
      final after = await catalog.latestUpdate('ph-alnour', 'med-panadol-extra');
      expect(after?.reportedAt, before?.reportedAt);
    });

    test('only ever touches the pharmacy it is given', () async {
      final otherBefore =
          await catalog.latestUpdate('ph-alshifa', 'med-panadol-extra');
      await tools.submitStatus(
        pharmacyId: 'ph-alnour',
        medicineId: 'med-panadol-extra',
        status: StockStatus.out,
      );
      final otherAfter =
          await catalog.latestUpdate('ph-alshifa', 'med-panadol-extra');
      expect(otherAfter, otherBefore);
    });

    test('a confirmed update clears an active dispute for the pair', () async {
      expect(
        await catalog.latestDispute('ph-alfarooq', 'med-panadol'),
        isNotNull,
      );
      await tools.submitStatus(
        pharmacyId: 'ph-alfarooq',
        medicineId: 'med-panadol',
        status: StockStatus.out,
      );
      expect(
        await catalog.latestDispute('ph-alfarooq', 'med-panadol'),
        isNull,
      );
    });

    test('offline is queued and applied optimistically', () async {
      online = false;
      final result = await tools.submitStatus(
        pharmacyId: 'ph-alnour',
        medicineId: 'med-panadol-extra',
        status: StockStatus.low,
      );
      expect(result.outcome, SubmitOutcome.queued);
      expect((await sync.pending()).single.status, StockStatus.low);
      final latest = await catalog.latestUpdate('ph-alnour', 'med-panadol-extra');
      expect(latest?.status, StockStatus.low);
    });
  });

  group('undo', () {
    test('restores the previous status and timestamp', () async {
      final previous = await catalog.latestUpdate('ph-alnour', 'med-panadol-extra');
      clock = clock.add(const Duration(minutes: 5));
      await tools.submitStatus(
        pharmacyId: 'ph-alnour',
        medicineId: 'med-panadol-extra',
        status: StockStatus.out,
      );
      await tools.undo(previous);
      final restored =
          await catalog.latestUpdate('ph-alnour', 'med-panadol-extra');
      expect(restored?.status, previous?.status);
      expect(restored?.reportedAt, previous?.reportedAt);
    });
  });

  group('confirmStillCorrect', () {
    test('refreshes the timestamp without changing the status', () async {
      final previous = await catalog.latestUpdate('ph-alnour', 'med-zyrtec');
      clock = clock.add(const Duration(minutes: 3));
      final result = await tools.confirmStillCorrect(
        pharmacyId: 'ph-alnour',
        medicineId: 'med-zyrtec',
      );
      expect(result.outcome, SubmitOutcome.applied);
      final latest = await catalog.latestUpdate('ph-alnour', 'med-zyrtec');
      expect(latest?.status, previous?.status);
      expect(latest?.reportedAt, clock);
      expect(latest?.reportedAt.isAfter(previous!.reportedAt), isTrue);
    });

    test('does nothing without an existing report', () async {
      final result = await tools.confirmStillCorrect(
        pharmacyId: 'ph-alfarooq',
        medicineId: 'med-zyrtec',
      );
      expect(result.outcome, SubmitOutcome.noChange);
      expect(await catalog.latestUpdate('ph-alfarooq', 'med-zyrtec'), isNull);
    });
  });

  group('forceStatus', () {
    test('clears a dispute even when the status is unchanged', () async {
      final before = await catalog.latestUpdate('ph-alfarooq', 'med-panadol');
      final result = await tools.forceStatus(
        pharmacyId: 'ph-alfarooq',
        medicineId: 'med-panadol',
        status: before!.status,
      );
      expect(result.outcome, SubmitOutcome.applied);
      expect(
        await catalog.latestDispute('ph-alfarooq', 'med-panadol'),
        isNull,
      );
      final latest = await catalog.latestUpdate('ph-alfarooq', 'med-panadol');
      expect(latest?.reportedAt, clock);
    });
  });

  group('syncPending', () {
    test('applies newer queued writes and drops ones older than the store',
        () async {
      sync = _FakeSyncRepository([
        PharmacyStockUpdate(
          pharmacyId: 'ph-alnour',
          medicineId: 'med-panadol-extra',
          status: StockStatus.low,
          reportedAt: base.subtract(const Duration(hours: 1)),
          confirmedByPharmacist: true,
        ),
        PharmacyStockUpdate(
          pharmacyId: 'ph-alnour',
          medicineId: 'med-zyrtec',
          status: StockStatus.inStock,
          reportedAt: base.add(const Duration(minutes: 30)),
          confirmedByPharmacist: true,
        ),
      ]);
      tools = PharmacyTools(
        catalog: catalog,
        sync: sync,
        isOnline: () => online,
        clock: () => clock,
      );

      final result = await tools.syncPending();

      expect(result.synced, 1);
      expect(result.dropped, 1);
      expect(await sync.pending(), isEmpty);
      expect(
        (await catalog.latestUpdate('ph-alnour', 'med-zyrtec'))?.status,
        StockStatus.inStock,
      );
      expect(
        (await catalog.latestUpdate('ph-alnour', 'med-panadol-extra'))?.status,
        StockStatus.inStock,
      );
    });

    test('reports empty when nothing is queued', () async {
      final result = await tools.syncPending();
      expect(result.synced, 0);
      expect(result.dropped, 0);
    });
  });
}
