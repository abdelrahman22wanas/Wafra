import 'package:flutter/material.dart';

import '../../core/config/constants.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/relative_time.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/domain/ranking.dart';
import '../../shared/models/enums.dart';
import '../../shared/models/medicine.dart';
import '../../shared/models/stock_update.dart';
import '../barcode/presentation/barcode_unknown_sheet.dart';

/// Development-only gallery of the design-system widgets.
///
/// Every component is rendered across its states, and the whole page can be
/// previewed in light/dark, LTR/RTL and at 1.0x / 1.5x / 2.0x text scale. The
/// route is registered behind `Env.galleryEnabled` (dev flavor, never release)
/// and is not part of any patient-facing flow.
class UiKitGalleryPage extends StatefulWidget {
  const UiKitGalleryPage({super.key});

  @override
  State<UiKitGalleryPage> createState() => _UiKitGalleryPageState();
}

class _UiKitGalleryPageState extends State<UiKitGalleryPage> {
  final TextEditingController _search = TextEditingController();
  StockStatus? _stock;
  bool _alertFollowing = false;

  bool _dark = false;
  bool _rtl = false;
  double _scale = 1.0;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.galleryTitle)),
      body: Column(
        children: [
          _GalleryControls(
            dark: _dark,
            rtl: _rtl,
            scale: _scale,
            onDark: (v) => setState(() => _dark = v),
            onRtl: (v) => setState(() => _rtl = v),
            onScale: (v) => setState(() => _scale = v),
          ),
          const Divider(height: 1),
          Expanded(
            child: Theme(
              data: _dark
                  ? AppTheme.dark(arabic: _rtl)
                  : AppTheme.light(arabic: _rtl),
              child: Directionality(
                textDirection:
                    _rtl ? TextDirection.rtl : TextDirection.ltr,
                child: MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(_scale),
                  ),
                  child: Material(
                    color: Theme.of(context).colorScheme.surface,
                    child: ListView(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      children: [
                        const SectionHeader(title: 'Stock badges'),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: const [
                            StockStatusBadge(status: StockStatus.inStock),
                            StockStatusBadge(status: StockStatus.low),
                            StockStatusBadge(status: StockStatus.out),
                            StockStatusBadge(
                              status: StockStatus.inStock,
                              unconfirmed: true,
                            ),
                            StockStatusBadge(
                              status: StockStatus.low,
                              needsCheck: true,
                            ),
                            StockStatusBadge(
                              status: StockStatus.inStock,
                              compact: true,
                            ),
                            StockStatusBadge(
                              status: StockStatus.inStock,
                              dotOnly: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        const SectionHeader(title: 'Two-tap toggle'),
                        TwoTapStockToggle(
                          value: _stock,
                          onConfirmed: (status) =>
                              setState(() => _stock = status),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        TwoTapStockToggle(
                          value: _stock,
                          instantConfirm: true,
                          onConfirmed: (status) =>
                              setState(() => _stock = status),
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        const SectionHeader(title: 'Trust & rating'),
                        const Wrap(
                          spacing: AppSpacing.md,
                          runSpacing: AppSpacing.sm,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            TrustBadge(),
                            RatingStars(rating: 4.5, reviewCount: 128),
                            RatingStars(rating: 3),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        const SectionHeader(title: 'Success check'),
                        const Wrap(
                          spacing: AppSpacing.lg,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            SuccessCheck(),
                            SuccessCheck(size: AppSizes.illustrationXl),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        const SectionHeader(title: 'Press feedback'),
                        PressScale(
                          child: FilledButton(
                            onPressed: () {},
                            child: const Text('Press me'),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        const SectionHeader(title: 'Report sheet'),
                        OutlinedButton.icon(
                          onPressed: () => ReportSheet.show(
                            context,
                            medicineId: 'med-gallery',
                            medicineName: 'Panadol Extra',
                            pharmacyId: 'ph-gallery',
                            pharmacyName: 'صيدلية المعرض',
                          ),
                          icon: const Icon(Icons.report_gmailerrorred_rounded),
                          label: Text(l10n.pharmacyReportWrongStock),
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        const SectionHeader(title: 'Search field'),
                        AppSearchField(
                          controller: _search,
                          hintText: l10n.searchHint,
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        const SectionHeader(title: 'Info rows'),
                        const InfoRow(
                          label: 'Active ingredient',
                          value: 'Paracetamol',
                          icon: Icons.science_outlined,
                        ),
                        const InfoRow(
                          label: 'Strength',
                          value: '500 mg',
                          icon: Icons.straighten_rounded,
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        const SectionHeader(title: 'Filter chips'),
                        const FilterChipsRow(
                          children: [
                            AppFilterChip(
                              label: 'In stock',
                              icon: Icons.check_circle_outline_rounded,
                              selected: true,
                            ),
                            AppFilterChip(
                              label: 'Open now',
                              icon: Icons.schedule_rounded,
                            ),
                            AppFilterChip(
                              label: 'Nearest',
                              icon: Icons.near_me_outlined,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        const SectionHeader(title: 'Freshness labels'),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            FreshnessLabel(
                              confirmedAt:
                                  now.subtract(const Duration(minutes: 12)),
                              now: now,
                            ),
                            const SizedBox(width: AppSpacing.xl),
                            FreshnessLabel(
                              confirmedAt:
                                  now.subtract(const Duration(hours: 26)),
                              now: now,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        const SectionHeader(title: 'Alternative card'),
                        AlternativeCard(
                          medicine: const Medicine(
                            id: 'med-demo-alternative',
                            name: 'باراسيتامول 500',
                            activeIngredients: [
                              ActiveIngredient(
                                id: 'ing-demo',
                                name: 'باراسيتامول',
                              ),
                            ],
                            forms: [MedicineForm.tablet],
                            strengths: ['500 mg'],
                            packSize: 20,
                          ),
                          inStockCount: 3,
                          onFind: () {},
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        const SectionHeader(title: 'Result pharmacy card'),
                        SearchPharmacyCard(
                          ranked: _demoRankedPharmacy(now),
                          anchor: kMockCityCenter,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        SearchPharmacyCard(
                          ranked: _demoRankedPharmacy(now),
                          anchor: kMockCityCenter,
                          onReport: () {},
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        const SectionHeader(title: 'Feature 4 · alerts & saved'),
                        Wrap(
                          spacing: AppSpacing.sm,
                          children: [
                            SaveHeartButton(saved: false, onPressed: () {}),
                            SaveHeartButton(saved: true, onPressed: () {}),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AlertBellButton(
                          following: _alertFollowing,
                          onPressed: () =>
                              setState(() => _alertFollowing = !_alertFollowing),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        PermissionExplainer(onAllow: () {}, onNotNow: () {}),
                        const SizedBox(height: AppSpacing.lg),
                        PharmacyCard(
                          pharmacy: _demoRankedPharmacy(now).pharmacy,
                          anchor: kMockCityCenter,
                          saved: true,
                          onToggleSaved: () {},
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        const SectionHeader(title: 'Feature 5 · barcode'),
                        Wrap(
                          spacing: AppSpacing.sm,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            IconButton(
                              tooltip: l10n.searchBarcodeTooltip,
                              onPressed: () {},
                              icon: const Icon(Icons.qr_code_scanner_rounded),
                            ),
                            ActionChip(
                              avatar: const Icon(
                                Icons.qr_code_2_rounded,
                                size: AppSizes.iconMd,
                              ),
                              label: Text(l10n.barcodeLinkedByYou),
                              onPressed: () {},
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        OutlinedButton.icon(
                          onPressed: () => BarcodeUnknownSheet.show(
                            context,
                            barcode: '6291234567890',
                          ),
                          icon: const Icon(Icons.qr_code_scanner_rounded),
                          label: Text(l10n.barcodeUnknownTitle),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        PermissionExplainer(
                          icon: Icons.photo_camera_outlined,
                          title: l10n.barcodePermissionTitle,
                          body: l10n.barcodePermissionBody,
                          allowLabel: l10n.barcodePermissionAllow,
                          onAllow: () {},
                          onNotNow: null,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        PermissionExplainer(
                          icon: Icons.photo_camera_outlined,
                          title: l10n.barcodePermissionTitle,
                          deniedBody: l10n.barcodePermissionDeniedHint,
                          enableLabel: l10n.barcodePermissionEnable,
                          denied: true,
                          onAllow: () {},
                          onNotNow: null,
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        const SectionHeader(title: 'Feature 1 · auth screens'),
                        const _ScreenTile(
                          icon: Icons.waves_rounded,
                          name: 'Splash',
                        ),
                        const _ScreenTile(
                          icon: Icons.touch_app_outlined,
                          name: 'Onboarding',
                        ),
                        const _ScreenTile(
                          icon: Icons.phone_iphone_rounded,
                          name: 'Login',
                        ),
                        const _ScreenTile(
                          icon: Icons.pin_outlined,
                          name: 'OTP',
                        ),
                        const _ScreenTile(
                          icon: Icons.switch_account_outlined,
                          name: 'Role selection',
                        ),
                        const _ScreenTile(
                          icon: Icons.verified_outlined,
                          name: 'Verification pending',
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        const SectionHeader(title: 'Medical notice'),
                        const MedicalNoticeBanner(),
                        const SizedBox(height: AppSpacing.xxl),
                        const SectionHeader(title: 'States'),
                        SizedBox(
                          height: 180,
                          child: EmptyState(
                            icon: Icons.search_off_rounded,
                            title: l10n.searchNoResults,
                            message: l10n.searchNoResultsHint,
                          ),
                        ),
                        SizedBox(
                          height: 180,
                          child: ErrorView(
                            message: l10n.errorNetwork,
                            onRetry: () {},
                            retryLabel: l10n.commonRetry,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        const OfflineBanner(),
                        const SizedBox(height: AppSpacing.xxl),
                        const SectionHeader(title: 'Skeletons'),
                        const SkeletonLoader.line(widthFactor: 0.6),
                        const SizedBox(height: AppSpacing.sm),
                        const SkeletonLoader.line(),
                        const SizedBox(height: AppSpacing.sm),
                        const SkeletonLoader.circle(),
                        const SizedBox(height: AppSpacing.lg),
                        const SkeletonList(lines: 3),
                        const SizedBox(height: AppSpacing.xxl),
                        const SectionHeader(title: 'Language switcher'),
                        const LanguageSwitcher(showLabel: false),
                        const SizedBox(height: AppSpacing.lg),
                        const LanguageSwitcher(showLabel: true),
                        const SizedBox(height: AppSpacing.xxl),
                        const SectionHeader(title: 'Staggered entrance'),
                        ...List.generate(
                          10,
                          (i) => StaggeredEntrance(
                            index: i,
                            child: Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.sm,
                              ),
                              child: Card(
                                child: ListTile(
                                  leading: const Icon(Icons.list_alt_rounded),
                                  title: Text('Item ${i + 1}'),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        const SectionHeader(title: 'Feature 6 · pharmacy tools'),
                        SectionHeader(title: l10n.portalPendingSync),
                        Wrap(
                          spacing: AppSpacing.sm,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: const [
                            SyncPendingBadge(),
                            SyncPendingBadge(compact: true),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        SectionHeader(title: l10n.portalReportsTitle),
                        _GalleryReportRow(now: now),
                        const SizedBox(height: AppSpacing.xxl),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Light/dark, LTR/RTL and text-scale selectors for the gallery preview.
class _GalleryControls extends StatelessWidget {
  const _GalleryControls({
    required this.dark,
    required this.rtl,
    required this.scale,
    required this.onDark,
    required this.onRtl,
    required this.onScale,
  });

  final bool dark;
  final bool rtl;
  final double scale;
  final ValueChanged<bool> onDark;
  final ValueChanged<bool> onRtl;
  final ValueChanged<double> onScale;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(l10n.galleryControlsTheme),
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: false, label: Text(l10n.galleryLight)),
              ButtonSegment(value: true, label: Text(l10n.galleryDark)),
            ],
            selected: {dark},
            onSelectionChanged: (s) => onDark(s.first),
          ),
          Text(l10n.galleryControlsDirection),
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: false, label: Text(l10n.galleryLtr)),
              ButtonSegment(value: true, label: Text(l10n.galleryRtl)),
            ],
            selected: {rtl},
            onSelectionChanged: (s) => onRtl(s.first),
          ),
          Text(l10n.galleryControlsScale),
          SegmentedButton<double>(
            segments: const [
              ButtonSegment(value: 1.0, label: Text('1.0x')),
              ButtonSegment(value: 1.5, label: Text('1.5x')),
              ButtonSegment(value: 2.0, label: Text('2.0x')),
            ],
            selected: {scale},
            onSelectionChanged: (s) => onScale(s.first),
          ),
        ],
      ),
    );
  }
}

/// A single, labelled, non-interactive row describing one auth screen.
class _ScreenTile extends StatelessWidget {
  const _ScreenTile({required this.icon, required this.name});

  final IconData icon;
  final String name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(name),
      subtitle: Text('Feature 1', style: theme.textTheme.labelSmall),
    );
  }
}

/// Demo ranked pharmacy for the gallery card.
RankedPharmacy _demoRankedPharmacy(DateTime now) {
  const pharmacy = Pharmacy(
    id: 'ph-gallery',
    name: 'صيدلية المعرض',
    address: 'شارع العروض، كفر الزيات',
    phone: '+20 100 000 0000',
    geo: GeoPoint(30.8295, 30.8100),
  );
  final update = PharmacyStockUpdate(
    pharmacyId: pharmacy.id,
    medicineId: 'med-gallery',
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

/// Static preview of a "needs check" report row as the pharmacy sees it.
class _GalleryReportRow extends StatelessWidget {
  const _GalleryReportRow({required this.now});

  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Panadol Extra',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const StockStatusBadge(
                  status: StockStatus.inStock,
                  needsCheck: true,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.portalReportReason(l10n.reportReasonNotThere),
              style: theme.textTheme.bodyMedium,
            ),
            Text(
              formatRelativeTime(
                now.subtract(const Duration(hours: 2)),
                l10n,
              ),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                FilledButton.tonal(
                  onPressed: () {},
                  child: Text(l10n.portalConfirmStock),
                ),
                OutlinedButton(
                  onPressed: () {},
                  child: Text(l10n.portalFixStock),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
