import 'package:flutter/material.dart';

import '../config/constants.dart';
import '../config/ranking_config.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../shared/domain/ranking.dart';
import '../../shared/models/medicine.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utils/geo_utils.dart';
import '../utils/relative_time.dart';
import '../utils/time_utils.dart';
import 'stock_status_badge.dart';

/// A card describing one pharmacy for a medicine search result, wired to a
/// [RankedPharmacy]. Distance is measured from [anchor] (defaults to the mock
/// city centre) and the stock badge is only shown when a report exists.
class PharmacyTile extends StatelessWidget {
  const PharmacyTile({
    super.key,
    required this.ranked,
    this.anchor = kMockCityCenter,
    this.onTap,
  });

  final RankedPharmacy ranked;
  final GeoPoint anchor;
  final VoidCallback? onTap;

  Pharmacy get _pharmacy => ranked.pharmacy;

  String _openingLabel(AppLocalizations l10n) {
    final pharmacy = _pharmacy;
    final now = DateTime.now();
    if (pharmacy.isAlwaysOpen) {
      return l10n.pharmacyOpenNow;
    }
    if (pharmacy.isOpenAt(now)) {
      final closes = pharmacy.currentCloseMinutesAt(now) ?? pharmacy.closesAtMinutes;
      return l10n.pharmacyOpenUntil(formatCloseTime(closes));
    }
    final nextOpen = pharmacy.hours?.nextOpeningFrom(now);
    return l10n.pharmacyOpensAt(
      formatMinutesOfDay(nextOpen ?? pharmacy.opensAtMinutes),
    );
  }

  /// Mirrors the ranking reliability score as a user-facing percent:
  /// a disputed record = 25, stale reports = 0, no history = neutral 50,
  /// pharmacist-confirmed = 100.
  int _reliabilityPercent() {
    final update = ranked.update;
    if (ranked.needsCheck) {
      return (RankingConfig.disputedReliability * 100).round();
    }
    if (update == null) {
      return (RankingConfig.neutralReliability * 100).round();
    }
    if (ranked.unconfirmed) {
      return 0;
    }
    return update.confirmedByPharmacist ? 100 : 50;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    final l10n = AppLocalizations.of(context);
    final update = ranked.update;
    final outline = theme.colorScheme.outline;

    return Semantics(
      container: true,
      button: onTap != null,
      child: MergeSemantics(
        child: Material(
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _pharmacy.name,
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          _pharmacy.address,
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: outline),
                        ),
                      ],
                    ),
                  ),
                  if (update != null) ...[
                    const SizedBox(width: AppSpacing.sm),
                    StockStatusBadge(
                      status: update.status,
                      unconfirmed: ranked.unconfirmed,
                      needsCheck: ranked.needsCheck,
                      compact: true,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.lg,
                runSpacing: AppSpacing.sm,
                children: [
                  _MetaRow(
                    icon: Icons.place_outlined,
                    label: formatDistance(_pharmacy.kmFrom(anchor)),
                  ),
                  _MetaRow(
                    icon: Icons.schedule_outlined,
                    label: _openingLabel(l10n),
                  ),
                  _MetaRow(
                    icon: Icons.shield_outlined,
                    label: l10n.pharmacyReliability(_reliabilityPercent()),
                  ),
                ],
              ),
              if (update != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.pharmacyLastUpdated(
                    formatRelativeTime(update.reportedAt, l10n),
                  ),
                  style:
                      theme.textTheme.labelSmall?.copyWith(color: outline),
                ),
              ],
            ],
          ),
        ),
      ),
        ),
      ),
    );
  }
}

/// A small icon + label line used for the tile meta chips.
class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
            Icon(icon, size: AppSizes.iconSm, color: theme.colorScheme.outline),
        const SizedBox(width: AppSpacing.xs),
        Text(
          label,
          style: theme.textTheme.labelMedium
              ?.copyWith(color: theme.colorScheme.outline),
        ),
      ],
    );
  }
}