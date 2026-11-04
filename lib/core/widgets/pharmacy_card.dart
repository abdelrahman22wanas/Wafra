import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../shared/models/medicine.dart';
import '../config/constants.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utils/geo_utils.dart';
import 'opening_status.dart';
import 'save_heart_button.dart';

/// One pharmacy card with opening state, distance and quick actions.
///
/// When [onToggleSaved] is provided a heart appears in the action row; [saved]
/// drives its state.
class PharmacyCard extends StatelessWidget {
  const PharmacyCard({
    super.key,
    required this.pharmacy,
    required this.anchor,
    this.onTap,
    this.saved = false,
    this.onToggleSaved,
  });

  final Pharmacy pharmacy;
  final GeoPoint anchor;
  final VoidCallback? onTap;
  final bool saved;
  final VoidCallback? onToggleSaved;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    final l10n = AppLocalizations.of(context);
    final outline = theme.colorScheme.outline;

    return Material(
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      pharmacy.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _OpeningPill(pharmacy: pharmacy),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                pharmacy.address,
                style: theme.textTheme.bodySmall?.copyWith(color: outline),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Icon(Icons.near_me_rounded,
                      size: AppSizes.iconSm, color: outline),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    l10n.commonKm(formatDistance(pharmacy.kmFrom(anchor))),
                    style: theme.textTheme.bodySmall?.copyWith(color: outline),
                  ),
                  const Spacer(),
                  if (onToggleSaved != null)
                    SaveHeartButton(
                      saved: saved,
                      onPressed: onToggleSaved,
                    ),
                  IconButton(
                    tooltip: l10n.commonCall,
                    icon: const Icon(Icons.phone_rounded),
                    onPressed: () {
                      final phone = pharmacy.phone.replaceAll(
                        RegExp(r'[^0-9+]'),
                        '',
                      );
                      unawaited(launchUrl(Uri.parse('tel:$phone')));
                    },
                  ),
                  IconButton(
                    tooltip: l10n.commonOpenInMaps,
                    icon: const Icon(Icons.map_rounded),
                    onPressed: () {
                      final uri = Uri.parse(
                        'https://www.google.com/maps/search/?api=1'
                        '&query=${pharmacy.geo.latitude},${pharmacy.geo.longitude}',
                      );
                      unawaited(launchUrl(uri));
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Open now" / "Closed" pill that also shows today's hours when open.
class _OpeningPill extends StatelessWidget {
  const _OpeningPill({required this.pharmacy});

  final Pharmacy pharmacy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();
    final open = pharmacy.isOpenAt(now);

    final background = open
        ? colors.statusInBg
        : theme.colorScheme.errorContainer;
    final labelColor = open
        ? colors.statusInText
        : theme.colorScheme.onErrorContainer;

    final label = openStatusLabel(pharmacy, now, l10n);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.pillAll,
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(color: labelColor),
      ),
    );
  }
}
