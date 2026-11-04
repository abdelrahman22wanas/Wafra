import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wafra/core/notifications/notification_service.dart';
import 'package:wafra/features/alerts/application/alerts_providers.dart';
import 'package:wafra/features/alerts/presentation/alerts_page.dart';
import 'package:wafra/l10n/generated/app_localizations.dart';

class _FakeNotifications implements NotificationService {
  _FakeNotifications({this.grantOnRequest = true});

  final bool grantOnRequest;
  NotificationPermission permission = NotificationPermission.denied;
  int requests = 0;

  @override
  Future<void> initialize() async {}

  @override
  Future<NotificationPermission> permissionStatus() async => permission;

  @override
  Future<NotificationPermission> requestPermission() async {
    requests++;
    if (grantOnRequest) {
      permission = NotificationPermission.granted;
    }
    return permission;
  }

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
  }) async {}
}

void main() {
  late AppLocalizations l10n;

  setUpAll(() async {
    l10n = await AppLocalizations.delegate.load(const Locale('ar'));
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Widget wrap({NotificationService? notifications}) {
    return ProviderScope(
      overrides: [
        notificationServiceProvider.overrideWithValue(
          notifications ?? _FakeNotifications(),
        ),
      ],
      child: const MaterialApp(
        locale: Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: AlertsPage(),
      ),
    );
  }

  testWidgets('shows the permission explainer and the empty state', (
    tester,
  ) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.text(l10n.alertsPermissionTitle), findsOneWidget);
    expect(find.text(l10n.alertsPermissionBody), findsOneWidget);
    expect(find.text(l10n.alertsPermissionAllow), findsOneWidget);
    expect(find.text(l10n.alertsEmptyTitle), findsOneWidget);
  });

  testWidgets('allowing notifications hides the explainer', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await tester.tap(find.text(l10n.alertsPermissionAllow));
    await tester.pumpAndSettle();

    expect(find.text(l10n.alertsPermissionTitle), findsNothing);
  });

  testWidgets('Not now hides the explainer without asking the OS', (
    tester,
  ) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await tester.tap(find.text(l10n.alertsPermissionNotNow));
    await tester.pumpAndSettle();

    expect(find.text(l10n.alertsPermissionTitle), findsNothing);
  });

  testWidgets('a denied request keeps the in-tab hint', (tester) async {
    await tester.pumpWidget(
      wrap(notifications: _FakeNotifications(grantOnRequest: false)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(l10n.alertsPermissionAllow));
    await tester.pumpAndSettle();

    expect(find.text(l10n.alertsPermissionDeniedHint), findsOneWidget);
    expect(find.text(l10n.alertsPermissionEnable), findsOneWidget);
    expect(find.text(l10n.alertsPermissionNotNow), findsNothing);
  });
}
