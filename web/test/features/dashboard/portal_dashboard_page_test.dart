import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafra_admin/core/theme/portal_theme.dart';
import 'package:wafra_admin/features/dashboard/portal_dashboard_client.dart';
import 'package:wafra_admin/features/dashboard/portal_dashboard_page.dart';
import 'package:wafra_admin/l10n/generated/app_localizations.dart';

class _DashboardClient implements PortalDashboardClient {
  @override
  Future<Map<String, dynamic>> summary(DateTime from, DateTime to) async => {
    'cards': [
      {
        'id': 'disputes_active',
        'value': null,
        'suppressed': true,
        'min_group_size': 10,
        'suppressed_groups': 1,
        'coverage_pct': null,
        'window': '48 hours',
        'as_of': '2026-12-01T00:00:00Z',
      },
    ],
  };
  @override
  Future<List<Map<String, dynamic>>> coverage() async => [];
  @override
  Future<List<Map<String, dynamic>>> pharmacies({
    int limit = 50,
    int offset = 0,
  }) async => [];
  @override
  Future<List<Map<String, dynamic>>> timeSeries({
    required String metric,
    required DateTime from,
    required DateTime to,
  }) async => [
    {'bucket_start': '2026-12-01', 'value': null, 'suppressed': true},
  ];
}

Widget _app() => MaterialApp(
  locale: const Locale('en'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  theme: PortalTheme.light(),
  home: const PortalDashboardPage(client: _DashboardClient()),
);

void main() {
  testWidgets('dashboard hides suppressed patient counts', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    expect(find.text('Coverage suppressed (<10)'), findsOneWidget);
    expect(find.text('Daily trend'), findsOneWidget);
    expect(find.text('Not measured'), findsNothing);
  });
}
