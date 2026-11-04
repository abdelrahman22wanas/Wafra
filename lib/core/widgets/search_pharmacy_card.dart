import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/constants.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/domain/ranking.dart';
import '../../shared/models/enums.dart';
import '../../shared/models/medicine.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utils/geo_utils.dart';
import 'freshness_label.dart';
import 'opening_status.dart';
import 'press_scale.dart';
import 'stock_status_badge.dart';

/// One search-result pharmacy: name, distance + hours line, stock badge,
/// freshness and Call / Directions actions. When [muted] (stale reports) the
/// card is visually quieter while remaining fully readable.
class SearchPharmacyCard extends StatelessWidget {
  const SearchPharmacyCard({
    super.key,
    required this.ranked,
    required this.anchor,
    this.muted = false,
    this.onTap,
    this.onReport,
  });

  final RankedPharmacy ranked;
  final GeoPoint anchor;
  final bool muted;
  final VoidCallback? onTap;

  /// When set, a "Report wrong stock" action opens the report flow.
  final VoidCallback? onReport;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    final l10n = AppLocalizations.of(context);
    final pharmacy = ranked.pharmacy;
    final update = ranked.update;

    final content = Column(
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
            StockStatusBadge(
              status: update?.status ?? StockStatus.out,
              unconfirmed: ranked.unconfirmed,
              needsCheck: ranked.needsCheck,
              compact: true,
            ),
          ],
        ),
        if (ranked.needsCheck) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.sectionNeedsCheckHint,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.warningText,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Icon(
              Icons.near_me_rounded,
              size: AppSizes.iconXs,
              color: theme.colorScheme.outline,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              l10n.commonKm(formatDistance(pharmacy.kmFrom(anchor))),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
            _bullet(context),
            Flexible(child: _HoursLine(pharmacy: pharmacy)),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          pharmacy.address,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.outline,
          ),
        ),
        if (update != null) ...[
          const SizedBox(height: AppSpacing.xs),
          FreshnessLabel(confirmedAt: update.reportedAt, compact: true),
        ],
        const Divider(height: AppSpacing.xl),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.xs,
          children: [
            _Action(
              icon: Icons.phone_rounded,
              label: l10n.commonCall,
              onTap: () {
                unawaited(
                  launchUrl(
                    Uri.parse(
                      'tel:${pharmacy.phone.replaceAll(RegExp(r'[^0-9+]'), '')}',
                    ),
                  ),
                );
              },
            ),
            _Action(
              icon: Icons.navigation_rounded,
              label: l10n.commonDirections,
              onTap: () {
                unawaited(
                  launchUrl(
                    Uri.parse(
                      'https://www.google.com/maps/dir/?api=1&destination='
                      '${pharmacy.geo.latitude},${pharmacy.geo.longitude}',
                    ),
                  ),
                );
              },
            ),
            if (onReport != null)
              _Action(
                icon: Icons.report_gmailerrorred_rounded,
                label: l10n.pharmacyReportWrongStock,
                onTap: onReport!,
              ),
          ],
        ),
      ],
    );

    return Material(
      color: colors.cardSurface.withValues(alpha: muted ? 0.7 : 1),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.lgAll,
        side: BorderSide(color: colors.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: AppSpacing.card, child: content),
      ),
    );
  }

  Widget _bullet(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      child: Text(
        '·',
        style: TextStyle(color: Theme.of(context).colorScheme.outline),
      ),
    );
  }
}

class _HoursLine extends StatelessWidget {
  const _HoursLine({required this.pharmacy});

  final Pharmacy pharmacy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();
    final open = pharmacy.isOpenAt(now);

    final String label;
    final Color color;
    if (open) {
      color = colors.statusInText;
      label = openStatusLabel(pharmacy, now, l10n);
    } else {
      color = theme.colorScheme.error;
      label = l10n.pharmacyClosed;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.schedule_rounded,
          size: AppSizes.iconXs,
          color: color,
        ),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: AppSizes.absoluteMinTouchTarget,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.mdAll,
          child: PressScale(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: AppSizes.iconMd,
                      color: theme.colorScheme.primary),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    label,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
