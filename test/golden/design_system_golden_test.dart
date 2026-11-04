import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafra/core/config/constants.dart';
import 'package:wafra/core/theme/app_spacing.dart';
import 'package:wafra/core/widgets/widgets.dart';
import 'package:wafra/l10n/generated/app_localizations.dart';
import 'package:wafra/shared/domain/ranking.dart';
import 'package:wafra/shared/models/enums.dart';
import 'package:wafra/shared/models/medicine.dart';
import 'package:wafra/shared/models/stock_update.dart';

import 'golden_fonts.dart';
import 'golden_harness.dart';

/// Golden coverage for every design-system component, across the
/// {light, dark} x {LTR, RTL} matrix.
///
/// Regenerate with `flutter test --update-goldens test/golden`. Goldens depend
/// on the rendering platform and the loaded font, so regenerate on the target
/// platform (see `golden_fonts.dart`).
void main() {
  setUpAll(() async {
    GoldenHarness.fontFamily = await loadGoldenFont();
  });

  final now = DateTime(2026, 1, 1, 12);

  final cases = <_Case>[
    _Case(
      'stock_badges',
      const Size(400, 240),
      (l10n) => Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: const [
          StockStatusBadge(status: StockStatus.inStock),
          StockStatusBadge(status: StockStatus.low),
          StockStatusBadge(status: StockStatus.out),
          StockStatusBadge(status: StockStatus.inStock, unconfirmed: true),
          StockStatusBadge(status: StockStatus.low, needsCheck: true),
          StockStatusBadge(status: StockStatus.inStock, compact: true),
          StockStatusBadge(status: StockStatus.inStock, dotOnly: true),
        ],
      ),
    ),
    _Case(
      'trust_rating',
      const Size(400, 170),
      (l10n) => Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.md,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: const [
          TrustBadge(),
          TrustBadge(compact: true),
          RatingStars(rating: 4.5, reviewCount: 128),
          RatingStars(rating: 3),
        ],
      ),
    ),
    _Case(
      'filter_chips',
      const Size(400, 90),
      (l10n) => const FilterChipsRow(
        children: [
          AppFilterChip(
            label: 'In stock',
            icon: Icons.check_circle_outline_rounded,
            selected: true,
          ),
          AppFilterChip(label: 'Open now', icon: Icons.schedule_rounded),
          AppFilterChip(label: 'Nearest', icon: Icons.near_me_outlined),
        ],
      ),
    ),
    _Case(
      'info_rows',
      const Size(400, 150),
      (l10n) => const SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InfoRow(
              label: 'Active ingredient',
              value: 'Paracetamol',
              icon: Icons.science_outlined,
            ),
            InfoRow(
              label: 'Strength',
              value: '500 mg',
              icon: Icons.straighten_rounded,
            ),
          ],
        ),
      ),
    ),
    _Case(
      'states',
      const Size(400, 520),
      (l10n) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 220,
            width: 340,
            child: EmptyState(
              icon: Icons.search_off_rounded,
              title: l10n.searchNoResults,
              message: l10n.searchNoResultsHint,
            ),
          ),
          SizedBox(
            height: 220,
            width: 340,
            child: ErrorView(
              message: l10n.errorNetwork,
              onRetry: () {},
              retryLabel: l10n.commonRetry,
            ),
          ),
        ],
      ),
    ),
    _Case(
      'offline_banner',
      const Size(400, 120),
      (l10n) => SizedBox(
        width: 340,
        child: OfflineBanner(onRetry: () {}),
      ),
    ),
    _Case(
      'skeletons',
      const Size(400, 200),
      (l10n) => const SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonLoader.line(widthFactor: 0.6),
            SizedBox(height: AppSpacing.sm),
            SkeletonLoader.line(),
            SizedBox(height: AppSpacing.md),
            SkeletonList(lines: 3),
          ],
        ),
      ),
    ),
    _Case(
      'success_check',
      const Size(400, 140),
      (l10n) => const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SuccessCheck(),
          SizedBox(width: AppSpacing.lg),
          SuccessCheck(size: AppSizes.illustrationMd),
        ],
      ),
    ),
    _Case(
      'medical_notice',
      const Size(400, 160),
      (l10n) => const SizedBox(width: 340, child: MedicalNoticeBanner()),
    ),
    _Case(
      'two_tap_toggle',
      const Size(400, 240),
      (l10n) => SizedBox(
        width: 340,
        child: TwoTapStockToggle(value: null, onConfirmed: (_) {}),
      ),
    ),
    _Case(
      'freshness',
      const Size(400, 90),
      (l10n) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FreshnessLabel(
            confirmedAt: now.subtract(const Duration(minutes: 12)),
            now: now,
          ),
          const SizedBox(width: AppSpacing.xl),
          FreshnessLabel(
            confirmedAt: now.subtract(const Duration(hours: 26)),
            now: now,
          ),
        ],
      ),
    ),
    _Case(
      'sync_pending',
      const Size(400, 90),
      (l10n) => const Wrap(
        spacing: AppSpacing.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [SyncPendingBadge(), SyncPendingBadge(compact: true)],
      ),
    ),
    _Case(
      'search_field',
      const Size(400, 100),
      (l10n) => SizedBox(
        width: 340,
        child: AppSearchField(
          controller: TextEditingController(text: 'panadol'),
          hintText: l10n.searchHint,
        ),
      ),
    ),
    _Case(
      'pharmacy_card',
      const Size(400, 300),
      (l10n) => SizedBox(
        width: 340,
        child: PharmacyCard(
          pharmacy: _demoRanked(now).pharmacy,
          anchor: kMockCityCenter,
          saved: true,
          onToggleSaved: () {},
        ),
      ),
    ),
    _Case(
      'search_pharmacy_card',
      const Size(400, 380),
      (l10n) => SizedBox(
        width: 340,
        child: SearchPharmacyCard(
          ranked: _demoRanked(now),
          anchor: kMockCityCenter,
          onReport: () {},
        ),
      ),
    ),
    _Case(
      'medicine_tile',
      const Size(400, 160),
      (l10n) => SizedBox(
        width: 340,
        child: MedicineTile(
          medicine: _demoMedicine(),
          inStockCount: 3,
        ),
      ),
    ),
    _Case(
      'alternative_card',
      const Size(400, 220),
      (l10n) => SizedBox(
        width: 340,
        child: AlternativeCard(
          medicine: _demoMedicine(),
          inStockCount: 3,
          onFind: () {},
        ),
      ),
    ),
    _Case(
      'language_switcher',
      const Size(400, 240),
      (l10n) => const Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LanguageSwitcher(showLabel: false),
          SizedBox(height: AppSpacing.xxl),
          LanguageSwitcher(showLabel: true),
        ],
      ),
    ),
    _Case(
      'permission_explainer',
      const Size(400, 460),
      (l10n) => SizedBox(
        width: 340,
        child: PermissionExplainer(onAllow: () {}, onNotNow: () {}),
      ),
    ),
  ];

  for (final brightness in Brightness.values) {
    for (final arabic in [false, true]) {
      final themeName = brightness == Brightness.dark ? 'dark' : 'light';
      final dirName = arabic ? 'rtl' : 'ltr';
      for (final c in cases) {
        testWidgets(
          '${c.name} ($themeName, $dirName)',
          (tester) async {
            await GoldenHarness.pump(
              tester,
              Builder(
                builder: (context) =>
                    c.build(AppLocalizations.of(context)),
              ),
              size: c.size,
              brightness: brightness,
              arabic: arabic,
            );
            await GoldenHarness.check(
              tester,
              '${c.name}_${themeName}_$dirName',
            );
          },
        );
      }
    }
  }
}

class _Case {
  const _Case(this.name, this.size, this.build);

  final String name;
  final Size size;
  final Widget Function(AppLocalizations l10n) build;
}

Medicine _demoMedicine() => const Medicine(
      id: 'med-golden',
      name: 'Panadol Extra',
      activeIngredients: [
        ActiveIngredient(id: 'ing-golden', name: 'Paracetamol'),
      ],
      forms: [MedicineForm.tablet],
      strengths: ['500 mg'],
      packSize: 20,
    );

RankedPharmacy _demoRanked(DateTime now) {
  const pharmacy = Pharmacy(
    id: 'ph-golden',
    name: 'صيدلية النموذج',
    address: 'شارع التحرير، كفر الزيات',
    phone: '+20 100 000 0000',
    geo: GeoPoint(30.8295, 30.8100),
  );
  final update = PharmacyStockUpdate(
    pharmacyId: pharmacy.id,
    medicineId: 'med-golden',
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
