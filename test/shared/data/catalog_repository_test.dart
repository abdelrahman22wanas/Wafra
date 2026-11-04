import 'package:flutter_test/flutter_test.dart';
import 'package:wafra/shared/data/catalog_repository.dart';
import 'package:wafra/shared/data/mock_catalog.dart';
import 'package:wafra/shared/models/enums.dart';
import 'package:wafra/shared/models/stock_dispute.dart';
import 'package:wafra/shared/models/stock_update.dart';

void main() {
  late MockCatalogRepository repository;

  setUp(() {
    repository = MockCatalogRepository(catalog: MockCatalog(now: DateTime(2026, 10, 9, 12)));
  });

  group('MockCatalogRepository.searchMedicines', () {
    test('finds by Arabic name', () async {
      final result = await repository.searchMedicines('بانادول');
      expect(result.map((m) => m.id), containsAll(['med-panadol', 'med-panadol-extra']));
    });

    test('normalises hamza and taa marbuta', () async {
      final noHamza = await repository.searchMedicines('اموكسيسيلين');
      expect(noHamza, isNotEmpty);
      final withHamza = await repository.searchMedicines('أموكسيسيلين');
      expect(withHamza.map((m) => m.id), noHamza.map((m) => m.id));
    });

    test('finds by active ingredient', () async {
      final result = await repository.searchMedicines('سيتريزين');
      expect(result.map((m) => m.id), containsAll(['med-zyrtec', 'med-zyrtec-syrup']));
    });

    test('empty query returns whole catalog', () async {
      final all = await repository.allMedicines();
      final result = await repository.searchMedicines('   ');
      expect(result.length, all.length);
    });
  });

  group('MockCatalogRepository stock data', () {
    test('returns a candidate for every pharmacy', () async {
      final candidates = await repository.stockCandidatesFor('med-panadol-extra');
      expect(candidates.length, 6);
      final noData = candidates.singleWhere((c) => c.pharmacy.id == 'ph-alfarooq');
      expect(noData.update, isNull);
    });

    test('latestUpdate prefers the newest report', () async {
      final latest = await repository.latestUpdate('ph-alnour', 'med-panadol-extra');
      expect(latest?.reportedAt.toUtc().difference(DateTime(2026, 10, 9, 11, 40).toUtc()).inMinutes.abs(), lessThanOrEqualTo(1));
    });

    test('recordUpdate becomes the latest report', () async {
      final now = DateTime(2026, 10, 9, 15);
      await repository.recordUpdate(PharmacyStockUpdate(
        pharmacyId: 'ph-alnour',
        medicineId: 'med-panadol-extra',
        status: StockStatus.out,
        reportedAt: now,
        confirmedByPharmacist: true,
      ));
      final latest = await repository.latestUpdate('ph-alnour', 'med-panadol-extra');
      expect(latest?.status, StockStatus.out);
      expect(latest?.reportedAt, now);
    });
  });

  group('MockCatalog stock', () {
    test('seed is all pharmacist-confirmed, with fresh, stale and a dispute',
        () {
      final catalog = MockCatalog(now: DateTime(2026, 10, 9, 12));
      final updates = catalog.updates;
      expect(updates.any((u) => u.status == StockStatus.inStock), isTrue);
      expect(updates.every((u) => u.confirmedByPharmacist), isTrue);
      expect(
        updates.any(
          (u) => u.reportedAt.difference(catalog.now).inHours.abs() > 24,
        ),
        isTrue,
      );
      expect(catalog.disputes, isNotEmpty);
    });
  });

  group('MockCatalogRepository disputes', () {
    test('records a dispute and limits one report per device per day', () async {
      final now = DateTime(2026, 10, 9, 15);
      PharmacyDispute report(StockDisputeReason reason, DateTime at) =>
          PharmacyDispute(
            pharmacyId: 'ph-alfarooq',
            medicineId: 'med-panadol',
            reason: reason,
            reportedAt: at,
            reporterId: 'device-1',
          );

      expect(
        await repository.reportDispute(report(StockDisputeReason.closed, now)),
        DisputeReportResult.accepted,
      );
      final latest =
          await repository.latestDispute('ph-alfarooq', 'med-panadol');
      expect(latest?.reason, StockDisputeReason.closed);

      expect(
        await repository.reportDispute(
          report(StockDisputeReason.notThere, now.add(const Duration(hours: 1))),
        ),
        DisputeReportResult.alreadyReportedToday,
      );

      expect(
        await repository.reportDispute(
          report(
            StockDisputeReason.notThere,
            now.add(const Duration(days: 1)),
          ),
        ),
        DisputeReportResult.accepted,
      );
    });

    test('a confirmed pharmacist update clears any dispute', () async {
      await repository.recordUpdate(
        PharmacyStockUpdate(
          pharmacyId: 'ph-alnour',
          medicineId: 'med-panadol-extra',
          status: StockStatus.inStock,
          reportedAt: DateTime(2026, 10, 9, 13),
          confirmedByPharmacist: true,
          source: StockUpdateSource.pharmacist,
        ),
      );
      expect(
        await repository.latestDispute('ph-alnour', 'med-panadol-extra'),
        isNull,
      );
    });

    test('disputed records move out of the count into the needs-check group',
        () async {
      final repo = MockCatalogRepository(catalog: MockCatalog());
      final listing = await repo.inStockAtPharmacy('ph-alnour');
      expect(
        listing.inStock.any((e) => e.medicine.id == 'med-panadol-extra'),
        isFalse,
      );
      expect(
        listing.needsCheck.any((e) => e.medicine.id == 'med-panadol-extra'),
        isTrue,
      );
    });
  });
}