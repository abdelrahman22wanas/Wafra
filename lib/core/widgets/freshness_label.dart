import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utils/relative_time.dart';

/// Always-visible freshness line: "Confirmed 12 min ago", or "Unconfirmed"
/// once the report is older than 24 hours. Never relies on colour alone (icon
/// plus word).
class FreshnessLabel extends StatelessWidget {
  const FreshnessLabel({
    super.key,
    required this.confirmedAt,
    this.now,
    this.compact = false,
  });

  final DateTime confirmedAt;
  final DateTime? now;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    final stale = isUnconfirmed(confirmedAt, now: now);

    final label = stale
        ? l10n.statusUnconfirmed
        : l10n.freshnessConfirmed(formatRelativeTime(confirmedAt, l10n, now: now));
    final color = stale ? colors.statusUnconfirmed : theme.colorScheme.outline;
    final icon = stale ? Icons.help_outline_rounded : Icons.schedule_rounded;

    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 14 : 16, color: color),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: (compact
                      ? theme.textTheme.labelSmall
                      : theme.textTheme.labelMedium)
                  ?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
