import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../shared/models/enums_l10n.dart';
import '../../shared/models/medicine.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'drug_name.dart';
import 'save_heart_button.dart';

/// A card describing one medicine for search results and the all-medicines
/// list. [inStockCount] is the number of (fresh, confirmed) pharmacies that
/// currently carry the medicine and only shows when greater than zero.
///
/// When [onToggleSaved] is provided a heart appears on the trailing edge; [saved]
/// drives its state.
class MedicineTile extends StatelessWidget {
  const MedicineTile({
    super.key,
    required this.medicine,
    required this.inStockCount,
    this.onTap,
    this.saved = false,
    this.onToggleSaved,
  });

  final Medicine medicine;
  final int inStockCount;
  final VoidCallback? onTap;
  final bool saved;
  final VoidCallback? onToggleSaved;

  String _ingredientLabel() {
    return medicine.activeIngredients.map((i) => i.name).join(', ');
  }

  /// "500 mg · tablet · 24" — the same summary the search suggestion rows use.
  /// It is what distinguishes two packs/strengths of the same brand when the
  /// display name is the shared brand.
  String? _summary(AppLocalizations l10n) {
    final parts = <String>[
      if (medicine.strengths.isNotEmpty) medicine.strengths.first,
      if (medicine.forms.isNotEmpty) medicine.forms.first.label(l10n),
      if (medicine.packSize != null) '${medicine.packSize}',
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    final l10n = AppLocalizations.of(context);
    final outline = theme.colorScheme.outline;

    return Semantics(
      container: true,
      button: onTap != null,
      child: MergeSemantics(
        child: Material(
          color: colors.cardSurface,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.lgAll,
            side: BorderSide(color: colors.hairline),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.lgAll,
            child: Padding(
              padding: AppSpacing.card,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DrugName(
                          medicine.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (medicine.activeIngredients.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            _ingredientLabel(),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: outline,
                            ),
                          ),
                        ],
                        if (_summary(l10n) != null) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            _summary(l10n)!,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: outline,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  if (inStockCount > 0) ...[
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: AppSizes.iconMd,
                          color: colors.statusIn,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          l10n.medicineStockCount(inStockCount),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.statusInText,
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    Icon(
                      Icons.help_outline_rounded,
                      size: AppSizes.iconMd,
                      color: outline,
                    ),
                  ],
                  if (onToggleSaved != null) ...[
                    const SizedBox(width: AppSpacing.xs),
                    SaveHeartButton(saved: saved, onPressed: onToggleSaved),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
