import 'package:flutter/material.dart';

import '../../../core/theme/portal_colors.dart';

enum PortalBannerTone { info, warning, error }

class PortalMessageBanner extends StatelessWidget {
  const PortalMessageBanner({
    required this.message,
    this.tone = PortalBannerTone.info,
    this.icon,
    this.action,
    super.key,
  });

  final String message;
  final PortalBannerTone tone;
  final IconData? icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final (background, foreground, defaultIcon) = switch (tone) {
      PortalBannerTone.info => (
          PortalColors.infoBg,
          PortalColors.infoText,
          Icons.info_outline,
        ),
      PortalBannerTone.warning => (
          PortalColors.warningBg,
          PortalColors.warningText,
          Icons.warning_amber_rounded,
        ),
      PortalBannerTone.error => (
          PortalColors.statusOutBg,
          PortalColors.statusOutText,
          Icons.error_outline,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon ?? defaultIcon, size: 20, color: foreground),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: foreground),
            ),
          ),
          if (action != null) ...[
            const SizedBox(width: 12),
            action!,
          ],
        ],
      ),
    );
  }
}
