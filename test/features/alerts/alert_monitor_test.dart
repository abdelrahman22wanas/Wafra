import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wafra/core/notifications/notification_service.dart';
import 'package:wafra/features/alerts/application/alerts_providers.dart';
import 'package:wafra/shared/data/catalog_providers.dart';
import 'package:wafra/shared/data/catalog_repository.dart';

/// A [NotificationService] that records what would have been shown.
class _RecordingNotificationService implements NotificationService {
  final List<String> titles = [];
  final List<String> bodies = [];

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
  }) async {
    titles.add(title);
    bodies.add(body);
  }
}

/// Exposes a [Ref] so tests can build an [AlertMonitor] without the auto-run
/// side effect of reading [alertMonitorProvider].
final _refProvider = Provider<Ref>((ref) => ref);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('fires one alert per fresh confirmed pharmacy and never repeats', () async {
    final notifications = _RecordingNotificationService();
    final container = ProviderContainer(
      overrides: [
        catalogRepositoryProvider.overrideWithValue(MockCatalogRepository()),
        notificationServiceProvider.overrideWithValue(notifications),
      ],
    );
    addTearDown(container.dispose);

    await container
        .read(alertSubscriptionsProvider.notifier)
        .follow(
          medicineId: 'med-panadol-extra',
          medicineName: 'بانادول إكسترا',
          radiusKm: 5,
        );

    final monitor = AlertMonitor(container.read(_refProvider));

    final first = await monitor.evaluate();
    expect(
      first.map((e) => e.pharmacyId).toSet(),
      {'ph-alhakeem', 'ph-alrasheed'},
      reason: 'only fresh, confirmed, available, nearby records alert',
    );
    expect(notifications.bodies.length, first.length);
    expect(notifications.bodies.every((b) => b.contains('بانادول')), isTrue);
    expect(notifications.bodies.any((b) => b.contains('!')), isFalse);

    // Same stock, unseen events inside the repeat window: nothing new.
    final second = await monitor.evaluate();
    expect(second, isEmpty);
    expect(notifications.bodies.length, first.length);
  });

  test('does nothing when nothing is followed', () async {
    final notifications = _RecordingNotificationService();
    final container = ProviderContainer(
      overrides: [
        catalogRepositoryProvider.overrideWithValue(MockCatalogRepository()),
        notificationServiceProvider.overrideWithValue(notifications),
      ],
    );
    addTearDown(container.dispose);

    final monitor = AlertMonitor(container.read(_refProvider));
    expect(await monitor.evaluate(), isEmpty);
    expect(notifications.bodies, isEmpty);
  });
}
