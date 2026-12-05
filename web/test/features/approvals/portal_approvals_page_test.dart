import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafra_admin/core/theme/portal_theme.dart';
import 'package:wafra_admin/features/approvals/portal_approvals_client.dart';
import 'package:wafra_admin/features/approvals/portal_approvals_page.dart';
import 'package:wafra_admin/l10n/generated/app_localizations.dart';

class _FakeApprovalsClient implements PortalApprovalsClient {
  final calls = <(String, String?, int, int)>[];
  final decisions = <(String, String, String?, String)>[];
  bool failRead = false;

  @override
  Future<List<PortalApproval>> listApprovals({
    required String status,
    String? query,
    int limit = 50,
    int offset = 0,
  }) async {
    calls.add((status, query, limit, offset));
    if (failRead) throw Exception('read failed');
    return [
      PortalApproval(
        profileId: 'profile-1',
        requestId: 'request-1',
        displayName: 'Mina Pharmacist',
        phoneMasked: '••••1234',
        pharmacyId: 'pharmacy-1',
        pharmacyName: 'Al Shifa',
        submittedAt: DateTime.utc(2026, 1, 4),
        status: 'pending',
        source: 'request',
      ),
    ];
  }

  @override
  Future<void> decide({
    required String profileId,
    required String decision,
    String? pharmacyId,
    required String note,
  }) async {
    decisions.add((profileId, decision, pharmacyId, note));
  }
}

Widget _app(PortalApprovalsClient? client) => MaterialApp(
  locale: const Locale('en'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  theme: PortalTheme.light(),
  home: PortalApprovalsPage(client: client),
);

void main() {
  testWidgets('shows masked requests and requires a note to reject', (
    tester,
  ) async {
    final client = _FakeApprovalsClient();
    await tester.pumpWidget(_app(client));
    await tester.pumpAndSettle();

    expect(find.text('Mina Pharmacist'), findsOneWidget);
    expect(find.text('••••1234'), findsOneWidget);
    expect(find.text('pending'), findsOneWidget);
    await tester.tap(find.text('Reject'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('approvalConfirmReview')));
    await tester.pumpAndSettle();
    expect(find.text('Reject request'), findsOneWidget);
    expect(client.decisions, isEmpty);

    await tester.enterText(
      find.byKey(const Key('approvalReviewNote')),
      'Licence details do not match',
    );
    await tester.tap(find.byKey(const Key('approvalConfirmReview')));
    await tester.pumpAndSettle();

    expect(client.decisions, [
      ('profile-1', 'reject', null, 'Licence details do not match'),
    ]);
  });

  testWidgets('search is sent to the permission-checked queue RPC', (
    tester,
  ) async {
    final client = _FakeApprovalsClient();
    await tester.pumpWidget(_app(client));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('approvalSearch')), 'Mina');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(client.calls.last.$1, 'pending');
    expect(client.calls.last.$2, 'Mina');
  });

  testWidgets('shows unavailable and read failure states', (tester) async {
    await tester.pumpWidget(_app(null));
    await tester.pumpAndSettle();
    expect(
      find.text('The approvals service is not configured for this build.'),
      findsOneWidget,
    );

    final client = _FakeApprovalsClient()..failRead = true;
    await tester.pumpWidget(_app(client));
    await tester.pumpAndSettle();
    expect(find.text('Could not load verification requests.'), findsOneWidget);
  });
}
