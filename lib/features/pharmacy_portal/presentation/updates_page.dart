import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/motion.dart';
import '../../../core/utils/relative_time.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/data/catalog_providers.dart';
import '../../../shared/models/enums.dart';
import '../../../shared/models/enums_l10n.dart';
import '../../../shared/models/medicine.dart';
import '../../../shared/models/stock_update.dart';
import '../application/pharmacy_tools.dart';
import '../application/portal_providers.dart';

/// Stock tab for a verified pharmacy: keep the pharmacy's own stock fresh with
/// one fast tap, confirm older reports, and work the offline queue.
class UpdatesPage extends ConsumerWidget {
  const UpdatesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final online = ref.watch(connectivityProvider);
    final pending = ref.watch(pendingUpdatesProvider).value ?? const [];

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navUpdates),
        actions: [
          Badge(
            isLabelVisible: pending.isNotEmpty,
            label: Text('${pending.length}'),
            child: IconButton(
              tooltip: l10n.portalOpenReports,
              onPressed: () => context.push('/pharmacy/reports'),
              icon: const Icon(Icons.flag_outlined),
            ),
          ),
          IconButton(
            tooltip: l10n.portalOpenHours,
            onPressed: () => context.push('/pharmacy/hours'),
            icon: const Icon(Icons.schedule_outlined),
          ),
          IconButton(
            tooltip: l10n.portalSimulateOffline,
            onPressed: () => _toggleOnline(context, ref, !online),
            icon: Icon(
              online ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
            ),
          ),
        ],
      ),
      body: const _StockTab(),
    );
  }

  Future<void> _toggleOnline(
    BuildContext context,
    WidgetRef ref,
    bool value,
  ) async {
    ref.read(connectivityProvider.notifier).setOnline(value);
    if (!value) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final result = await ref.read(pharmacyToolsProvider).syncPending();
    ref.read(stockVersionProvider.notifier).bump();
    await ref.read(pendingUpdatesProvider.notifier).refresh();
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            result.dropped > 0 ? l10n.portalOlderDropped : l10n.portalSynced,
          ),
        ),
      );
  }
}

class _StockTab extends ConsumerStatefulWidget {
  const _StockTab();

  @override
  ConsumerState<_StockTab> createState() => _StockTabState();
}

class _StockTabState extends ConsumerState<_StockTab>
    with SingleTickerProviderStateMixin {
  final TextEditingController _search = TextEditingController();
  Timer? _debounce;
  String _query = '';
  Medicine? _selected;
  bool _busy = false;
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: AppMotion.base,
  );

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _shake.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) {
        return;
      }
      setState(() => _query = value);
    });
  }

  void _select(Medicine medicine) {
    setState(() => _selected = medicine);
    ref.read(recentPortalItemsProvider.notifier).add(medicine.id);
    ref.read(stockVersionProvider.notifier).bump();
  }

  Future<void> _submit(StockStatus status) async {
    final pharmacyId = ref.read(myPharmacyIdProvider);
    final medicine = _selected;
    if (pharmacyId == null || medicine == null || _busy) {
      return;
    }
    setState(() => _busy = true);
    final result = await ref.read(pharmacyToolsProvider).submitStatus(
          pharmacyId: pharmacyId,
          medicineId: medicine.id,
          status: status,
        );
    ref.read(stockVersionProvider.notifier).bump();
    await ref.read(pendingUpdatesProvider.notifier).refresh();
    if (!mounted) {
      return;
    }
    setState(() => _busy = false);
    final l10n = AppLocalizations.of(context);
    switch (result.outcome) {
      case SubmitOutcome.applied:
      case SubmitOutcome.queued:
        _showUndo(l10n, status, result.previous);
      case SubmitOutcome.noChange:
        _snack(l10n.portalSameStatus);
      case SubmitOutcome.failed:
        if (!AppMotion.reduceMotion(context)) {
          _shake.forward(from: 0);
        }
        _snack(l10n.portalUpdateFailed);
    }
  }

  Future<void> _confirmStillCorrect() async {
    final pharmacyId = ref.read(myPharmacyIdProvider);
    final medicine = _selected;
    if (pharmacyId == null || medicine == null || _busy) {
      return;
    }
    setState(() => _busy = true);
    await ref.read(pharmacyToolsProvider).confirmStillCorrect(
          pharmacyId: pharmacyId,
          medicineId: medicine.id,
        );
    ref.read(stockVersionProvider.notifier).bump();
    await ref.read(pendingUpdatesProvider.notifier).refresh();
    if (!mounted) {
      return;
    }
    setState(() => _busy = false);
    _snack(AppLocalizations.of(context).portalConfirmedStill);
  }

  void _showUndo(
    AppLocalizations l10n,
    StockStatus status,
    PharmacyStockUpdate? previous,
  ) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.portalUpdatedTo(status.label(l10n))),
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: l10n.commonUndo,
            onPressed: () async {
              await ref.read(pharmacyToolsProvider).undo(previous);
              ref.read(stockVersionProvider.notifier).bump();
              await ref.read(pendingUpdatesProvider.notifier).refresh();
            },
          ),
        ),
      );
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final online = ref.watch(connectivityProvider);
    final pharmacy = ref.watch(myPharmacyProvider);

    return pharmacy.when(
      loading: () => const Center(child: AppLoader()),
      error: (error, _) => ErrorView(
        message: l10n.errorUnknown,
        onRetry: () => ref.invalidate(myPharmacyProvider),
        retryLabel: l10n.commonRetry,
      ),
      data: (bound) {
        if (bound == null) {
          return EmptyState(
            icon: Icons.storefront_outlined,
            title: l10n.portalNoPharmacyTitle,
            message: l10n.portalNoPharmacyBody,
          );
        }
        return ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.xl,
            AppSpacing.lg,
            AppSpacing.xl,
            AppSpacing.xxl,
          ),
          children: [
            _MyPharmacyCard(pharmacy: bound),
            if (!online) ...[
              const SizedBox(height: AppSpacing.lg),
              OfflineBanner(message: l10n.portalOfflineBanner),
            ],
            const SizedBox(height: AppSpacing.lg),
            AppSearchField(
              controller: _search,
              hintText: l10n.portalStockSearchHint,
              onChanged: _onQueryChanged,
            ),
            if (_selected != null) ...[
              const SizedBox(height: AppSpacing.lg),
              _ShakeBox(animation: _shake, child: _UpdatePanel(
                pharmacyId: bound.id,
                medicine: _selected!,
                busy: _busy,
                onSubmit: _submit,
                onConfirm: _confirmStillCorrect,
              )),
            ],
            const SizedBox(height: AppSpacing.xl),
            if (_query.trim().isNotEmpty)
              _SearchResults(query: _query, onSelected: _select)
            else ...[
              _PendingSection(pharmacyId: bound.id),
              _RecentSection(
                pharmacyId: bound.id,
                busy: _busy,
                onSelected: _select,
                onConfirm: (medicine) {
                  setState(() => _selected = medicine);
                  _confirmStillCorrect();
                },
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Gentle horizontal shake used to signal a failed write.
class _ShakeBox extends StatelessWidget {
  const _ShakeBox({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (AppMotion.reduceMotion(context)) {
      return child;
    }
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final t = animation.value;
        final offset = math.sin(t * math.pi * 4) * 8 * (1 - t);
        return Transform.translate(offset: Offset(offset, 0), child: child);
      },
      child: child,
    );
  }
}

class _MyPharmacyCard extends StatelessWidget {
  const _MyPharmacyCard({required this.pharmacy});

  final Pharmacy pharmacy;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colors.cardSurface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.hairline),
      ),
      child: Row(
        children: [
          Icon(Icons.storefront_outlined, color: theme.colorScheme.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.portalMyPharmacy, style: theme.textTheme.labelMedium),
                Text(
                  pharmacy.name,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(pharmacy.address, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          if (pharmacy.isMock)
            Text(l10n.pharmacyNew, style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}

/// The selected medicine with its current report and the instant toggle.
class _UpdatePanel extends ConsumerWidget {
  const _UpdatePanel({
    required this.pharmacyId,
    required this.medicine,
    required this.busy,
    required this.onSubmit,
    required this.onConfirm,
  });

  final String pharmacyId;
  final Medicine medicine;
  final bool busy;
  final ValueChanged<StockStatus> onSubmit;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final subtitle = _subtitle(medicine, l10n);
    final key = (pharmacyId: pharmacyId, medicineId: medicine.id);
    final latest = ref.watch(latestUpdateProvider(key));
    final dispute = ref.watch(portalDisputeProvider(key)).value;
    final report = latest.value;
    final activeDispute =
        (dispute != null && dispute.isActiveAt(DateTime.now())) ? dispute : null;
    final needsCheck = activeDispute != null;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: context.semanticColors.cardSurface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: context.semanticColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DrugName(
            medicine.name,
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(subtitle, style: theme.textTheme.bodySmall),
          ],
          const SizedBox(height: AppSpacing.md),
          if (report == null)
            Text(l10n.updatesNoCurrentReport, style: theme.textTheme.bodyMedium)
          else
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                StockStatusBadge(
                  status: report.status,
                  unconfirmed: isUnconfirmed(report.reportedAt),
                  needsCheck: needsCheck,
                ),
                FreshnessLabel(confirmedAt: report.reportedAt),
              ],
            ),
          if (activeDispute != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.portalReportReason(activeDispute.reason.label(l10n)),
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: context.semanticColors.warningText),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          Text(l10n.stockUpdatePrompt, style: theme.textTheme.titleSmall),
          const SizedBox(height: AppSpacing.md),
          TwoTapStockToggle(
            value: report?.status,
            submitting: busy,
            instantConfirm: true,
            onConfirmed: onSubmit,
          ),
          if (report != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                onPressed: busy ? null : onConfirm,
                icon: const Icon(Icons.verified_outlined, size: 18),
                label: Text(l10n.portalConfirmCorrect),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Query results for the stock search.
class _SearchResults extends ConsumerWidget {
  const _SearchResults({required this.query, required this.onSelected});

  final String query;
  final ValueChanged<Medicine> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final results = ref.watch(portalSearchProvider(query));
    return results.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: AppLoader(),
      ),
      error: (error, _) => ErrorView(
        message: l10n.errorUnknown,
        onRetry: () => ref.invalidate(portalSearchProvider(query)),
      ),
      data: (items) {
        if (items.isEmpty) {
          return EmptyState(
            icon: Icons.search_off_rounded,
            title: l10n.searchNoResults,
            message: l10n.searchNoResultsHint,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final medicine in items)
              _MedicineRow(
                medicine: medicine,
                onTap: () => onSelected(medicine),
              ),
          ],
        );
      },
    );
  }
}

class _PendingSection extends ConsumerWidget {
  const _PendingSection({required this.pharmacyId});

  final String pharmacyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final pending = ref.watch(pendingUpdatesProvider).value ?? const [];
    final forPharmacy = [
      for (final update in pending)
        if (update.pharmacyId == pharmacyId) update,
    ];
    if (forPharmacy.isEmpty) {
      return const SizedBox.shrink();
    }
    final medicines = ref.watch(allMedicinesProvider).value ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: l10n.portalPendingSync),
        for (final update in forPharmacy)
          _PendingRow(
            update: update,
            medicineName: medicines
                .where((m) => m.id == update.medicineId)
                .map((m) => m.name)
                .firstOrNull,
          ),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}

class _PendingRow extends StatelessWidget {
  const _PendingRow({required this.update, this.medicineName});

  final PharmacyStockUpdate update;
  final String? medicineName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Text(
              medicineName ?? update.medicineId,
              style: theme.textTheme.bodyMedium,
            ),
          ),
          StockStatusBadge(status: update.status, compact: true),
          const SizedBox(width: AppSpacing.sm),
          SyncPendingBadge(compact: true),
        ],
      ),
    );
  }
}

class _RecentSection extends ConsumerWidget {
  const _RecentSection({
    required this.pharmacyId,
    required this.busy,
    required this.onSelected,
    required this.onConfirm,
  });

  final String pharmacyId;
  final bool busy;
  final ValueChanged<Medicine> onSelected;
  final ValueChanged<Medicine> onConfirm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final recent = ref.watch(portalRecentUpdatesProvider(pharmacyId)).value ??
        const [];
    if (recent.isEmpty) {
      return EmptyState(
        icon: Icons.history_toggle_off_rounded,
        title: l10n.portalNoUpdatesYet,
        message: l10n.portalNoRecentItems,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: l10n.portalUpdatedRecently),
        for (final item in recent)
          _RecentRow(
            item: item,
            busy: busy,
            onTap: () => onSelected(item.medicine),
            onConfirm: () => onConfirm(item.medicine),
          ),
      ],
    );
  }
}

class _RecentRow extends StatelessWidget {
  const _RecentRow({
    required this.item,
    required this.busy,
    required this.onTap,
    required this.onConfirm,
  });

  final PortalUpdateItem item;
  final bool busy;
  final VoidCallback onTap;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final update = item.update;
    final stale = update != null && isUnconfirmed(update.reportedAt);
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.mdAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            Expanded(
              child: DrugName(
                item.medicine.name,
                style: theme.textTheme.bodyMedium,
              ),
            ),
            if (update != null)
              StockStatusBadge(status: update.status, unconfirmed: stale),
            if (stale) ...[
              const SizedBox(width: AppSpacing.sm),
              TextButton(
                onPressed: busy ? null : onConfirm,
                child: Text(l10n.portalConfirmCorrect),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MedicineRow extends StatelessWidget {
  const _MedicineRow({required this.medicine, required this.onTap});

  final Medicine medicine;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final subtitle = _subtitle(medicine, l10n);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: DrugName(medicine.name),
      subtitle: subtitle == null ? null : Text(subtitle),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}

/// "500 mg · tablet · 20" summary line, or null when there is nothing to show.
String? _subtitle(Medicine medicine, AppLocalizations l10n) {
  final parts = <String>[
    ...medicine.strengths,
    for (final form in medicine.forms) form.label(l10n),
    if (medicine.packSize != null) '${medicine.packSize}',
  ];
  if (parts.isEmpty) {
    return null;
  }
  return parts.join(' · ');
}
