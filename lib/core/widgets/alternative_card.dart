import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../shared/models/enums_l10n.dart';
import '../../shared/models/medicine.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'drug_name.dart';

/// A safe equivalent medicine that is currently in stock. Never implies
/// substitution: shown under the "Alternatives — ask your pharmacist" notice.
class AlternativeCard extends StatelessWidget {
  const AlternativeCard({
    super.key,
    required this.medicine,
    required this.inStockCount,
    this.onFind,
  });

  final Medicine medicine;

  /// Number of nearby pharmacies currently reporting this in stock.
  final int inStockCount;

  final VoidCallback? onFind;

  String? _summary(AppLocalizations l10n) {
    final parts = <String>[
      l10n.altSameIngredient,
      if (medicine.strengths.isNotEmpty) medicine.strengths.first,
      if (medicine.forms.isNotEmpty) medicine.forms.first.label(l10n),
      if (medicine.packSize != null) '${medicine.packSize}',
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.semanticColors;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DrugName(medicine.name, style: theme.textTheme.titleMedium),
                    if (_summary(l10n) != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        _summary(l10n)!,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: theme.colorScheme.outline),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: colors.statusInBg,
                    borderRadius: AppRadius.pillAll,
                    border:
                        Border.all(color: colors.statusIn.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_circle_rounded,
                          size: AppSizes.iconXs, color: colors.statusIn),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Text(
                          l10n.medicineInStockAtPharmacies(inStockCount),
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colors.statusInText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              TextButton(
                onPressed: onFind,
                child: Text(l10n.medicineFind),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
