import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Card that explains *why* Wafra wants a permission before the OS prompt is
/// shown, then offers Allow / Not now.
///
/// Defaults describe the notification permission (used by the alerts tab);
/// callers can override the [icon] and copy for other permissions such as the
/// camera.
class PermissionExplainer extends StatelessWidget {
  const PermissionExplainer({
    super.key,
    required this.onAllow,
    required this.onNotNow,
    this.denied = false,
    this.icon = Icons.notifications_active_outlined,
    this.title,
    this.body,
    this.deniedBody,
    this.allowLabel,
    this.enableLabel,
    this.notNowLabel,
  });

  final VoidCallback onAllow;
  final VoidCallback? onNotNow;
  final bool denied;

  /// Leading icon; defaults to the notifications icon.
  final IconData icon;

  /// Title override; defaults to the alerts permission title.
  final String? title;

  /// Body shown before the permission is requested.
  final String? body;

  /// Body shown after the permission was denied.
  final String? deniedBody;

  /// Primary button label when not yet denied.
  final String? allowLabel;

  /// Primary button label when denied (typically opens settings).
  final String? enableLabel;

  /// Secondary button label.
  final String? notNowLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.semanticColors;

    return Container(
      padding: AppSpacing.card,
      decoration: BoxDecoration(
        color: colors.cardSurface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.infoText.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: colors.infoText),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  title ?? l10n.alertsPermissionTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: colors.infoText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            denied
                ? (deniedBody ?? l10n.alertsPermissionDeniedHint)
                : (body ?? l10n.alertsPermissionBody),
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              FilledButton(
                onPressed: onAllow,
                child: Text(
                  denied
                      ? (enableLabel ?? l10n.alertsPermissionEnable)
                      : (allowLabel ?? l10n.alertsPermissionAllow),
                ),
              ),
              if (!denied && onNotNow != null)
                TextButton(
                  onPressed: onNotNow,
                  child: Text(notNowLabel ?? l10n.alertsPermissionNotNow),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
