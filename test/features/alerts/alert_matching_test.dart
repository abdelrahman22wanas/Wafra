import 'package:flutter_test/flutter_test.dart';
import 'package:wafra/core/config/constants.dart';
import 'package:wafra/features/alerts/domain/alert_matching.dart';
import 'package:wafra/features/alerts/domain/restock_alert.dart';
import 'package:wafra/shared/domain/stock_types.dart';
import 'package:wafra/shared/models/enums.dart';
import 'package:wafra/shared/models/medicine.dart';
import 'package:wafra/shared/models/stock_dispute.dart';
import 'package:wafra/shared/models/stock_update.dart';

const GeoPoint _anchor = GeoPoint(30.8285, 30.8105);

Pharmacy _pharmacy({String id = 'ph-x', GeoPoint? geo}) => Pharmacy(
  id: id,
  name: 'صيدلية',
  address: 'شارع',
  phone: '+20 100 000 0000',
  geo: geo ?? _anchor,
);

PharmacyStockUpdate _update(
  DateTime now, {
  StockStatus status = StockStatus.inStock,
  Duration age = const Duration(minutes: 10),
}) => PharmacyStockUpdate(
  pharmacyId: 'ph-x',
  medicineId: 'med-x',
  status: status,
  reportedAt: now.subtract(age),
  confirmedByPharmacist: true,
);

StockCandidate _candidate({
  Pharmacy? pharmacy,
  PharmacyStockUpdate? update,
  PharmacyDispute? dispute,
}) => (pharmacy: pharmacy ?? _pharmacy(), update: update, dispute: dispute);

AlertEvent _event({
  String medicineId = 'med-x',
  String pharmacyId = 'ph-x',
  required DateTime firedAt,
  bool seen = false,
}) => AlertEvent(
  medicineId: medicineId,
  medicineName: 'دواء',
  pharmacyId: pharmacyId,
  pharmacyName: 'صيدلية',
  firedAt: firedAt,
  seen: seen,
);

void main() {
  final now = DateTime(2026, 1, 1, 12);

  group('isAlertWorthyCandidate', () {
    test('a confirmed fresh in-stock record within radius is worthy', () {
      expect(
        isAlertWorthyCandidate(
          _candidate(update: _update(now)),
          anchor: _anchor,
          radiusKm: 3,
          now: now,
        ),
        isTrue,
      );
    });

    test('a low stock record is still available and worthy', () {
      expect(
        isAlertWorthyCandidate(
          _candidate(update: _update(now, status: StockStatus.low)),
          anchor: _anchor,
          radiusKm: 3,
          now: now,
        ),
        isTrue,
      );
    });

    test('an out-of-stock record never fires', () {
      expect(
        isAlertWorthyCandidate(
          _candidate(update: _update(now, status: StockStatus.out)),
          anchor: _anchor,
          radiusKm: 5,
          now: now,
        ),
        isFalse,
      );
    });

    test('a stale record never fires', () {
      expect(
        isAlertWorthyCandidate(
          _candidate(update: _update(now, age: const Duration(hours: 26))),
          anchor: _anchor,
          radiusKm: 5,
          now: now,
        ),
        isFalse,
      );
    });

    test('an active dispute never fires even when the status is confirmed', () {
      final dispute = PharmacyDispute(
        pharmacyId: 'ph-x',
        medicineId: 'med-x',
        reason: StockDisputeReason.notThere,
        reportedAt: now.subtract(const Duration(hours: 2)),
        reporterId: 'install',
      );
      expect(
        isAlertWorthyCandidate(
          _candidate(update: _update(now), dispute: dispute),
          anchor: _anchor,
          radiusKm: 5,
          now: now,
        ),
        isFalse,
      );
    });

    test('a pharmacy outside the chosen radius never fires', () {
      expect(
        isAlertWorthyCandidate(
          _candidate(
            pharmacy: _pharmacy(geo: const GeoPoint(30.9, 31.0)),
            update: _update(now),
          ),
          anchor: _anchor,
          radiusKm: 1,
          now: now,
        ),
        isFalse,
      );
    });

    test('a missing report is never worthy', () {
      expect(
        isAlertWorthyCandidate(
          _candidate(),
          anchor: _anchor,
          radiusKm: 5,
          now: now,
        ),
        isFalse,
      );
    });
  });

  group('alertSuppressionFor', () {
    test('no history means no suppression', () {
      expect(
        alertSuppressionFor(
          existing: const [],
          medicineId: 'med-x',
          pharmacyId: 'ph-x',
          now: now,
        ),
        AlertSuppression.none,
      );
    });

    test('an unseen alert inside the window suppresses a repeat', () {
      expect(
        alertSuppressionFor(
          existing: [_event(firedAt: now.subtract(const Duration(hours: 2)))],
          medicineId: 'med-x',
          pharmacyId: 'ph-x',
          now: now,
        ),
        AlertSuppression.withinRepeatWindow,
      );
    });

    test('an unseen alert older than the window no longer suppresses', () {
      expect(
        alertSuppressionFor(
          existing: [_event(firedAt: now.subtract(const Duration(hours: 25)))],
          medicineId: 'med-x',
          pharmacyId: 'ph-x',
          now: now,
        ),
        AlertSuppression.none,
      );
    });

    test('a seen alert never repeats', () {
      expect(
        alertSuppressionFor(
          existing: [
            _event(firedAt: now.subtract(const Duration(days: 10)), seen: true),
          ],
          medicineId: 'med-x',
          pharmacyId: 'ph-x',
          now: now,
        ),
        AlertSuppression.seenAlready,
      );
    });

    test('a different pharmacy is unaffected', () {
      expect(
        alertSuppressionFor(
          existing: [_event(firedAt: now, pharmacyId: 'ph-other')],
          medicineId: 'med-x',
          pharmacyId: 'ph-x',
          now: now,
        ),
        AlertSuppression.none,
      );
    });
  });
}
