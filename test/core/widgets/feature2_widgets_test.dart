import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafra/core/theme/app_colors.dart';
import 'package:wafra/core/widgets/freshness_label.dart';
import 'package:wafra/core/widgets/alternative_card.dart';
import 'package:wafra/core/widgets/search_pharmacy_card.dart';
import 'package:wafra/core/config/constants.dart';
import 'package:wafra/l10n/generated/app_localizations.dart';
import 'package:wafra/shared/domain/ranking.dart';
import 'package:wafra/shared/models/enums.dart';
import 'package:wafra/shared/models/medicine.dart';
import 'package:wafra/shared/models/stock_update.dart';

void main() {
  Widget wrap(Widget child) {
    return MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: ThemeData(
        useMaterial3: true,
        extensions: const [AppSemanticColors.light],
      ),
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('FreshnessLabel', () {
    testWidgets('fresh report shows "Confirmed …"', (tester) async {
      final now = DateTime(2026, 10, 11, 12);
      await tester.pumpWidget(
        wrap(
          FreshnessLabel(
            confirmedAt: now.subtract(const Duration(minutes: 12)),
            now: now,
          ),
        ),
      );
      expect(find.text('Confirmed 12 min ago'), findsOneWidget);
      expect(find.text('Unconfirmed'), findsNothing);
    });

    testWidgets('report older than 24h shows "Unconfirmed"', (tester) async {
      final now = DateTime(2026, 10, 11, 12);
      await tester.pumpWidget(
        wrap(
          FreshnessLabel(
            confirmedAt: now.subtract(const Duration(hours: 26)),
            now: now,
          ),
        ),
      );
      expect(find.text('Unconfirmed'), findsOneWidget);
    });
  });

  group('AlternativeCard', () {
    testWidgets('shows name, same-ingredient summary and stock pill',
        (tester) async {
      await tester.pumpWidget(
        wrap(
          AlternativeCard(
            medicine: const Medicine(
              id: 'med-test',
              name: 'Test Med',
              activeIngredients: [
                ActiveIngredient(id: 'ing-test', name: 'Test Ingredient'),
              ],
              forms: [MedicineForm.tablet],
              strengths: ['500 mg'],
              packSize: 20,
            ),
            inStockCount: 3,
          ),
        ),
      );

      expect(find.text('Test Med'), findsOneWidget);
      expect(find.textContaining('Same ingredient'), findsOneWidget);
      expect(find.textContaining('500 mg'), findsOneWidget);
      expect(find.text('In stock at 3 pharmacies'), findsOneWidget);
      expect(find.text('Find'), findsOneWidget);
    });
  });

  group('SearchPharmacyCard', () {
    testWidgets('shows distance, hours, badge and call/directions actions',
        (tester) async {
      final now = DateTime(2026, 10, 11, 12);
      const pharmacy = Pharmacy(
        id: 'ph-test',
        name: 'Test Pharmacy',
        address: 'Test St',
        phone: '+20 100 123 4567',
        geo: GeoPoint(30.83, 30.81),
      );
      final update = PharmacyStockUpdate(
        pharmacyId: pharmacy.id,
        medicineId: 'med-test',
        status: StockStatus.inStock,
        reportedAt: now.subtract(const Duration(minutes: 5)),
        confirmedByPharmacist: true,
      );
      final ranked = RankedPharmacy(
        pharmacy: pharmacy,
        update: update,
        score: 1,
        tier: StockTier.availableFresh,
        unconfirmed: false,
      );

      await tester.pumpWidget(
        wrap(
          SearchPharmacyCard(ranked: ranked, anchor: kMockCityCenter),
        ),
      );

      expect(find.text('Test Pharmacy'), findsOneWidget);
      expect(find.text('In stock'), findsOneWidget);
      expect(find.text('Call'), findsOneWidget);
      expect(find.text('Directions'), findsOneWidget);
      expect(find.textContaining('km'), findsOneWidget);
    });
  });
}