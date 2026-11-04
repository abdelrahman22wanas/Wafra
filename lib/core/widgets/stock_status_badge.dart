import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../shared/models/enums.dart';
import '../../shared/models/enums_l10n.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/motion.dart';

/// Pill for a stock status: background, icon and word.
///
/// Status is never conveyed by colour alone, so the compact variant keeps the
/// icon and the word. Text uses dedicated dark/light colours (at least 4.5:1
/// contrast on the pill background).
///
/// When [unconfirmed] is true the badge is rendered in the neutral
/// "unconfirmed" style regardless of [status], matching the ranking rule that
/// reports older than 24h are labelled rather than hidden.
class StockStatusBadge extends StatelessWidget {
  const StockStatusBadge({
    super.key,
    required this.status,
    this.unconfirmed = false,
    this.needsCheck = false,
    this.compact = false,
    this.dotOnly = false,
  });

  final StockStatus status;
  final bool unconfirmed;

  /// Whether an active patient dispute flags this record "Needs check".
  /// Takes precedence over [unconfirmed].
  final bool needsCheck;
  final bool compact;

  /// Only a coloured dot (for dense lists). The semantic label still carries
  /// the status word for screen readers; visual contexts using [dotOnly] must
  /// show the word nearby.
  final bool dotOnly;

  ({Color accent, Color bg, Color text, IconData icon}) _style(
    AppSemanticColors c,
  ) {
    if (needsCheck) {
      return (
        accent: c.statusLow,
        bg: c.warningBg,
        text: c.warningText,
        icon: Icons.report_problem_rounded,
      );
    }
    if (unconfirmed) {
      return (
        accent: c.statusUnconfirmed,
        bg: c.statusUnconfirmedBg,
        text: c.statusUnconfirmedText,
        icon: Icons.help_rounded,
      );
    }
    return switch (status) {
      StockStatus.inStock => (
          accent: c.statusIn,
          bg: c.statusInBg,
          text: c.statusInText,
          icon: Icons.check_circle_rounded,
        ),
      StockStatus.low => (
          accent: c.statusLow,
          bg: c.statusLowBg,
          text: c.statusLowText,
          icon: Icons.error_rounded,
        ),
      StockStatus.out => (
          accent: c.statusOut,
          bg: c.statusOutBg,
          text: c.statusOutText,
          icon: Icons.cancel_rounded,
        ),
    };
  }

  String _label(AppLocalizations l10n) {
    if (needsCheck) {
      return l10n.statusNeedsCheck;
    }
    if (unconfirmed) {
      return l10n.statusUnconfirmed;
    }
    return status.label(l10n);
  }

  @override
  Widget build(BuildContext context) {
    final style = _style(context.semanticColors);
    final l10n = AppLocalizations.of(context);
    final label = _label(l10n);

    if (dotOnly) {
      return Semantics(
        label: label,
        child: Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: style.accent, shape: BoxShape.circle),
        ),
      );
    }

    final textStyle = (compact
            ? Theme.of(context).textTheme.labelSmall
            : Theme.of(context).textTheme.labelMedium)
        ?.copyWith(color: style.text, fontWeight: FontWeight.w700);

    final pill = Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppSpacing.sm : AppSpacing.md,
        vertical: compact ? 2 : AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: style.bg,
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: style.accent.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            style.icon,
            size: compact ? AppSizes.iconXs : AppSizes.iconSm,
            color: style.accent,
          ),
          SizedBox(width: compact ? AppSpacing.xs : AppSpacing.sm),
          Text(label, style: textStyle),
        ],
      ),
    );

    return Semantics(
      label: label,
      excludeSemantics: true,
      child: AnimatedSwitcher(
        duration: AppMotion.resolve(context, AppMotion.base),
        child: KeyedSubtree(
          key: ValueKey<String>('${style.icon.codePoint}-$label'),
          child: pill,
        ),
      ),
    );
  }
}
