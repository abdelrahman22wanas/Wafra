import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wafra/features/alerts/data/alerts_repository.dart';
import 'package:wafra/features/alerts/domain/restock_alert.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  RestockAlertSubscription sub(String id, {double radiusKm = 3}) =>
      RestockAlertSubscription(
        medicineId: id,
        medicineName: 'دواء $id',
        radiusKm: radiusKm,
        createdAt: DateTime(2026, 1, 1),
      );

  AlertEvent event(String pharmacyId, {DateTime? firedAt}) => AlertEvent(
    medicineId: 'med-1',
    medicineName: 'دواء',
    pharmacyId: pharmacyId,
    pharmacyName: 'صيدلية',
    firedAt: firedAt ?? DateTime(2026, 1, 1, 12),
  );

  group('LocalAlertsRepository subscriptions', () {
    test('starts empty', () async {
      final repo = LocalAlertsRepository();
      expect(await repo.subscriptions(), isEmpty);
    });

    test('upsert adds then replaces a subscription', () async {
      final repo = LocalAlertsRepository();
      await repo.upsertSubscription(sub('med-1'));
      await repo.upsertSubscription(sub('med-2'));
      expect((await repo.subscriptions()).length, 2);

      await repo.upsertSubscription(sub('med-1', radiusKm: 5));
      final stored = await repo.subscriptions();
      expect(stored.length, 2);
      expect(
        stored.firstWhere((s) => s.medicineId == 'med-1').radiusKm,
        5,
      );
    });

    test('remove deletes only the requested medicine', () async {
      final repo = LocalAlertsRepository();
      await repo.upsertSubscription(sub('med-1'));
      await repo.upsertSubscription(sub('med-2'));
      await repo.removeSubscription('med-1');
      final stored = await repo.subscriptions();
      expect(stored.map((s) => s.medicineId), ['med-2']);
    });
  });

  group('LocalAlertsRepository events', () {
    test('add stores newest first and caps the feed', () async {
      final repo = LocalAlertsRepository(maxEvents: 2);
      await repo.addEvent(event('ph-1'));
      await repo.addEvent(event('ph-2'));
      await repo.addEvent(event('ph-3'));
      final stored = await repo.events();
      expect(stored.length, 2);
      expect(stored.first.pharmacyId, 'ph-3');
      expect(stored.last.pharmacyId, 'ph-2');
    });

    test('markAllEventsSeen flips every event to seen', () async {
      final repo = LocalAlertsRepository();
      await repo.addEvent(event('ph-1'));
      await repo.addEvent(event('ph-2'));
      await repo.markAllEventsSeen();
      expect((await repo.events()).every((e) => e.seen), isTrue);
    });

    test('clear removes the whole feed', () async {
      final repo = LocalAlertsRepository();
      await repo.addEvent(event('ph-1'));
      await repo.clearEvents();
      expect(await repo.events(), isEmpty);
    });
  });
}
