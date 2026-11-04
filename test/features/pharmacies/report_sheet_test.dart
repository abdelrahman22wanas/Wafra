import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wafra/core/theme/app_colors.dart';
import 'package:wafra/core/widgets/report_sheet.dart';
import 'package:wafra/features/pharmacies/presentation/pharmacy_details_page.dart';
import 'package:wafra/l10n/generated/app_localizations.dart';
import 'package:wafra/shared/data/catalog_providers.dart';
import 'package:wafra/shared/data/catalog_repository.dart';
import 'package:wafra/shared/models/stock_dispute.dart';
import 'package:wafra/shared/models/stock_update.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Widget wrap(Widget child, CatalogRepository repository) {
    return ProviderScope(
      overrides: [catalogRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: ThemeData(
          useMaterial3: true,
          extensions: const [AppSemanticColors.light],
        ),
        home: child,
      ),
    );
  }

  Widget openSheet(CatalogRepository repository) {
    return wrap(
      Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: ElevatedButton(
              onPressed: () => ReportSheet.show(
                context,
                medicineId: 'med-panadol-extra',
                medicineName: 'بانادول إكسترا',
                pharmacyId: 'ph-alnour',
                pharmacyName: 'صيدلية النور',
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
      repository,
    );
  }

  group('ReportSheet', () {
    testWidgets('records a dispute without changing the confirmed stock', (
      tester,
    ) async {
      final repository = MockCatalogRepository();
      await tester.pumpWidget(openSheet(repository));

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Report wrong stock'), findsWidgets);

      final submit = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Submit report'),
      );
      expect(
        submit.onPressed,
        isNull,
        reason: 'disabled until a reason is chosen',
      );

      // The old "patient report" status options must no longer exist.
      expect(find.text('In stock'), findsNothing);
      expect(find.text('Out of stock'), findsNothing);

      await tester.tap(find.text('Not there'));
      await tester.pump();

      await tester.tap(find.text('Submit report'));
      await tester.pumpAndSettle();

      expect(find.text('Thanks for the heads-up'), findsOneWidget);

      final dispute = await repository.latestDispute(
        'ph-alnour',
        'med-panadol-extra',
      );
      expect(dispute, isNotNull);
      expect(dispute!.reason, StockDisputeReason.notThere);

      // The confirmed report is untouched by a patient dispute.
      final update = await repository.latestUpdate(
        'ph-alnour',
        'med-panadol-extra',
      );
      expect(update!.source, StockUpdateSource.pharmacist);
    });

    testWidgets('rejects a second report from the same device the same day', (
      tester,
    ) async {
      final repository = MockCatalogRepository();
      await tester.pumpWidget(openSheet(repository));

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Not there'));
      await tester.pump();
      await tester.tap(find.text('Submit report'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Not there'));
      await tester.pump();
      await tester.tap(find.text('Submit report'));
      await tester.pumpAndSettle();

      expect(
        find.text('You already reported this today. Try again tomorrow.'),
        findsOneWidget,
      );
    });

    testWidgets('cancel closes without recording', (tester) async {
      final repository = MockCatalogRepository();
      await tester.pumpWidget(openSheet(repository));

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      final dispute = await repository.latestDispute(
        'ph-alnour',
        'med-panadol-extra',
      );
      expect(dispute!.reason, StockDisputeReason.notThere);
    });
  });

  group('PharmacyDetailsPage', () {
    testWidgets('lists medicines with a report action', (tester) async {
      await tester.pumpWidget(
        wrap(
          const PharmacyDetailsPage(pharmacyId: 'ph-alnour'),
          MockCatalogRepository(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pharmacy details'), findsOneWidget);
      expect(find.text('In stock here'), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'بانادول');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      expect(find.textContaining('Panadol'), findsWidgets);
    });
  });
}
