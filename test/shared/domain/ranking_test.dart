import 'package:flutter_test/flutter_test.dart';
import 'package:wafra/core/config/constants.dart';
import 'package:wafra/core/config/ranking_config.dart';
import 'package:wafra/shared/domain/ranking.dart';
import 'package:wafra/shared/models/enums.dart';
import 'package:wafra/shared/models/medicine.dart';
import 'package:wafra/shared/models/stock_dispute.dart';
import 'package:wafra/shared/models/stock_update.dart';

Pharmacy pharmacy(
  String id, {
  double lat = 30.83,
  double lng = 30.81,
  bool isOpen24h = true,
  int closesAtMinutes = 24 * 60,
}) {
  return Pharmacy(
    id: id,
    name: id,
    address: '$id addr',
    phone: '+20 100 000 0000',
    geo: GeoPoint(lat, lng),
    isOpen24h: isOpen24h,
    closesAtMinutes: closesAtMinutes,
  );
}

PharmacyStockUpdate update(
  Pharmacy p,
  String medicine,
  StockStatus status, {
  required DateTime now,
  Duration age = Duration.zero,
  bool confirmed = true,
}) {
  return PharmacyStockUpdate(
    pharmacyId: p.id,
    medicineId: medicine,
    status: status,
    reportedAt: now.subtract(age),
    confirmedByPharmacist: confirmed,
  );
}

void main() {
  final now = DateTime(2026, 10, 9, 12, 0);
  const medicine = 'med-x';
  final anchor = GeoPoint(30.8300, 30.8100);

  List<RankedPharmacy> rankAll(List<({Pharmacy p, PharmacyStockUpdate? u})> rows) {
    return rankStockEntries(
      entries: rows
          .map(
            (row) => (
              pharmacy: row.p,
              update: row.u,
              dispute: null,
            ),
          )
          .toList(),
      anchor: anchor,
      now: now,
    );
  }

  group('tier ordering', () {
    test('fresh available always beats stale, out, and no-data', () {
      final fresh = pharmacy('fresh');
      final stale = pharmacy('stale');
      final out = pharmacy('out');
      final noData = pharmacy('nodata');

      final ranked = rankAll([
        (
          p: stale,
          u: update(
            stale,
            medicine,
            StockStatus.inStock,
            now: now,
            age: const Duration(hours: 26),
          ),
        ),
        (
          p: out,
          u: update(out, medicine, StockStatus.out, now: now),
        ),
        (p: noData, u: null),
        (
          p: fresh,
          u: update(fresh, medicine, StockStatus.low, now: now),
        ),
      ]);

      expect(ranked[0].pharmacy.id, 'fresh');
      expect(ranked[0].tier, StockTier.availableFresh);
      expect(ranked[1].pharmacy.id, 'stale');
      expect(ranked[1].tier, StockTier.availableStale);
      expect(ranked[1].unconfirmed, isTrue);
      expect(ranked[2].pharmacy.id, 'out');
      expect(ranked[2].tier, StockTier.outOfStock);
      expect(ranked[3].pharmacy.id, 'nodata');
      expect(ranked[3].tier, StockTier.unknown);
    });

    test('out never appears above available even when much closer', () {
      final nearbyOut = pharmacy('near-out', lat: 30.83001);
      final distantLow = pharmacy('far-low', lat: 30.8390);
      final ranked = rankAll([
        (p: nearbyOut, u: update(nearbyOut, medicine, StockStatus.out, now: now)),
        (
          p: distantLow,
          u: update(
            distantLow,
            medicine,
            StockStatus.low,
            now: now,
            age: const Duration(hours: 30),
          ),
        ),
      ]);

      expect(ranked[0].pharmacy.id, 'far-low');
      expect(ranked[1].pharmacy.id, 'near-out');
    });
  });

  group('scoring', () {
    test('closer distance wins among otherwise-identical fresh entries', () {
      final near = pharmacy('near', lat: 30.83001, lng: 30.81001);
      final far = pharmacy('far', lat: 30.8410, lng: 30.8200);
      final ranked = rankAll([
        (
          p: far,
          u: update(far, medicine, StockStatus.inStock, now: now),
        ),
        (
          p: near,
          u: update(near, medicine, StockStatus.inStock, now: now),
        ),
      ]);
      expect(ranked[0].pharmacy.id, 'near');
      expect(ranked[0].score, greaterThan(ranked[1].score));
    });

    test('freshness decays to zero past the threshold', () {
      final stale = pharmacy('stale', lat: 30.8306, lng: 30.81006);
      final fresh = pharmacy('fresh', lat: 30.8306, lng: 30.81006);
      final ranked = rankAll([
        (
          p: stale,
          u: update(
            stale,
            medicine,
            StockStatus.inStock,
            now: now,
            age: const Duration(hours: 24),
          ),
        ),
        (
          p: fresh,
          u: update(fresh, medicine, StockStatus.inStock, now: now),
        ),
      ]);
      expect(ranked[0].pharmacy.id, 'fresh');
      expect(ranked[1].score, lessThan(ranked[0].score));
    });

    test('no-data pharmacy has a neutral score, never boosted by opens', () {
      final nearbyNoData = pharmacy('nodata', lat: 30.83001);
      final farFresh = pharmacy('far-fresh', lat: 30.8380);
      final ranked = rankAll([
        (p: nearbyNoData, u: null),
        (
          p: farFresh,
          u: update(farFresh, medicine, StockStatus.inStock, now: now),
        ),
      ]);
      expect(ranked[0].pharmacy.id, 'far-fresh');
    });
  });

  group('freshness flags', () {
    test('within one hour is fresh, older than day is unconfirmed', () {
      expect(
        update(pharmacy('a'), medicine, StockStatus.inStock, now: now)
            .isFreshAt(now),
        isTrue,
      );
      expect(
        update(
          pharmacy('b'),
          medicine,
          StockStatus.inStock,
          now: now,
          age: const Duration(hours: 25),
        ).isFreshAt(now),
        isFalse,
      );
      expect(
        isUnconfirmedFromAge(const Duration(hours: 25), now),
        isTrue,
      );
    });
  });
  group('disputes', () {
    PharmacyDispute dispute(Pharmacy p, {required Duration age}) =>
        PharmacyDispute(
          pharmacyId: p.id,
          medicineId: medicine,
          reason: StockDisputeReason.notThere,
          reportedAt: now.subtract(age),
          reporterId: 'device-1',
        );

    test('a patient dispute never promotes a tier', () {
      final out = pharmacy('out');
      final fresh = pharmacy('fresh', lat: 30.8390);
      final ranked = rankStockEntries(
        entries: [
          (pharmacy: out, update: update(out, medicine, StockStatus.out, now: now), dispute: dispute(out, age: const Duration(hours: 1))),
          (pharmacy: fresh, update: update(fresh, medicine, StockStatus.inStock, now: now), dispute: dispute(fresh, age: const Duration(hours: 1))),
        ],
        anchor: anchor,
        now: now,
      );

      final outEntry = ranked.singleWhere((r) => r.pharmacy.id == 'out');
      expect(outEntry.tier, StockTier.outOfStock);
      expect(outEntry.needsCheck, isTrue);

      final freshEntry = ranked.singleWhere((r) => r.pharmacy.id == 'fresh');
      expect(freshEntry.tier, StockTier.availableFresh);
      expect(freshEntry.needsCheck, isTrue);
    });

    test('a dispute with no confirmed status stays unknown', () {
      final noData = pharmacy('nodata');
      final ranked = rankStockEntries(
        entries: [
          (pharmacy: noData, update: null, dispute: dispute(noData, age: const Duration(hours: 1))),
        ],
        anchor: anchor,
        now: now,
      );
      expect(ranked.single.tier, StockTier.unknown);
      expect(ranked.single.needsCheck, isTrue);
    });

    test('a dispute expires once older than the configured expiry', () {
      final stale = pharmacy('stale');
      final fresh = pharmacy('fresh');
      final ranked = rankStockEntries(
        entries: [
          (
            pharmacy: stale,
            update: update(stale, medicine, StockStatus.inStock, now: now),
            dispute: dispute(
              stale,
              age: RankingConfig.disputeExpiry + const Duration(hours: 1),
            ),
          ),
          (
            pharmacy: fresh,
            update: update(fresh, medicine, StockStatus.inStock, now: now),
            dispute: dispute(fresh, age: const Duration(hours: 1)),
          ),
        ],
        anchor: anchor,
        now: now,
      );
      expect(ranked.singleWhere((r) => r.pharmacy.id == 'stale').needsCheck, isFalse);
      expect(ranked.singleWhere((r) => r.pharmacy.id == 'fresh').needsCheck, isTrue);
    });

    test('only swaps the reliability input, keeping weights and tier order', () {
      final plain = pharmacy('plain', lat: 30.83001, lng: 30.81001);
      final flagged = pharmacy('flagged', lat: 30.83001, lng: 30.81001);
      final ranked = rankStockEntries(
        entries: [
          (
            pharmacy: plain,
            update: update(plain, medicine, StockStatus.inStock, now: now),
            dispute: null,
          ),
          (
            pharmacy: flagged,
            update: update(flagged, medicine, StockStatus.inStock, now: now),
            dispute: dispute(flagged, age: const Duration(hours: 1)),
          ),
        ],
        anchor: anchor,
        now: now,
      );

      final plainEntry = ranked.singleWhere((r) => r.pharmacy.id == 'plain');
      final flaggedEntry = ranked.singleWhere((r) => r.pharmacy.id == 'flagged');

      expect(flaggedEntry.tier, plainEntry.tier);
      final expectedDrop =
          (1.0 - RankingConfig.disputedReliability) *
          RankingConfig.reliabilityWeight;
      expect(plainEntry.score - flaggedEntry.score, closeTo(expectedDrop, 1e-9));
    });
  });
}

bool isUnconfirmedFromAge(Duration age, DateTime now) {
  return now.difference(now.subtract(age)) > kStockFreshnessThreshold;
}