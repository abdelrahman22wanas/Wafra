import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Small trust pill ("Verified pharmacy"). Always pairs the verification icon
/// with a word, so trust is never conveyed by colour alone.
class TrustBadge extends StatelessWidget {
  const TrustBadge({
    super.key,
    this.label,
    this.verified = true,
    this.compact = false,
  });

  /// Overrides the default "Verified" label.
  final String? label;

  /// Whether to render the positive (verified) or the neutral state.
  final bool verified;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    final text = label ?? l10n.commonVerified;

    final accent = verified ? colors.brandAccent : theme.colorScheme.outline;
    final bg = verified
        ? colors.brandAccent.withValues(alpha: 0.12)
        : colors.statusUnconfirmedBg;

    final textStyle = (compact
            ? theme.textTheme.labelSmall
            : theme.textTheme.labelMedium)
        ?.copyWith(color: accent, fontWeight: FontWeight.w700);

    return Semantics(
      label: verified ? l10n.commonVerifiedTooltip : text,
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? AppSpacing.sm : AppSpacing.md,
          vertical: compact ? 2 : AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: AppRadius.pillAll,
          border: Border.all(color: accent.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              verified
                  ? Icons.verified_rounded
                  : Icons.help_outline_rounded,
              size: compact ? AppSizes.iconXs : AppSizes.iconSm,
              color: accent,
            ),
            SizedBox(width: compact ? AppSpacing.xs : AppSpacing.sm),
            Text(text, style: textStyle),
          ],
        ),
      ),
    );
  }
}
