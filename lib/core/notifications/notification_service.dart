import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Whether the operating system will show notifications for this app.
///
/// Phase 1 only distinguishes "granted" from everything else, because the
/// Alerts tab keeps its in-app hint visible until the user grants permission.
enum NotificationPermission { granted, denied }

/// Thin seam around local notifications so features depend on an interface,
/// not on `flutter_local_notifications`. Tests use a fake implementation.
abstract interface class NotificationService {
  Future<void> initialize();

  Future<NotificationPermission> permissionStatus();

  Future<NotificationPermission> requestPermission();

  Future<void> show({
    required int id,
    required String title,
    required String body,
  });
}

/// [NotificationService] backed by `flutter_local_notifications`.
///
/// Immediate (non-scheduled) notifications only. Every call is best-effort: if
/// the platform is unsupported or the plugin throws, alerts simply fall back to
/// the in-app list.
class LocalNotificationService implements NotificationService {
  LocalNotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String channelId = 'wafra_stock_alerts_v1';

  // System-level strings (shown in Android settings, not the app UI).
  static const String channelName = 'Wafra stock alerts';
  static const String channelDescription =
      'تنبيهات توفر الأدوية / medicine alerts';

  static const AndroidNotificationDetails _details = AndroidNotificationDetails(
    channelId,
    channelName,
    channelDescription: channelDescription,
    importance: Importance.high,
    priority: Priority.high,
  );

  final FlutterLocalNotificationsPlugin _plugin;

  bool get _supported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  @override
  Future<void> initialize() async {
    if (!_supported) {
      return;
    }
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@drawable/ic_stat_wafra'),
          iOS: DarwinInitializationSettings(),
        ),
      );
    } catch (_) {
      // Best-effort: the in-app alert feed still works.
    }
  }

  @override
  Future<NotificationPermission> permissionStatus() async {
    if (!_supported) {
      return NotificationPermission.granted;
    }
    await initialize();
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android == null) {
        return NotificationPermission.granted;
      }
      final enabled = await android.areNotificationsEnabled();
      return enabled == true
          ? NotificationPermission.granted
          : NotificationPermission.denied;
    } catch (_) {
      return NotificationPermission.denied;
    }
  }

  @override
  Future<NotificationPermission> requestPermission() async {
    if (!_supported) {
      return NotificationPermission.granted;
    }
    await initialize();
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android == null) {
        return NotificationPermission.granted;
      }
      final granted = await android.requestNotificationsPermission();
      return granted == true
          ? NotificationPermission.granted
          : NotificationPermission.denied;
    } catch (_) {
      return NotificationPermission.denied;
    }
  }

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
  }) async {
    if (!_supported) {
      return;
    }
    await initialize();
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(android: _details),
      );
    } catch (_) {
      // Best-effort.
    }
  }
}

/// No-op [NotificationService] for tests and unsupported platforms.
class NoopNotificationService implements NotificationService {
  const NoopNotificationService();

  @override
  Future<void> initialize() async {}

  @override
  Future<NotificationPermission> permissionStatus() async =>
      NotificationPermission.granted;

  @override
  Future<NotificationPermission> requestPermission() async =>
      NotificationPermission.granted;

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
  }) async {}
}
