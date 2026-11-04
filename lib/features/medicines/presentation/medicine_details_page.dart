import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error_messages.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../../../features/alerts/application/alerts_providers.dart';
import '../../../features/alerts/presentation/follow_sheet.dart';
import '../../../features/saved/application/saved_providers.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/data/catalog_providers.dart';
import '../../../shared/domain/medicine_matching.dart';
import '../../../shared/domain/ranking.dart';
import '../../../shared/models/enums.dart';
import '../../../shared/models/medicine.dart';

/// One medicine: its facts, an in-stock / out-of-stock summary, safe
/// equivalents and the ranked list of pharmacies that carry it.
class MedicineDetailsPage extends ConsumerWidget {
  const MedicineDetailsPage({
    super.key,
    required this.medicineId,
    this.linkedByYou = false,
  });

  final String medicineId;

  /// True when the page was opened from a personal barcode link; shows a small
  /// "Linked by you" chip. Does not change any medicine data.
  final bool linkedByYou;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final medicineAsync = ref.watch(medicineByIdProvider(medicineId));

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.medicineDetailsTitle),
        actions: [
          Consumer(
            builder: (context, ref, _) => SaveHeartButton(
              saved: ref.watch(isMedicineSavedProvider(medicineId)),
              onPressed: () =>
                  ref.read(savedProvider.notifier).toggleMedicine(medicineId),
            ),
          ),
        ],
      ),
      body: medicineAsync.when(
        loading: () => const AppLoader(),
        error: (error, _) => ErrorView(
          message: describeError(error, l10n),
          onRetry: () => ref.invalidate(medicineByIdProvider(medicineId)),
        ),
        data: (medicine) {
          if (medicine == null) {
            return EmptyState(
              icon: Icons.medication_outlined,
              title: l10n.errorNotFound,
            );
          }
          return _MedicineDetails(
            medicine: medicine,
            linkedByYou: linkedByYou,
          );
        },
      ),
    );
  }
}

/// The [MedicineDetailsPage] body once the medicine has loaded.
class _MedicineDetails extends ConsumerStatefulWidget {
  const _MedicineDetails({required this.medicine, this.linkedByYou = false});

  final Medicine medicine;
  final bool linkedByYou;

  @override
  ConsumerState<_MedicineDetails> createState() => _MedicineDetailsState();
}

class _MedicineDetailsState extends ConsumerState<_MedicineDetails> {
  bool _inStockOnly = false;
  bool _openNowOnly = false;
  bool _nearest = true;

  Medicine get medicine => widget.medicine;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ranked = ref.watch(rankedPharmaciesProvider(medicine.id));

    return ListView(
      padding: AppSpacing.page,
      children: [
        _HeaderCard(medicine: medicine, linkedByYou: widget.linkedByYou),
        const SizedBox(height: AppSpacing.lg),
        ...ranked.when(
          loading: () => const [AppLoader()],
          error: (error, _) => [
            ErrorView(
              message: describeError(error, l10n),
              onRetry: () =>
                  ref.invalidate(rankedPharmaciesProvider(medicine.id)),
            ),
          ],
          data: (_) => [
            _StatusCard(medicine: medicine),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
        SectionHeader(title: l10n.sectionNearestWithStock),
        _ViewToggle(),
        const SizedBox(height: AppSpacing.sm),
        FilterChipsRow(
          children: [
            AppFilterChip(
              label: l10n.filterInStock,
              icon: Icons.check_circle_outline_rounded,
              selected: _inStockOnly,
              onSelected: (value) => setState(() => _inStockOnly = value),
            ),
            AppFilterChip(
              label: l10n.filterOpenNow,
              icon: Icons.schedule_rounded,
              selected: _openNowOnly,
              onSelected: (value) => setState(() => _openNowOnly = value),
            ),
            AppFilterChip(
              label: l10n.filterNearest,
              icon: Icons.near_me_outlined,
              selected: _nearest,
              onSelected: (value) => setState(() => _nearest = value),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _AvailabilityList(
          medicine: medicine,
          inStockOnly: _inStockOnly,
          openNowOnly: _openNowOnly,
          nearest: _nearest,
        ),
        const SizedBox(height: AppSpacing.xl),
        SectionHeader(title: l10n.medicineEquivalentsTitle),
        const MedicalNoticeBanner(),
        const SizedBox(height: AppSpacing.md),
        _EquivalentsList(medicine: medicine),
        _RelatedAlternativesList(medicine: medicine),
        const SizedBox(height: AppSpacing.xl),
        _DataAndSourcesTile(onTap: () => context.push('/about')),
        const SizedBox(height: AppSpacing.xl),
        const MedicalNoticeBanner(compact: true),
      ],
    );
  }
}

/// Facts header: name, category / Rx chips and the reference price when known.
class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.medicine, this.linkedByYou = false});

  final Medicine medicine;
  final bool linkedByYou;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    final l10n = AppLocalizations.of(context);

    final chips = <Widget>[
      if (linkedByYou)
        _FactChip(
          icon: Icons.qr_code_2_rounded,
          label: l10n.barcodeLinkedByYou,
        ),
      if (medicine.category != null)
        _FactChip(icon: Icons.category_outlined, label: medicine.category!),
      if (medicine.prescriptionOnly)
        _FactChip(
          icon: Icons.assignment_outlined,
          label: l10n.medicinePrescriptionOnly,
        )
      else if (!medicine.isKnownOtc)
        _FactChip(
          icon: Icons.medical_services_outlined,
          label: l10n.medicineRxUnknown,
        ),
    ];

    return Material(
      color: colors.cardSurface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.lgAll,
        side: BorderSide(color: colors.hairline),
      ),
      child: Padding(
        padding: AppSpacing.card,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DrugName(
              medicine.name,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (chips.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: chips,
              ),
            ],
            if (medicine.referencePriceEgp != null) ...[
              const SizedBox(height: AppSpacing.lg),
              const Divider(height: 1),
              const SizedBox(height: AppSpacing.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.local_offer_outlined,
                    size: 20,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.medicineReferencePrice,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.outline,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'EGP ${medicine.referencePriceEgp!.toStringAsFixed(2)}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          l10n.medicineReferencePriceCaption,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.outline,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Born from the ranked pharmacies: an in-stock pill and the quiet opt-out, or
/// an out-of-stock card with the "ask your pharmacist" chip and a restock
/// alert CTA.
class _StatusCard extends ConsumerWidget {
  const _StatusCard({required this.medicine});

  final Medicine medicine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    final l10n = AppLocalizations.of(context);
    final ranked =
        ref.watch(rankedPharmaciesProvider(medicine.id)).value ?? const [];
    final following = ref.watch(isFollowingAlertProvider(medicine.id));

    void openFollowSheet() => FollowSheet.show(
      context,
      medicineId: medicine.id,
      medicineName: medicine.name,
    );

    final available = ranked
        .where((entry) => entry.hasAvailable && !entry.needsCheck)
        .toList();
    final unconfirmed = ranked
        .where((entry) => entry.unconfirmed && !entry.needsCheck)
        .toList();
    final needsCheck = ranked.where((entry) => entry.needsCheck).length;
    // Pharmacies that have this product in stock. (The local name
    // `equivalentCount` was misleading: these are pharmacies, not
    // equivalents.)
    final availableCount = available.where((e) => !e.unconfirmed).length;
    // In-stock equivalents, taken from the same provider and the same rule as
    // the Equivalents section below — a product with an unparsed strength or
    // form has none.
    final equivalentCount =
        (ref.watch(equivalentOptionsProvider(medicine.id)).value ?? const [])
            .where((result) => result.availableCount > 0)
            .length;

    if (availableCount > 0) {
      return Row(
        children: [
          const StockStatusBadge(status: StockStatus.inStock),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              needsCheck > 0
                  ? l10n.medicineInStockAtPharmaciesNeedsCheck(
                      availableCount,
                      needsCheck,
                    )
                  : l10n.medicineInStockAtPharmacies(availableCount),
              style: theme.textTheme.titleMedium,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          AlertBellButton(following: following, onPressed: openFollowSheet),
        ],
      );
    }

    return Container(
      padding: AppSpacing.card,
      decoration: BoxDecoration(
        color: colors.statusOutBg,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.statusOut.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.cancel_rounded, color: colors.statusOut),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  l10n.statusOutOfStock,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: colors.statusOutText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            medicineNotAvailableSummary(
              l10n,
              equivalentCount,
              unconfirmed.length,
            ),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.statusOutText,
            ),
          ),
          if (!medicine.isKnownOtc) ...[
            const SizedBox(height: AppSpacing.md),
            _FactChip(
              icon: Icons.medical_services_outlined,
              label: l10n.medicineRxUnknown,
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            child: AlertBellButton(
              following: following,
              filled: true,
              onPressed: openFollowSheet,
            ),
          ),
        ],
      ),
    );
  }
}

String medicineNotAvailableSummary(
  AppLocalizations l10n,
  int equivalentCount,
  int unconfirmedCount,
) {
  if (equivalentCount == 0) {
    if (unconfirmedCount == 0) {
      return l10n.medicineNotAvailableNearby;
    }
    return '${l10n.medicineNotAvailableNearby} '
        '${l10n.sectionUnconfirmedHint}';
  }
  return '${l10n.medicineNotAvailableNearby} '
      '${l10n.medicineOutSummaryInStock(equivalentCount)}';
}

/// "List" / "Map" view switch. The interactive map opens in Google Maps, so the
/// Map option stays disabled with an inline note.
class _ViewToggle extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            ChoiceChip(
              label: Text(l10n.searchViewList),
              selected: true,
              onSelected: (_) {},
            ),
            const SizedBox(width: AppSpacing.sm),
            ChoiceChip(
              label: Text(l10n.searchViewMap),
              selected: false,
              onSelected: null,
              avatar: const Icon(Icons.map_outlined, size: 18),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.searchViewMapNote,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.outline,
          ),
        ),
      ],
    );
  }
}

/// Ranked pharmacies for the medicine: available entries first (optionally
/// filtered and sorted by distance), quieter Unconfirmed reports below.
class _AvailabilityList extends ConsumerWidget {
  const _AvailabilityList({
    required this.medicine,
    required this.inStockOnly,
    required this.openNowOnly,
    required this.nearest,
  });

  final Medicine medicine;
  final bool inStockOnly;
  final bool openNowOnly;
  final bool nearest;

  String get medicineId => medicine.id;

  Future<void> _report(
    BuildContext context,
    WidgetRef ref,
    RankedPharmacy entry,
  ) async {
    await ReportSheet.show(
      context,
      medicineId: medicine.id,
      medicineName: medicine.name,
      pharmacyId: entry.pharmacy.id,
      pharmacyName: entry.pharmacy.name,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final anchor = ref.watch(userLocationProvider);
    final ranked = ref.watch(rankedPharmaciesProvider(medicineId));

    return ranked.when(
      loading: () => const AppLoader(),
      error: (error, _) => ErrorView(
        message: describeError(error, l10n),
        onRetry: () => ref.invalidate(rankedPharmaciesProvider(medicineId)),
      ),
      data: (entries) {
        final now = DateTime.now();

        var available = entries
            .where(
              (entry) =>
                  entry.hasAvailable &&
                  !entry.unconfirmed &&
                  !entry.needsCheck &&
                  (!inStockOnly ||
                      entry.update!.status == StockStatus.inStock) &&
                  (!openNowOnly || entry.pharmacy.isOpenAt(now)),
            )
            .toList();

        if (nearest) {
          available = [...available]
            ..sort(
              (a, b) => a.pharmacy
                  .kmFrom(anchor)
                  .compareTo(b.pharmacy.kmFrom(anchor)),
            );
        }

        final needsCheck = _inFilterMode
            ? const <RankedPharmacy>[]
            : entries.where((entry) => entry.needsCheck).toList();

        final unconfirmed = _inFilterMode
            ? const <RankedPharmacy>[]
            : entries
                  .where(
                    (entry) =>
                        entry.unconfirmed &&
                        entry.hasAvailable &&
                        !entry.needsCheck,
                  )
                  .toList();

        if (available.isEmpty && unconfirmed.isEmpty && needsCheck.isEmpty) {
          return EmptyState(
            icon: Icons.local_pharmacy_outlined,
            title: l10n.medicineNoPharmacies,
          );
        }

        final widgets = <Widget>[];
        for (final entry in available) {
          widgets.add(
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: SearchPharmacyCard(
                ranked: entry,
                anchor: anchor,
                onReport: () => _report(context, ref, entry),
              ),
            ),
          );
        }

        if (needsCheck.isNotEmpty) {
          widgets.add(
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(title: l10n.sectionNeedsCheckReports),
                  Text(
                    l10n.sectionNeedsCheckHint,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ),
            ),
          );
          for (final entry in needsCheck) {
            widgets.add(
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: SearchPharmacyCard(
                  ranked: entry,
                  anchor: anchor,
                  muted: true,
                  onReport: () => _report(context, ref, entry),
                ),
              ),
            );
          }
        }

        if (unconfirmed.isNotEmpty) {
          widgets.add(
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(title: l10n.sectionUnconfirmedReports),
                  Text(
                    l10n.sectionUnconfirmedHint,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ),
            ),
          );
          for (final entry in unconfirmed) {
            widgets.add(
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: SearchPharmacyCard(
                  ranked: entry,
                  anchor: anchor,
                  muted: true,
                  onReport: () => _report(context, ref, entry),
                ),
              ),
            );
          }
        }

        return Column(children: widgets);
      },
    );
  }

  bool get _inFilterMode => inStockOnly || openNowOnly;
}

/// Equivalents that currently have stock, shown together with the exact rule
/// that produced them, so this page and `equivalentOptionsProvider` can never
/// disagree about how equivalents are made.
class _EquivalentsList extends ConsumerWidget {
  const _EquivalentsList({required this.medicine});

  final Medicine medicine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final outline = theme.colorScheme.outline;
    final equivalents = ref.watch(equivalentOptionsProvider(medicine.id));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.medicineAlternativesHint,
          style: theme.textTheme.bodySmall?.copyWith(color: outline),
        ),
        const SizedBox(height: AppSpacing.md),
        if (!MedicineMatching.isComparable(medicine))
          // No strength or form was parsed for this product, so nothing can be
          // compared against it and no equivalent is ever offered for it.
          Text(
            l10n.medicineEquivalentsUnparsed,
            style: theme.textTheme.bodyMedium?.copyWith(color: outline),
          )
        else
          equivalents.when(
            loading: () => const AppLoader(),
            error: (error, _) => ErrorView(
              message: describeError(error, l10n),
              onRetry: () =>
                  ref.invalidate(equivalentOptionsProvider(medicine.id)),
            ),
            data: (list) {
              final inStock = list
                  .where((result) => result.availableCount > 0)
                  .take(4)
                  .toList();
              if (inStock.isEmpty) {
                return Text(
                  l10n.medicineAlternativesNone,
                  style: theme.textTheme.bodyMedium?.copyWith(color: outline),
                );
              }
              return Column(
                children: [
                  for (final result in inStock)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: AlternativeCard(
                        medicine: result.medicine,
                        inStockCount: result.availableCount,
                        onFind: () =>
                            context.push('/medicine/${result.medicine.id}'),
                      ),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}

/// "Same ingredient, different strength or form" — a separate, clearly labelled
/// list that is never counted as an equivalent and always points the patient to
/// their pharmacist.
class _RelatedAlternativesList extends ConsumerWidget {
  const _RelatedAlternativesList({required this.medicine});

  final Medicine medicine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!MedicineMatching.isComparable(medicine)) {
      return const SizedBox.shrink();
    }
    final related = ref.watch(relatedOptionsProvider(medicine.id));
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return related.maybeWhen(
      data: (list) {
        if (list.isEmpty) {
          return const SizedBox.shrink();
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: AppSpacing.lg),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: AppSizes.iconSm,
                  color: theme.colorScheme.outline,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.medicineRelatedAlternativesTitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final candidate in list)
                  ActionChip(
                    avatar: const Icon(Icons.medication_outlined, size: 18),
                    label: DrugName(candidate.name),
                    onPressed: () =>
                        context.push('/medicine/${candidate.id}'),
                  ),
              ],
            ),
          ],
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class _DataAndSourcesTile extends StatelessWidget {
  const _DataAndSourcesTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.semanticColors;

    return Material(
      color: colors.cardSurface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.lgAll,
        side: BorderSide(color: colors.hairline),
      ),
      child: ListTile(
        onTap: onTap,
        leading: const Icon(Icons.storage_outlined),
        title: Text(
          AppLocalizations.of(context).medicineDataAndSources,
          style: theme.textTheme.titleSmall,
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}

/// A small pill chip for medicine facts (category, prescription-only flag).
class _FactChip extends StatelessWidget {
  const _FactChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
