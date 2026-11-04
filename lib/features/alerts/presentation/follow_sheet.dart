import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/drug_name.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/alerts_providers.dart';
import '../domain/restock_alert.dart';

/// Bottom sheet for following a medicine and choosing the alert radius.
class FollowSheet extends ConsumerStatefulWidget {
  const FollowSheet({
    super.key,
    required this.medicineId,
    required this.medicineName,
  });

  final String medicineId;
  final String medicineName;

  static Future<void> show(
    BuildContext context, {
    required String medicineId,
    required String medicineName,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) =>
          FollowSheet(medicineId: medicineId, medicineName: medicineName),
    );
  }

  @override
  ConsumerState<FollowSheet> createState() => _FollowSheetState();
}

class _FollowSheetState extends ConsumerState<FollowSheet> {
  late double _radiusKm;

  @override
  void initState() {
    super.initState();
    _radiusKm =
        ref
            .read(alertSubscriptionForProvider(widget.medicineId))
            ?.radiusKm ??
        kDefaultAlertRadiusKm;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final following = ref.watch(
      isFollowingAlertProvider(widget.medicineId),
    );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.xl,
          0,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DrugName(
              widget.medicineName,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.alertsSheetBody,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.alertsRadiusLabel,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final km in kAlertRadiusOptionsKm)
                  ChoiceChip(
                    label: Text(l10n.alertsRadiusKm(_formatKm(km))),
                    selected: _radiusKm == km,
                    onSelected: (_) => setState(() => _radiusKm = km),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.alertsMockLimitation,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                FilledButton(
                  onPressed: _onFollow,
                  child: Text(
                    following ? l10n.alertsUpdate : l10n.alertsFollow,
                  ),
                ),
                if (following) ...[
                  const SizedBox(width: AppSpacing.sm),
                  OutlinedButton(
                    onPressed: _onUnfollow,
                    child: Text(l10n.alertsUnfollow),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onFollow() async {
    final notifier = ref.read(alertSubscriptionsProvider.notifier);
    final following = ref.read(isFollowingAlertProvider(widget.medicineId));
    if (following) {
      await notifier.updateRadius(widget.medicineId, _radiusKm);
    } else {
      await notifier.follow(
        medicineId: widget.medicineId,
        medicineName: widget.medicineName,
        radiusKm: _radiusKm,
      );
    }
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _onUnfollow() async {
    await ref
        .read(alertSubscriptionsProvider.notifier)
        .unfollow(widget.medicineId);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  String _formatKm(double km) => km == km.roundToDouble()
      ? km.toInt().toString()
      : km.toString();
}
