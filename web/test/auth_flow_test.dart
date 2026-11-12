import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafra_admin/core/config/portal_config.dart';
import 'package:wafra_admin/features/auth/portal_auth_client.dart';
import 'package:wafra_admin/features/shell/portal_shell.dart';

import 'fakes/fake_portal_auth_client.dart';
import 'fakes/fake_portal_clock.dart';
import 'support/test_app.dart';

FakePortalAuthClient _aal2Client() {
  return FakePortalAuthClient(
    hasSession: true,
    level: PortalAssuranceLevel.aal2,
    hasVerifiedTotp: true,
    signedInAt: DateTime.utc(2026, 1, 1, 9),
  );
}

void main() {
  testWidgets('unauthenticated user sees login and no portal page',
      (tester) async {
    final client = FakePortalAuthClient();

    await tester.pumpWidget(buildTestApp(client: client));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('authLoginScreen')), findsOneWidget);
    expect(find.byKey(const Key('loginEmail')), findsOneWidget);
    expect(find.byKey(const Key('loginSubmit')), findsOneWidget);
    expect(find.byKey(const Key('portalPageTitle')), findsNothing);
    expect(client.restoreCalls, 1);
  });

  testWidgets('restored session without server sign-in time is refused',
      (tester) async {
    // `lastSignInAt` is the only source of the 8-hour absolute start time on
    // restore. If the client stops returning it, the portal must fail closed
    // rather than start a fresh 8-hour window.
    final client = FakePortalAuthClient(
      hasSession: true,
      level: PortalAssuranceLevel.aal2,
      hasVerifiedTotp: true,
    );

    await tester.pumpWidget(buildTestApp(client: client));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('authLoginScreen')), findsOneWidget);
    expect(find.byKey(const Key('portalPageTitle')), findsNothing);
    expect(find.text('تعذّر التحقق من الجلسة. سجّل الدخول مرة أخرى.'),
        findsOneWidget);
    expect(client.signOutCalls, 1);
  });

  testWidgets('missing build-time defines show setup and make no auth calls',
      (tester) async {
    final client = FakePortalAuthClient();

    await tester.pumpWidget(
      buildTestApp(
        client: client,
        config: const PortalConfig(supabaseUrl: '', publishableKey: ''),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('authSetupScreen')), findsOneWidget);
    expect(find.byKey(const Key('authLoginScreen')), findsNothing);
    expect(find.text('SUPABASE_URL غير مضبوط.'), findsOneWidget);
    expect(find.text('SUPABASE_PUBLISHABLE_KEY غير مضبوط.'), findsOneWidget);
    expect(client.restoreCalls, 0);
    expect(client.signInCalls, 0);
  });

  testWidgets('missing publishable key alone shows setup and no auth calls',
      (tester) async {
    final client = FakePortalAuthClient();

    await tester.pumpWidget(
      buildTestApp(
        client: client,
        config: const PortalConfig(
          supabaseUrl: 'http://127.0.0.1:54321',
          publishableKey: '',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('authSetupScreen')), findsOneWidget);
    expect(find.text('SUPABASE_PUBLISHABLE_KEY غير مضبوط.'), findsOneWidget);
    expect(client.restoreCalls, 0);
  });

  testWidgets('password login without TOTP enrols before the shell appears',
      (tester) async {
    final client = FakePortalAuthClient();

    await tester.pumpWidget(buildTestApp(client: client));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('loginEmail')),
      'owner@wafra.local',
    );
    await tester.enterText(
      find.byKey(const Key('loginPassword')),
      'correct horse battery staple',
    );
    await tester.tap(find.byKey(const Key('loginSubmit')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('authEnrollmentScreen')), findsOneWidget);
    expect(find.byKey(const Key('totpSecret')), findsOneWidget);
    expect(find.byKey(const Key('portalPageTitle')), findsNothing);
    expect(client.level, PortalAssuranceLevel.aal1);
    expect(client.enrollCalls, 1);

    await tester.enterText(find.byKey(const Key('totpCode')), '123456');
    await tester.ensureVisible(find.byKey(const Key('totpVerify')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('totpVerify')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('portalPageTitle')), findsOneWidget);
    expect(find.byKey(const Key('authEnrollmentScreen')), findsNothing);
    expect(client.level, PortalAssuranceLevel.aal2);
  });

  testWidgets('aal1 with a verified factor shows the challenge, not the shell',
      (tester) async {
    final client = FakePortalAuthClient(
      hasSession: true,
      level: PortalAssuranceLevel.aal1,
      hasVerifiedTotp: true,
      signedInAt: DateTime.utc(2026, 1, 1, 9),
    );

    await tester.pumpWidget(buildTestApp(client: client));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('authChallengeScreen')), findsOneWidget);
    expect(find.byKey(const Key('portalPageTitle')), findsNothing);
    expect(client.accessCheckCalls, 0);

    await tester.enterText(find.byKey(const Key('totpCode')), '123456');
    await tester.tap(find.byKey(const Key('totpVerify')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('portalPageTitle')), findsOneWidget);
    expect(client.level, PortalAssuranceLevel.aal2);
    expect(client.challengeCalls, 1);
  });

  testWidgets('aal2 with no portal role sees no-access, not the shell',
      (tester) async {
    final client = _aal2Client()
      ..portalAccess = PortalAccessResult.denied;

    await tester.pumpWidget(buildTestApp(client: client));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('authNoAccessScreen')), findsOneWidget);
    expect(find.byKey(const Key('noAccessSignOut')), findsOneWidget);
    expect(find.byKey(const Key('portalPageTitle')), findsNothing);
    expect(find.byType(PortalShell), findsNothing);
    expect(client.accessCheckCalls, 1);

    await tester.tap(find.byKey(const Key('noAccessSignOut')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('authLoginScreen')), findsOneWidget);
    expect(client.signOutCalls, 1);
  });

  testWidgets('aal2 inactive portal user sees no-access, not the shell',
      (tester) async {
    final client = _aal2Client()
      ..portalAccess = PortalAccessResult.denied;

    await tester.pumpWidget(buildTestApp(client: client));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('authNoAccessScreen')), findsOneWidget);
    expect(find.byKey(const Key('portalPageTitle')), findsNothing);
    expect(find.byType(PortalShell), findsNothing);
    expect(client.accessCheckCalls, 1);
  });

  testWidgets('portal_me mfa_required returns to the TOTP challenge',
      (tester) async {
    final client = _aal2Client()
      ..portalAccess = PortalAccessResult.mfaRequired;

    await tester.pumpWidget(buildTestApp(client: client));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('authChallengeScreen')), findsOneWidget);
    expect(find.byKey(const Key('portalPageTitle')), findsNothing);
    expect(find.byType(PortalShell), findsNothing);
    expect(client.accessCheckCalls, 1);

    client.portalAccess = PortalAccessResult.granted;
    await tester.enterText(find.byKey(const Key('totpCode')), '123456');
    await tester.tap(find.byKey(const Key('totpVerify')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('portalPageTitle')), findsOneWidget);
    expect(client.accessCheckCalls, 2);
  });

  testWidgets('portal_me network failure shows a retryable error and retries',
      (tester) async {
    final client = _aal2Client()
      ..portalAccess = PortalAccessResult.retryable;

    await tester.pumpWidget(buildTestApp(client: client));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('authAccessErrorScreen')), findsOneWidget);
    expect(find.byKey(const Key('accessRetry')), findsOneWidget);
    expect(find.byKey(const Key('portalPageTitle')), findsNothing);
    expect(find.byType(PortalShell), findsNothing);

    client.portalAccess = PortalAccessResult.granted;
    await tester.tap(find.byKey(const Key('accessRetry')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('portalPageTitle')), findsOneWidget);
    expect(client.accessCheckCalls, 2);
  });

  testWidgets('invalid TOTP code keeps the challenge open', (tester) async {
    final client = FakePortalAuthClient(
      hasSession: true,
      level: PortalAssuranceLevel.aal1,
      hasVerifiedTotp: true,
      signedInAt: DateTime.utc(2026, 1, 1, 9),
    );

    await tester.pumpWidget(buildTestApp(client: client));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('totpCode')), '000000');
    await tester.tap(find.byKey(const Key('totpVerify')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('authChallengeScreen')), findsOneWidget);
    expect(find.byKey(const Key('portalPageTitle')), findsNothing);
    expect(find.text('رمز التحقق غير صحيح. تحقق من الوقت في جهازك وحاول مرة أخرى.'),
        findsOneWidget);
  });

  testWidgets('idle warning appears at 25 minutes', (tester) async {
    final clock = FakePortalClock();
    final client = _aal2Client();

    await tester.pumpWidget(buildTestApp(client: client, clock: clock));
    await tester.pumpAndSettle();

    clock.advance(const Duration(minutes: 25));
    await tester.pump(const Duration(seconds: 15));

    expect(find.byKey(const Key('idleWarning')), findsOneWidget);
    expect(find.byKey(const Key('staySignedIn')), findsOneWidget);
    expect(find.byKey(const Key('portalPageTitle')), findsOneWidget);

    await tester.tap(find.byKey(const Key('staySignedIn')));
    await tester.pump();

    expect(find.byKey(const Key('idleWarning')), findsNothing);
    expect(find.byKey(const Key('portalPageTitle')), findsOneWidget);
  });

  testWidgets('idle sign-out happens at 30 minutes', (tester) async {
    final clock = FakePortalClock();
    final client = _aal2Client();

    await tester.pumpWidget(buildTestApp(client: client, clock: clock));
    await tester.pumpAndSettle();

    clock.advance(const Duration(minutes: 25));
    await tester.pump(const Duration(seconds: 15));
    expect(find.byKey(const Key('idleWarning')), findsOneWidget);

    clock.advance(const Duration(minutes: 5));
    await tester.pump(const Duration(seconds: 15));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('authLoginScreen')), findsOneWidget);
    expect(find.byKey(const Key('portalPageTitle')), findsNothing);
    expect(find.text('تم تسجيل الخروج بعد 30 دقيقة من عدم النشاط.'),
        findsOneWidget);
    expect(client.signOutCalls, 1);
  });

  testWidgets('absolute 8-hour lifetime is checked on navigation',
      (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final clock = FakePortalClock();
    final client = _aal2Client();

    await tester.pumpWidget(buildTestApp(client: client, clock: clock));
    await tester.pumpAndSettle();

    clock.advance(const Duration(hours: 8));
    await tester.tap(find.text('اعتماد الصيدليات'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('authLoginScreen')), findsOneWidget);
    expect(find.text('انتهت الجلسة بعد 8 ساعات. سجّل الدخول مرة أخرى.'),
        findsOneWidget);
    expect(client.signOutCalls, 1);
  });

  testWidgets('deliberate sign-out returns to login', (tester) async {
    final client = _aal2Client();

    await tester.pumpWidget(buildTestApp(client: client));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('portalSignOut')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('authLoginScreen')), findsOneWidget);
    expect(find.text('تم تسجيل الخروج.'), findsOneWidget);
    expect(client.signOutCalls, 1);
  });

  testWidgets('invalid credentials show an error and stay on login',
      (tester) async {
    final client = FakePortalAuthClient(failSignIn: true);

    await tester.pumpWidget(buildTestApp(client: client));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('loginEmail')),
      'owner@wafra.local',
    );
    await tester.enterText(
      find.byKey(const Key('loginPassword')),
      'wrong password',
    );
    await tester.tap(find.byKey(const Key('loginSubmit')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('authLoginScreen')), findsOneWidget);
    expect(find.byKey(const Key('portalPageTitle')), findsNothing);
    expect(find.text('البريد الإلكتروني أو كلمة المرور غير صحيحة.'),
        findsOneWidget);
    expect(client.signInCalls, 1);
  });
}
