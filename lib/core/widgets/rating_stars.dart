import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// A five-star rating control (read-only). The numeric value and the star row
/// are announced together through one semantic label.
class RatingStars extends StatelessWidget {
  const RatingStars({
    super.key,
    required this.rating,
    this.max = 5,
    this.reviewCount,
    this.compact = false,
  });

  /// Rating in the range `0..max`.
  final double rating;
  final int max;
  final int? reviewCount;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    final starColor = colors.statusLow;
    final emptyColor = theme.colorScheme.outline;
    final size = compact ? AppSizes.iconXs : AppSizes.iconSm;
    final clamped = rating.clamp(0, max).toDouble();

    final stars = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < max; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.xs / 2),
          Icon(
            _iconFor(clamped - i),
            size: size,
            color: clamped - i >= 0.25 ? starColor : emptyColor,
          ),
        ],
      ],
    );

    return Semantics(
      label: l10n.ratingStarsLabel(
        clamped.toStringAsFixed(1),
        max,
      ),
      excludeSemantics: true,
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        children: [
          stars,
          if (!compact) ...[
            Text(
              clamped.toStringAsFixed(1),
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (reviewCount != null)
              Text(
                l10n.ratingReviews(reviewCount!),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
          ],
        ],
      ),
    );
  }

  IconData _iconFor(double value) {
    if (value >= 0.75) {
      return Icons.star_rounded;
    }
    if (value >= 0.25) {
      return Icons.star_half_rounded;
    }
    return Icons.star_outline_rounded;
  }
}
