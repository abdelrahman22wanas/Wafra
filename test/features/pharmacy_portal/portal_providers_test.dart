import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafra/features/auth/application/auth_providers.dart';
import 'package:wafra/features/auth/domain/auth_session.dart';
import 'package:wafra/features/pharmacy_portal/application/portal_providers.dart';
import 'package:wafra/shared/data/catalog_providers.dart';
import 'package:wafra/shared/data/catalog_repository.dart';
import 'package:wafra/shared/data/mock_catalog.dart';
import 'package:wafra/shared/models/enums.dart';
import 'package:wafra/shared/models/opening_hours.dart';
import 'package:wafra/shared/models/stock_dispute.dart';

void main() {
  ProviderContainer container({
    required MockCatalogRepository repository,
    AuthSession? session,
  }) {
    return ProviderContainer(
      overrides: [
        catalogRepositoryProvider.overrideWithValue(repository),
        appBootstrapProvider.overrideWithValue(
          AppBootstrapData(onboardingSeen: true, session: session),
        ),
      ],
    );
  }

  group('myPharmacyProvider', () {
    test('is null for patients', () async {
      final repo = MockCatalogRepository();
      final c = container(
        repository: repo,
        session: const AuthSession(phone: '01000000000', role: UserRole.patient),
      );
      addTearDown(c.dispose);
      expect(await c.read(myPharmacyProvider.future), isNull);
    });

    test('is null for unverified pharmacists', () async {
      final repo = MockCatalogRepository();
      final c = container(
        repository: repo,
        session: const AuthSession(
          phone: '01000000000',
          role: UserRole.pharmacist,
        ),
      );
      addTearDown(c.dispose);
      expect(await c.read(myPharmacyProvider.future), isNull);
    });

    test('binds a verified pharmacist to a real pharmacy', () async {
      final repo = MockCatalogRepository();
      final c = container(
        repository: repo,
        session: const AuthSession(
          phone: '01012345678',
          role: UserRole.pharmacist,
          pharmacyVerified: true,
        ),
      );
      addTearDown(c.dispose);
      final bound = await c.read(myPharmacyProvider.future);
      expect(bound, isNotNull);
      final ids = (await repo.allPharmacies()).map((p) => p.id);
      expect(ids, contains(bound!.id));
    });
  });

  group('portalSearchProvider', () {
    test('an empty query returns nothing (recent items take over)', () async {
      final c = container(repository: MockCatalogRepository());
      addTearDown(c.dispose);
      expect(await c.read(portalSearchProvider('   ').future), isEmpty);
    });

    test('finds medicines by name', () async {
      final c = container(repository: MockCatalogRepository());
      addTearDown(c.dispose);
      final results = await c.read(portalSearchProvider('بانادول').future);
      expect(results.map((m) => m.id), contains('med-panadol-extra'));
    });
  });

  group('pharmacyReportsProvider', () {
    test('lists active reports, newest first', () async {
      final now = DateTime.now();
      final repo = MockCatalogRepository(catalog: MockCatalog(now: now));
      final c = container(repository: repo);
      addTearDown(c.dispose);

      final reports = await c.read(pharmacyReportsProvider('ph-alnour').future);
      expect(
        reports.map((r) => r.medicine.id),
        contains('med-panadol-extra'),
      );
      for (final report in reports) {
        expect(report.dispute.isActiveAt(now), isTrue);
      }
    });

    test('excludes reports older than the expiry window', () async {
      final now = DateTime.now();
      final repo = MockCatalogRepository(catalog: MockCatalog(now: now));
      await repo.reportDispute(
        PharmacyDispute(
          pharmacyId: 'ph-alshifa',
          medicineId: 'med-brufen',
          reason: StockDisputeReason.notThere,
          reportedAt: now.subtract(const Duration(hours: 49)),
          reporterId: 'tester',
        ),
      );
      final c = container(repository: repo);
      addTearDown(c.dispose);

      final reports = await c.read(pharmacyReportsProvider('ph-alshifa').future);
      expect(reports, isEmpty);
    });
  });

  group('portalDisputeProvider', () {
    test('returns the latest dispute for a pair', () async {
      final now = DateTime.now();
      final repo = MockCatalogRepository(catalog: MockCatalog(now: now));
      final c = container(repository: repo);
      addTearDown(c.dispose);

      final dispute = await c.read(
        portalDisputeProvider(
          (pharmacyId: 'ph-alnour', medicineId: 'med-panadol-extra'),
        ).future,
      );
      expect(dispute?.reason, StockDisputeReason.notThere);
    });
  });

  group('pharmacyHoursProvider', () {
    test('derives a default schedule from the legacy fields', () async {
      final repo = MockCatalogRepository();
      final c = container(repository: repo);
      addTearDown(c.dispose);

      final hours = await c.read(pharmacyHoursProvider('ph-alhakeem').future);
      expect(hours.isOpen24h, isFalse);
      final monday = hours.days.first.periods.single;
      expect(monday.openMinutes, 8 * 60);
      expect(monday.closeMinutes, 22 * 60);
    });

    test('returns saved hours and overlays them on the pharmacy', () async {
      final repo = MockCatalogRepository();
      final c = container(repository: repo);
      addTearDown(c.dispose);

      const overnight = TimePeriod(openMinutes: 22 * 60, closeMinutes: 2 * 60);
      final schedule = OpeningHours(
        days: [for (var i = 0; i < 7; i++) const DayHours(periods: [overnight])],
      );
      await repo.setPharmacyHours('ph-alhakeem', schedule);
      c.read(hoursVersionProvider.notifier).bump();

      final hours = await c.read(pharmacyHoursProvider('ph-alhakeem').future);
      expect(hours, schedule);

      final pharmacy = await repo.pharmacyById('ph-alhakeem');
      expect(pharmacy?.hours, schedule);
      // Overnight hours make the pharmacy open at 01:00.
      expect(pharmacy!.isOpenAt(DateTime(2026, 10, 7, 1)), isTrue);
    });
  });
}
