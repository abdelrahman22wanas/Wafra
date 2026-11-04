import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/utils/bidi.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/data/catalog_providers.dart';
import '../data/alerts_repository.dart';
import '../domain/alert_matching.dart';
import '../domain/restock_alert.dart';

/// Local store for alert subscriptions and the fired alert feed.
final alertsRepositoryProvider = Provider<AlertsRepository>(
  (ref) => LocalAlertsRepository(),
);

/// Local notifications. Overridden with a fake in tests.
final notificationServiceProvider = Provider<NotificationService>(
  (ref) => LocalNotificationService(),
);

/// Medicines the patient follows, with the radius they chose.
class AlertSubscriptionsNotifier
    extends AsyncNotifier<List<RestockAlertSubscription>> {
  @override
  Future<List<RestockAlertSubscription>> build() =>
      ref.watch(alertsRepositoryProvider).subscriptions();

  Future<void> follow({
    required String medicineId,
    required String medicineName,
    required double radiusKm,
  }) async {
    final subscription = RestockAlertSubscription(
      medicineId: medicineId,
      medicineName: medicineName,
      radiusKm: radiusKm,
      createdAt: DateTime.now(),
    );
    await ref.read(alertsRepositoryProvider).upsertSubscription(subscription);
    final current = state.value ?? const <RestockAlertSubscription>[];
    state = AsyncData([
      for (final s in current)
        if (s.medicineId != medicineId) s,
      subscription,
    ]);
  }

  Future<void> updateRadius(String medicineId, double radiusKm) async {
    final current = state.value ?? const <RestockAlertSubscription>[];
    final existing = current
        .where((s) => s.medicineId == medicineId)
        .firstOrNull;
    if (existing == null) {
      return;
    }
    final next = existing.copyWith(radiusKm: radiusKm);
    await ref.read(alertsRepositoryProvider).upsertSubscription(next);
    state = AsyncData([
      for (final s in current)
        if (s.medicineId == medicineId) next else s,
    ]);
  }

  Future<void> unfollow(String medicineId) async {
    await ref.read(alertsRepositoryProvider).removeSubscription(medicineId);
    final current = state.value ?? const <RestockAlertSubscription>[];
    state = AsyncData([
      for (final s in current)
        if (s.medicineId != medicineId) s,
    ]);
  }
}

final alertSubscriptionsProvider =
    AsyncNotifierProvider<
      AlertSubscriptionsNotifier,
      List<RestockAlertSubscription>
    >(AlertSubscriptionsNotifier.new);

/// Whether [medicineId] is currently followed.
final isFollowingAlertProvider = Provider.family<bool, String>((
  ref,
  medicineId,
) {
  final subs = ref.watch(alertSubscriptionsProvider).value;
  return subs?.any((s) => s.medicineId == medicineId) ?? false;
});

/// The follow record for [medicineId], if any (used to pre-fill the sheet).
final alertSubscriptionForProvider =
    Provider.family<RestockAlertSubscription?, String>((ref, medicineId) {
      final subs = ref.watch(alertSubscriptionsProvider).value;
      return subs?.where((s) => s.medicineId == medicineId).firstOrNull;
    });

/// The fired alert feed, newest first.
class AlertEventsNotifier extends AsyncNotifier<List<AlertEvent>> {
  @override
  Future<List<AlertEvent>> build() =>
      ref.watch(alertsRepositoryProvider).events();

  Future<void> add(AlertEvent event) async {
    await ref.read(alertsRepositoryProvider).addEvent(event);
    state = AsyncData([event, ...state.value ?? const <AlertEvent>[]]);
  }

  Future<void> markAllSeen() async {
    final current = state.value ?? const <AlertEvent>[];
    if (current.every((e) => e.seen)) {
      return;
    }
    await ref.read(alertsRepositoryProvider).markAllEventsSeen();
    state = AsyncData([
      for (final event in current) event.copyWith(seen: true),
    ]);
  }

  Future<void> clear() async {
    await ref.read(alertsRepositoryProvider).clearEvents();
    state = const AsyncData([]);
  }
}

final alertEventsProvider =
    AsyncNotifierProvider<AlertEventsNotifier, List<AlertEvent>>(
      AlertEventsNotifier.new,
    );

/// Number of fired alerts the patient has not opened the tab to see yet.
final unseenAlertEventsCountProvider = Provider<int>((ref) {
  final events = ref.watch(alertEventsProvider).value;
  return events?.where((e) => !e.seen).length ?? 0;
});

/// OS notification permission, loaded once and refreshed on request.
class NotificationPermissionNotifier
    extends AsyncNotifier<NotificationPermission> {
  @override
  Future<NotificationPermission> build() =>
      ref.watch(notificationServiceProvider).permissionStatus();

  Future<void> request() async {
    state = const AsyncLoading();
    final result = await ref
        .read(notificationServiceProvider)
        .requestPermission();
    state = AsyncData(result);
  }
}

final notificationPermissionProvider =
    AsyncNotifierProvider<
      NotificationPermissionNotifier,
      NotificationPermission
    >(NotificationPermissionNotifier.new);

/// Lives for the whole signed-in session: re-runs alert matching whenever a
/// stock report is recorded (there is no backend, so that is the only trigger).
final alertMonitorProvider = Provider<AlertMonitor>((ref) {
  final monitor = AlertMonitor(ref);
  ref.listen(stockVersionProvider, (_, _) {
    unawaited(monitor.evaluate());
  });
  unawaited(monitor.evaluate());
  return monitor;
});

/// Evaluates followed medicines against current stock and emits new alerts.
///
/// Phase 1 is device-local (`docs/ux/feature-4.md`): alerts only fire for stock
/// changes made on this device. The matching rule itself lives in
/// `alert_matching.dart` and reuses the shared ranking classification.
class AlertMonitor {
  AlertMonitor(this._ref);

  final Ref _ref;

  Future<List<AlertEvent>> evaluate() async {
    final catalog = _ref.read(catalogRepositoryProvider);
    final alerts = _ref.read(alertsRepositoryProvider);
    final subscriptions = await alerts.subscriptions();
    if (subscriptions.isEmpty) {
      return const [];
    }

    final anchor = _ref.read(userLocationProvider);
    final now = DateTime.now();
    final existing = [...await alerts.events()];
    final emitted = <AlertEvent>[];

    for (final subscription in subscriptions) {
      final candidates = await catalog.stockCandidatesFor(
        subscription.medicineId,
      );
      for (final candidate in candidates) {
        final worthy = isAlertWorthyCandidate(
          candidate,
          anchor: anchor,
          radiusKm: subscription.radiusKm,
          now: now,
        );
        if (!worthy) {
          continue;
        }
        final suppression = alertSuppressionFor(
          existing: existing,
          medicineId: subscription.medicineId,
          pharmacyId: candidate.pharmacy.id,
          now: now,
        );
        if (suppression != AlertSuppression.none) {
          continue;
        }
        final event = AlertEvent(
          medicineId: subscription.medicineId,
          medicineName: subscription.medicineName,
          pharmacyId: candidate.pharmacy.id,
          pharmacyName: candidate.pharmacy.name,
          firedAt: now,
        );
        await alerts.addEvent(event);
        existing.add(event);
        emitted.add(event);
      }
    }

    if (emitted.isEmpty) {
      return const [];
    }

    _ref.invalidate(alertEventsProvider);

    final service = _ref.read(notificationServiceProvider);
    final l10n = await AppLocalizations.delegate.load(_ref.read(localeProvider));
    for (final event in emitted) {
      await service.show(
        id: event.hashCode & 0x7fffffff,
        title: l10n.alertsNotificationTitle,
        body: l10n.alertsAlert(
          isolateLtr(event.medicineName),
          event.pharmacyName,
        ),
      );
    }
    return emitted;
  }
}
