import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../shared/data/catalog_providers.dart';
import '../../shared/data/catalog_repository.dart';
import '../../shared/models/enums_l10n.dart';
import '../../shared/models/stock_dispute.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utils/bidi.dart';
import 'press_scale.dart';
import 'success_check.dart';

/// Patient-facing "Report wrong stock" sheet.
///
/// Lets a patient say what is wrong with the reported stock for one
/// (medicine, pharmacy) pair: the item is not there, it is the wrong item, or
/// the pharmacy was closed. A report is a [PharmacyDispute]: it never sets or
/// refreshes status, and never moves a pharmacy between tiers. One report per
/// record per day is allowed (keyed by an anonymous per-install id). It never
/// substitutes a medicine.
class ReportSheet extends ConsumerStatefulWidget {
  const ReportSheet({
    super.key,
    required this.medicineId,
    required this.medicineName,
    required this.pharmacyId,
    required this.pharmacyName,
  });

  final String medicineId;
  final String medicineName;
  final String pharmacyId;
  final String pharmacyName;

  /// Opens the sheet for one (medicine, pharmacy) pair.
  ///
  /// Completes with `true` when a report was recorded.
  static Future<bool> show(
    BuildContext context, {
    required String medicineId,
    required String medicineName,
    required String pharmacyId,
    required String pharmacyName,
  }) async {
    final recorded = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ReportSheet(
        medicineId: medicineId,
        medicineName: medicineName,
        pharmacyId: pharmacyId,
        pharmacyName: pharmacyName,
      ),
    );
    return recorded ?? false;
  }

  @override
  ConsumerState<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<ReportSheet> {
  final TextEditingController _note = TextEditingController();
  StockDisputeReason? _reason;
  bool _submitting = false;
  bool _done = false;
  bool _limitReached = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final reason = _reason;
    if (reason == null || _submitting) {
      return;
    }
    final medicineId = widget.medicineId;
    final pharmacyId = widget.pharmacyId;
    setState(() {
      _submitting = true;
      _limitReached = false;
    });

    final installId = await ref.read(anonymousInstallIdProvider.future);
    final note = _note.text.trim();
    final result = await ref
        .read(catalogRepositoryProvider)
        .reportDispute(
          PharmacyDispute(
            pharmacyId: pharmacyId,
            medicineId: medicineId,
            reason: reason,
            reportedAt: DateTime.now(),
            reporterId: installId,
            note: note.isEmpty ? null : note,
          ),
        );

    if (!mounted) {
      return;
    }
    if (result == DisputeReportResult.accepted) {
      ref.read(stockVersionProvider.notifier).bump();
      setState(() {
        _submitting = false;
        _done = true;
      });
    } else {
      setState(() {
        _submitting = false;
        _limitReached = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _done ? _buildDone(context) : _buildForm(context);
  }

  Widget _buildDone(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.semanticColors;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SuccessCheck(
              size: AppSizes.illustrationXl,
              color: colors.statusIn,
              semanticLabel: l10n.reportSheetSubmitted,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.reportSheetThanksTitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.reportSheetThanksBody,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(l10n.commonDone),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.semanticColors;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.xl,
            AppSpacing.lg,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.reportSheetTitle,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (widget.medicineName.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.reportSheetSubtitle(
                    isolateLtr(widget.medicineName),
                    widget.pharmacyName,
                  ),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.outline,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              Text(
                l10n.reportSheetReasonPrompt,
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final reason in StockDisputeReason.values) ...[
                _ReportOption(
                  reason: reason,
                  selected: _reason == reason,
                  onTap: _submitting
                      ? null
                      : () => setState(() {
                          _reason = reason;
                          _limitReached = false;
                        }),
                ),
                if (reason != StockDisputeReason.values.last)
                  const SizedBox(height: AppSpacing.sm),
              ],
              const SizedBox(height: AppSpacing.lg),
              TextField(
                controller: _note,
                enabled: !_submitting,
                maxLines: 3,
                maxLength: 200,
                textInputAction: TextInputAction.newline,
                decoration: InputDecoration(
                  labelText: l10n.reportSheetNoteLabel,
                  hintText: l10n.reportSheetNoteHint,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.privacy_tip_outlined,
                    size: AppSizes.iconSm,
                    color: theme.colorScheme.outline,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      l10n.reportSheetPrivacyHint,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  ),
                ],
              ),
              if (_limitReached) ...[
                const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: AppSizes.iconSm,
                      color: colors.warningText,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        l10n.reportSheetLimitReached,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.warningText,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _submitting
                          ? null
                          : () => Navigator.of(context).pop(false),
                      child: Text(l10n.commonCancel),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: FilledButton(
                      onPressed: (_reason == null || _submitting) ? null : _submit,
                      child: _submitting
                          ? const SizedBox(
                              width: AppSizes.iconSm,
                              height: AppSizes.iconSm,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.onSignal,
                              ),
                            )
                          : Text(l10n.reportSheetSubmit),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportOption extends StatelessWidget {
  const _ReportOption({
    required this.reason,
    required this.selected,
    required this.onTap,
  });

  final StockDisputeReason reason;
  final bool selected;
  final VoidCallback? onTap;

  IconData get _icon => switch (reason) {
    StockDisputeReason.notThere => Icons.search_off_rounded,
    StockDisputeReason.wrongItem => Icons.published_with_changes_rounded,
    StockDisputeReason.closed => Icons.storefront_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    final l10n = AppLocalizations.of(context);
    final accent = theme.colorScheme.primary;

    return Semantics(
      button: true,
      selected: selected,
      label: reason.label(l10n),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.mdAll,
          child: PressScale(
            enabled: onTap != null,
            child: Container(
              constraints: const BoxConstraints(
                minHeight: AppSizes.absoluteMinTouchTarget,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: selected
                    ? accent.withValues(alpha: 0.08)
                    : theme.colorScheme.surface,
                borderRadius: AppRadius.mdAll,
                border: Border.all(
                  color: selected ? accent : colors.hairline,
                  width: selected ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(_icon, color: accent),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      reason.label(l10n),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.onSurface,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                  if (selected)
                    Icon(Icons.check_circle_rounded, color: accent),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
