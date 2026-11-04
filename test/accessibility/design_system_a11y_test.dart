import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafra/core/config/constants.dart';
import 'package:wafra/core/theme/app_theme.dart';
import 'package:wafra/core/widgets/widgets.dart';
import 'package:wafra/l10n/generated/app_localizations.dart';
import 'package:wafra/shared/domain/ranking.dart';
import 'package:wafra/shared/models/enums.dart';
import 'package:wafra/shared/models/medicine.dart';
import 'package:wafra/shared/models/stock_update.dart';

/// Automated accessibility checks for the design-system components:
///  * tap targets are at least 44 x 44 (iOS guideline, matching the app rule);
///  * every tappable node has a label;
///  * text meets the 4.5:1 contrast guideline;
///  * the layout survives a 2.0x text scale without overflowing.
///
/// Screenshots/goldens live under `test/golden`.
void main() {
  final now = DateTime(2026, 1, 1, 12);

  Widget wrap(
    Widget child, {
    double textScale = 1.0,
    Brightness brightness = Brightness.light,
  }) {
    return ProviderScope(
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: brightness == Brightness.dark
            ? AppTheme.dark()
            : AppTheme.light(),
        builder: (context, appChild) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
          ),
          child: appChild!,
        ),
        home: Material(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: child,
            ),
          ),
        ),
      ),
    );
  }

  group('tap targets (44 x 44)', () {
    final cases = <String, Widget>{
      'SaveHeartButton': SaveHeartButton(saved: false, onPressed: () {}),
      'AlertBellButton': AlertBellButton(
        following: false,
        onPressed: () {},
      ),
      'AppFilterChip': const AppFilterChip(label: 'In stock', selected: true),
      'search clear': AppSearchField(
        controller: TextEditingController(text: 'x'),
        hintText: 'Search',
      ),
      'SearchPharmacyCard actions': SizedBox(
        width: 340,
        child: SearchPharmacyCard(
          ranked: _ranked(now),
          anchor: kMockCityCenter,
          onReport: () {},
        ),
      ),
      'PharmacyCard actions': SizedBox(
        width: 340,
        child: PharmacyCard(
          pharmacy: _ranked(now).pharmacy,
          anchor: kMockCityCenter,
          onToggleSaved: () {},
        ),
      ),
      'LanguageSwitcher': const LanguageSwitcher(),
    };

    cases.forEach((name, child) {
      testWidgets('$name meets the 44dp target guideline', (tester) async {
        await tester.pumpWidget(wrap(child));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      });
    });
  });

  group('labels', () {
    testWidgets('icon-only actions are labelled', (tester) async {
      await tester.pumpWidget(
        wrap(
          SizedBox(
            width: 340,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SaveHeartButton(saved: false, onPressed: () {}),
                AlertBellButton(following: false, onPressed: () {}),
                AppSearchField(
                  controller: TextEditingController(text: 'x'),
                  hintText: 'Search',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    });

    testWidgets('stock status is not conveyed by colour alone', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        wrap(
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              StockStatusBadge(status: StockStatus.inStock),
              StockStatusBadge(status: StockStatus.out),
              StockStatusBadge(status: StockStatus.low),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      // Each badge exposes a readable label.
      expect(find.bySemanticsLabel('In stock'), findsOneWidget);
      expect(find.bySemanticsLabel('Out of stock'), findsOneWidget);
      expect(find.bySemanticsLabel('Low stock'), findsOneWidget);
      semantics.dispose();
    });
  });

  group('text contrast', () {
    testWidgets('status badges meet contrast', (tester) async {
      await tester.pumpWidget(
        wrap(
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              StockStatusBadge(status: StockStatus.inStock),
              StockStatusBadge(status: StockStatus.low),
              StockStatusBadge(status: StockStatus.out),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });

    testWidgets('trust + rating meet contrast', (tester) async {
      await tester.pumpWidget(
        wrap(
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TrustBadge(),
              RatingStars(rating: 4.5, reviewCount: 128),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  });

  group('2.0x text scale', () {
    final cases = <String, Widget>{
      'InfoRow': const SizedBox(
        width: 340,
        child: InfoRow(
          label: 'Active ingredient',
          value: 'Paracetamol',
          icon: Icons.science_outlined,
        ),
      ),
      'StockStatusBadge': const StockStatusBadge(status: StockStatus.inStock),
      'FreshnessLabel': FreshnessLabel(
        confirmedAt: now.subtract(const Duration(minutes: 5)),
        now: now,
      ),
      'TrustBadge': const TrustBadge(),
      'rating': const RatingStars(rating: 4.5, reviewCount: 128),
    };

    cases.forEach((name, child) {
      testWidgets('$name renders without overflow at 2.0x', (tester) async {
        await tester.pumpWidget(
          wrap(SizedBox(width: 360, child: child), textScale: 2.0),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    });
  });
}

RankedPharmacy _ranked(DateTime now) {
  const pharmacy = Pharmacy(
    id: 'ph-a11y',
    name: 'Sample Pharmacy',
    address: 'Sample street, Kafr El Zayat',
    phone: '+20 100 000 0000',
    geo: GeoPoint(30.8295, 30.8100),
  );
  final update = PharmacyStockUpdate(
    pharmacyId: pharmacy.id,
    medicineId: 'med-a11y',
    status: StockStatus.inStock,
    reportedAt: now.subtract(const Duration(minutes: 12)),
    confirmedByPharmacist: true,
  );
  return RankedPharmacy(
    pharmacy: pharmacy,
    update: update,
    score: 1,
    tier: StockTier.availableFresh,
    unconfirmed: false,
    needsCheck: false,
  );
}
