import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/motion.dart';

/// Banner shown while the device is offline. Slides down into place on appear
/// (a short fade + fade when the platform asks to reduce motion) and always
/// pairs the icon with a word, so the state is never conveyed by colour alone.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({
    super.key,
    this.message,
    this.onRetry,
    this.retryLabel,
    this.icon = Icons.cloud_off_outlined,
  });

  /// Overrides the default "You're offline" copy.
  final String? message;

  /// When set, a retry action is shown after the message.
  final VoidCallback? onRetry;
  final String? retryLabel;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = message ?? l10n.commonOffline;

    final content = _Content(
      text: text,
      icon: icon,
      onRetry: onRetry,
      retryLabel: retryLabel ?? l10n.commonRetry,
    );

    if (AppMotion.reduceMotion(context)) {
      return content;
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppMotion.base,
      curve: AppMotion.enter,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * -12),
          child: child,
        ),
      ),
      child: content,
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({
    required this.text,
    required this.icon,
    required this.onRetry,
    required this.retryLabel,
  });

  final String text;
  final IconData icon;
  final VoidCallback? onRetry;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.semanticColors;

    return Semantics(
      liveRegion: true,
      label: text,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: colors.infoBg,
          borderRadius: AppRadius.mdAll,
          border: Border.all(color: colors.infoText.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(icon, size: AppSizes.iconMd, color: colors.infoText),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                text,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.infoText,
                ),
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(width: AppSpacing.sm),
              TextButton(
                onPressed: onRetry,
                child: Text(retryLabel),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
