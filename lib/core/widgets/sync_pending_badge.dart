import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Small neutral badge shown next to an update that is queued locally and
/// waiting to sync. Uses the info colours and always pairs the icon with the
/// word, so the state is never conveyed by colour alone.
class SyncPendingBadge extends StatelessWidget {
  const SyncPendingBadge({super.key, this.label, this.compact = false});

  /// Overrides the default "Waiting to sync" label.
  final String? label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    final text = label ?? l10n.portalPendingSync;

    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? AppSpacing.sm : AppSpacing.md,
          vertical: compact ? 2 : AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: colors.infoBg,
          borderRadius: AppRadius.pillAll,
          border: Border.all(color: colors.infoText.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_upload_outlined,
              size: compact ? 14 : 16,
              color: colors.infoText,
            ),
            SizedBox(width: compact ? AppSpacing.xs : AppSpacing.sm),
            Text(
              text,
              style: (compact
                      ? theme.textTheme.labelSmall
                      : theme.textTheme.labelMedium)
                  ?.copyWith(color: colors.infoText, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
