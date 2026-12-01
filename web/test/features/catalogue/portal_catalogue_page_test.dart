import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafra_admin/core/theme/portal_theme.dart';
import 'package:wafra_admin/features/catalogue/portal_catalogue_client.dart';
import 'package:wafra_admin/features/catalogue/portal_catalogue_page.dart';
import 'package:wafra_admin/l10n/generated/app_localizations.dart';

class _FakeCatalogueClient implements PortalCatalogueClient {
  final build = PortalCatalogueBuild(
    id: 'build-1',
    version: 42,
    schemaVersion: 3,
    builtAt: DateTime.utc(2026, 1, 4),
    sourceDataset: 'catalogue-v42',
    sourceLicense: 'CC BY-NC',
    rowCount: 25066,
    checksum: 'abc123',
  );
  final issue = PortalCatalogueIssue(
    id: 'issue-1',
    medicineId: 'MED-12',
    issueType: 'missing_strength',
    severity: 'major',
    status: 'open',
    createdAt: DateTime.utc(2026, 1, 4),
    updatedAt: DateTime.utc(2026, 1, 4),
    note: 'Strength is missing',
  );
  final updates = <(String, String, String?)>[];
  final creations = <(String, String, String, String, String)>[];

  @override
  Future<List<PortalCatalogueBuild>> listBuilds({int limit = 20}) async => [
    build,
  ];

  @override
  Future<List<PortalCatalogueMetric>> listQualityMetrics(
    String buildId,
  ) async => [
    const PortalCatalogueMetric(
      key: 'missing_price',
      measured: true,
      value: 12,
      denominator: 25066,
      share: 0.0004,
    ),
  ];

  @override
  Future<List<PortalCatalogueIssue>> listIssues({
    String? status,
    String? issueType,
    int limit = 50,
    int offset = 0,
  }) async => [issue];

  @override
  Future<void> createIssue({
    required String buildId,
    required String medicineId,
    required String issueType,
    required String severity,
    required String note,
  }) async {
    creations.add((buildId, medicineId, issueType, severity, note));
  }

  @override
  Future<void> updateIssue({
    required PortalCatalogueIssue issue,
    required String status,
    String? resolvedInBuildId,
  }) async {
    updates.add((issue.id, status, resolvedInBuildId));
  }
}

Widget _app(PortalCatalogueClient? client) => MaterialApp(
  locale: const Locale('en'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  theme: PortalTheme.light(),
  home: PortalCataloguePage(client: client),
);

void main() {
  testWidgets('loads build metrics and triages an issue', (tester) async {
    final client = _FakeCatalogueClient();
    await tester.pumpWidget(_app(client));
    await tester.pumpAndSettle();

    expect(find.text('Version 42'), findsOneWidget);
    expect(find.text('missing_price'), findsOneWidget);
    expect(find.text('MED-12'), findsOneWidget);

    await tester.tap(find.text('Mark as triaged'));
    await tester.pumpAndSettle();
    expect(client.updates.single, ('issue-1', 'triaged', null));
  });

  testWidgets('creates an issue against the selected build', (tester) async {
    final client = _FakeCatalogueClient();
    await tester.pumpWidget(_app(client));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('catalogueNewIssueButton')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('catalogueMedicineId')),
      'MED-99',
    );
    await tester.enterText(
      find.byKey(const Key('catalogueIssueType')),
      'missing_form',
    );
    await tester.tap(find.byKey(const Key('catalogueCreateIssue')));
    await tester.pumpAndSettle();

    expect(client.creations.single, (
      'build-1',
      'MED-99',
      'missing_form',
      'moderate',
      '',
    ));
  });

  testWidgets('shows an unavailable state without a backend', (tester) async {
    await tester.pumpWidget(_app(null));
    await tester.pumpAndSettle();
    expect(
      find.text('Catalogue service is not configured for this build.'),
      findsOneWidget,
    );
  });
}
