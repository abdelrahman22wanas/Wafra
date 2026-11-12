import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafra_admin/features/auth/portal_auth_client.dart';

import 'fakes/fake_portal_auth_client.dart';
import 'support/test_app.dart';

String _pageTitle(WidgetTester tester) {
  final text = tester.widget<Text>(find.byKey(const Key('portalPageTitle')));
  return text.data!;
}

FakePortalAuthClient _signedInClient() {
  return FakePortalAuthClient(
    hasSession: true,
    level: PortalAssuranceLevel.aal2,
    hasVerifiedTotp: true,
    signedInAt: DateTime.utc(2026, 1, 1, 9),
  );
}

void main() {
  testWidgets('shell starts in Arabic and lists every destination',
      (tester) async {
    await tester.pumpWidget(buildTestApp(client: _signedInClient()));
    await tester.pumpAndSettle();

    expect(find.text('إدارة وفرة'), findsOneWidget);
    expect(find.text('لم يتم تنفيذه بعد'), findsOneWidget);
    expect(_pageTitle(tester), 'تسجيل الدخول');
    expect(find.byKey(const Key('portalSignOut')), findsOneWidget);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    for (final label in <String>[
      'تسجيل الدخول',
      'اعتماد الصيدليات',
      'دليل الصيدليات',
      'جودة دليل الأدوية',
      'حالة الوصفات',
      'مراجعة التكافؤ',
      'لوحة النقص',
      'التصدير',
      'سجل التدقيق',
      'الموظفون والأدوار',
    ]) {
      expect(find.text(label), findsWidgets, reason: 'missing $label');
    }
  });

  testWidgets('navigation switches the placeholder page', (tester) async {
    await tester.pumpWidget(buildTestApp(client: _signedInClient()));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    await tester.tap(find.text('اعتماد الصيدليات'));
    await tester.pumpAndSettle();

    expect(_pageTitle(tester), 'اعتماد الصيدليات');
    expect(find.text('لم يتم تنفيذه بعد'), findsOneWidget);
  });

  testWidgets('language switch renders English and flips direction',
      (tester) async {
    await tester.pumpWidget(buildTestApp(client: _signedInClient()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('العربية').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('English').last);
    await tester.pumpAndSettle();

    expect(find.text('Wafra Admin'), findsOneWidget);
    expect(find.text('Not implemented yet'), findsOneWidget);
    expect(_pageTitle(tester), 'Login');
    expect(
      Directionality.of(tester.element(find.byType(Scaffold))),
      TextDirection.ltr,
    );
  });

  testWidgets('wide layout uses a navigation rail', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(buildTestApp(client: _signedInClient()));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byIcon(Icons.menu), findsNothing);
    expect(find.text('الموظفون والأدوار'), findsOneWidget);
  });
}
