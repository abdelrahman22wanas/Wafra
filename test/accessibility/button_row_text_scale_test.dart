import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafra/core/config/constants.dart';
import 'package:wafra/core/theme/app_theme.dart';
import 'package:wafra/core/widgets/widgets.dart';
import 'package:wafra/features/alerts/application/alerts_providers.dart';
import 'package:wafra/features/alerts/domain/restock_alert.dart';
import 'package:wafra/features/alerts/presentation/follow_sheet.dart';
import 'package:wafra/features/pharmacy_portal/application/portal_providers.dart';
import 'package:wafra/features/pharmacy_portal/presentation/pharmacy_reports_page.dart';
import 'package:wafra/l10n/generated/app_localizations.dart';
import 'package:wafra/shared/models/enums.dart';
import 'package:wafra/shared/models/medicine.dart';
import 'package:wafra/shared/models/stock_dispute.dart';

import '../golden/golden_fonts.dart';

/// The two-button action rows (PermissionExplainer, FollowSheet, the pharmacy
/// reports card) must not overflow at 2.0x text scale, in both Arabic (RTL) and
/// English (LTR). They use a `Wrap` so the buttons stack when they do not fit.
void main() {
  String? fontFamily;
  setUpAll(() async {
    fontFamily = await loadGoldenFont();
  });

  Widget app(Widget child, {required bool arabic}) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: Locale(arabic ? 'ar' : 'en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.light(arabic: arabic, fontFamily: fontFamily),
      builder: (context, appChild) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(2)),
        child: appChild!,
      ),
      home: Scaffold(body: child),
    );
  }

  Future<void> pump(WidgetTester tester, Widget widget) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(widget);
    await tester.pumpAndSettle();
  }

  for (final arabic in [false, true]) {
    final label = arabic ? 'Arabic (RTL)' : 'English (LTR)';

    testWidgets('PermissionExplainer button row fits at 2.0x — $label', (
      tester,
    ) async {
      await pump(
        tester,
        ProviderScope(
          child: app(
            const Center(
              child: PermissionExplainer(onAllow: _noop, onNotNow: _noop),
            ),
            arabic: arabic,
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('FollowSheet button row fits at 2.0x — $label', (tester) async {
      const id = 'med-text-scale';
      await pump(
        tester,
        ProviderScope(
          overrides: [
            isFollowingAlertProvider.overrideWith((ref, _) => true),
            alertSubscriptionForProvider.overrideWith(
              (ref, _) => RestockAlertSubscription(
                medicineId: id,
                medicineName: 'Panadol',
                radiusKm: 3,
                createdAt: DateTime(2026, 1, 1),
              ),
            ),
          ],
          child: app(
            const Center(
              child: FollowSheet(medicineId: id, medicineName: 'Panadol'),
            ),
            arabic: arabic,
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('pharmacy reports card button row fits at 2.0x — $label', (
      tester,
    ) async {
      await pump(
        tester,
        ProviderScope(
          overrides: [
            myPharmacyProvider.overrideWith((ref) async => _pharmacy),
            pharmacyReportsProvider(_pharmacy.id)
                .overrideWith((ref) async => [_report]),
          ],
          child: app(const PharmacyReportsPage(), arabic: arabic),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  }
}

void _noop() {}

const _pharmacy = Pharmacy(
  id: 'ph-text-scale',
  name: 'Sample Pharmacy',
  address: 'Sample street, Kafr El Zayat',
  phone: '+20 100 000 0000',
  geo: GeoPoint(30.8295, 30.8100),
);

final _report = (
  dispute: PharmacyDispute(
    pharmacyId: _pharmacy.id,
    medicineId: 'med-text-scale',
    reason: StockDisputeReason.notThere,
    reportedAt: DateTime(2026, 1, 1, 10),
    reporterId: 'install-1',
    note: 'It was not on the shelf.',
  ),
  medicine: const Medicine(
    id: 'med-text-scale',
    name: 'Panadol Extra',
    activeIngredients: [
      ActiveIngredient(id: 'ing-text-scale', name: 'Paracetamol'),
    ],
    forms: [MedicineForm.tablet],
    strengths: ['500 mg'],
    packSize: 20,
  ),
);
