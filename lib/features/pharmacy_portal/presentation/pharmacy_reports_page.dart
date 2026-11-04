import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/relative_time.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/data/catalog_providers.dart';
import '../../../shared/models/enums.dart';
import '../../../shared/models/enums_l10n.dart';
import '../application/portal_providers.dart';

/// "Needs check" reports raised against the pharmacy, newest first. A report is
/// shown only to the pharmacy that owns it; the patient's note is never shown
/// to anyone else and the reporter is never identified.
class PharmacyReportsPage extends ConsumerWidget {
  const PharmacyReportsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final pharmacy = ref.watch(myPharmacyProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.portalReportsTitle)),
      body: pharmacy.when(
        loading: () => const Center(child: AppLoader()),
        error: (error, _) => ErrorView(
          message: l10n.errorUnknown,
          onRetry: () => ref.invalidate(myPharmacyProvider),
        ),
        data: (bound) {
          if (bound == null) {
            return EmptyState(
              icon: Icons.flag_outlined,
              title: l10n.portalReportsEmptyTitle,
              message: l10n.portalReportsEmptyBody,
            );
          }
          return _ReportsBody(pharmacyId: bound.id);
        },
      ),
    );
  }
}

class _ReportsBody extends ConsumerWidget {
  const _ReportsBody({required this.pharmacyId});

  final String pharmacyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final reports = ref.watch(pharmacyReportsProvider(pharmacyId));
    return reports.when(
      loading: () => const Center(child: AppLoader()),
      error: (error, _) => ErrorView(
        message: l10n.errorUnknown,
        onRetry: () => ref.invalidate(pharmacyReportsProvider(pharmacyId)),
      ),
      data: (items) {
        if (items.isEmpty) {
          return EmptyState(
            icon: Icons.flag_outlined,
            title: l10n.portalReportsEmptyTitle,
            message: l10n.portalReportsEmptyBody,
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
            for (final report in items)
              _ReportCard(
                pharmacyId: pharmacyId,
                medicineName: report.medicine.name,
                reasonLabel: report.dispute.reason.label(l10n),
                reportedLabel: formatRelativeTime(report.dispute.reportedAt, l10n),
                note: report.dispute.note,
                medicineId: report.medicine.id,
              ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              l10n.portalReportsOnlyHere,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      },
    );
  }
}

class _ReportCard extends ConsumerStatefulWidget {
  const _ReportCard({
    required this.pharmacyId,
    required this.medicineId,
    required this.medicineName,
    required this.reasonLabel,
    required this.reportedLabel,
    this.note,
  });

  final String pharmacyId;
  final String medicineId;
  final String medicineName;
  final String reasonLabel;
  final String reportedLabel;
  final String? note;

  @override
  ConsumerState<_ReportCard> createState() => _ReportCardState();
}

class _ReportCardState extends ConsumerState<_ReportCard> {
  bool _busy = false;

  Future<void> _resolve(StockStatus status) async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    await ref.read(pharmacyToolsProvider).forceStatus(
          pharmacyId: widget.pharmacyId,
          medicineId: widget.medicineId,
          status: status,
        );
    ref.read(stockVersionProvider.notifier).bump();
    if (!mounted) {
      return;
    }
    setState(() => _busy = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).portalReportResolved)),
      );
  }

  Future<void> _fixStock() async {
    final l10n = AppLocalizations.of(context);
    final status = await showModalBottomSheet<StockStatus>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(
                l10n.portalChooseStatus,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            for (final option in StockStatus.values)
              ListTile(
                leading: StockStatusBadge(status: option),
                title: Text(option.label(l10n)),
                onTap: () => Navigator.pop(context, option),
              ),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
    if (status != null) {
      await _resolve(status);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colors.cardSurface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: DrugName(
                  widget.medicineName,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              const StockStatusBadge(status: StockStatus.inStock, needsCheck: true),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.portalReportReason(widget.reasonLabel),
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: colors.warningText),
          ),
          Text(widget.reportedLabel, style: theme.textTheme.bodySmall),
          if (widget.note != null && widget.note!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.portalReportNote(widget.note!),
              style: theme.textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              FilledButton.tonal(
                onPressed: _busy ? null : () => _resolve(StockStatus.inStock),
                child: Text(l10n.portalConfirmStock),
              ),
              OutlinedButton(
                onPressed: _busy ? null : _fixStock,
                child: Text(l10n.portalFixStock),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
