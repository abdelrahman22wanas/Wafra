import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/restock_alert.dart';

/// Local persistence for stock-alert subscriptions and the fired alert feed.
///
/// Phase 1 keeps everything on the device (SharedPreferences); a networked
/// implementation can satisfy the same contract later.
abstract interface class AlertsRepository {
  Future<List<RestockAlertSubscription>> subscriptions();

  Future<void> upsertSubscription(RestockAlertSubscription subscription);

  Future<void> removeSubscription(String medicineId);

  /// Fired alerts, newest first.
  Future<List<AlertEvent>> events();

  Future<void> addEvent(AlertEvent event);

  Future<void> markAllEventsSeen();

  Future<void> clearEvents();
}

/// [AlertsRepository] backed by SharedPreferences JSON, keyed `restock_alerts_v2`.
class LocalAlertsRepository implements AlertsRepository {
  LocalAlertsRepository({this.maxEvents = 50});

  static const String _subscriptionsKey = 'restock_alerts_v2';
  static const String _eventsKey = 'restock_alert_events_v1';

  /// Upper bound on the stored feed so it cannot grow without limit.
  final int maxEvents;

  @override
  Future<List<RestockAlertSubscription>> subscriptions() async {
    final prefs = await SharedPreferences.getInstance();
    return _decode(prefs.getString(_subscriptionsKey))
        .map(RestockAlertSubscription.fromJson)
        .whereType<RestockAlertSubscription>()
        .toList();
  }

  @override
  Future<void> upsertSubscription(RestockAlertSubscription subscription) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await subscriptions();
    final exists = current.any(
      (s) => s.medicineId == subscription.medicineId,
    );
    final next = exists
        ? [
            for (final s in current)
              if (s.medicineId == subscription.medicineId) subscription else s,
          ]
        : [...current, subscription];
    await prefs.setString(
      _subscriptionsKey,
      jsonEncode([for (final s in next) s.toJson()]),
    );
  }

  @override
  Future<void> removeSubscription(String medicineId) async {
    final prefs = await SharedPreferences.getInstance();
    final next = await subscriptions();
    next.removeWhere((s) => s.medicineId == medicineId);
    await prefs.setString(
      _subscriptionsKey,
      jsonEncode([for (final s in next) s.toJson()]),
    );
  }

  @override
  Future<List<AlertEvent>> events() async {
    final prefs = await SharedPreferences.getInstance();
    return _decode(prefs.getString(_eventsKey))
        .map(AlertEvent.fromJson)
        .whereType<AlertEvent>()
        .toList();
  }

  @override
  Future<void> addEvent(AlertEvent event) async {
    final prefs = await SharedPreferences.getInstance();
    final next = [event, ...await events()];
    if (next.length > maxEvents) {
      next.removeRange(maxEvents, next.length);
    }
    await prefs.setString(
      _eventsKey,
      jsonEncode([for (final e in next) e.toJson()]),
    );
  }

  @override
  Future<void> markAllEventsSeen() async {
    final prefs = await SharedPreferences.getInstance();
    final next = [
      for (final event in await events()) event.copyWith(seen: true),
    ];
    await prefs.setString(
      _eventsKey,
      jsonEncode([for (final e in next) e.toJson()]),
    );
  }

  @override
  Future<void> clearEvents() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_eventsKey);
  }

  List<Map<String, Object?>> _decode(String? raw) {
    if (raw == null || raw.isEmpty) {
      return const [];
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return const [];
      }
      return [
        for (final item in decoded)
          if (item is Map) item.cast<String, Object?>(),
      ];
    } catch (_) {
      return const [];
    }
  }
}
