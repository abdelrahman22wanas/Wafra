import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafra_admin/core/theme/portal_theme.dart';
import 'package:wafra_admin/features/exports/portal_exports_client.dart';
import 'package:wafra_admin/features/exports/portal_exports_page.dart';
import 'package:wafra_admin/l10n/generated/app_localizations.dart';

class _ExportsClient implements PortalExportsClient {
  final requests = <String>[];
  final cancellations = <String>[];
  @override
  Future<bool> canExportAudit() async => false;
  @override
  Future<bool> canRequest() async => true;
  @override
  Future<void> cancel(String jobId) async {
    cancellations.add(jobId);
  }

  @override
  Future<String> download(String jobId) async => 'https://example.test/signed';
  @override
  Future<List<PortalExportJob>> listJobs() async => [
    PortalExportJob(
      id: 'job-1',
      kind: 'dashboard_csv',
      status: 'queued',
      createdAt: DateTime.utc(2026, 12, 1),
    ),
  ];
  @override
  Future<void> request(String kind) async {
    requests.add(kind);
  }
}

void main() {
  testWidgets('requests an aggregate export and shows queued jobs', (
    tester,
  ) async {
    final client = _ExportsClient();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: PortalTheme.light(),
        home: PortalExportsPage(client: client),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Queued'), findsOneWidget);
    await tester.tap(find.byKey(const Key('requestExport')));
    await tester.pumpAndSettle();
    expect(client.requests, ['dashboard_csv']);
  });
}
