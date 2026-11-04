import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error_messages.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/bidi.dart';
import '../../../core/utils/relative_time.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/alerts_providers.dart';
import '../domain/restock_alert.dart';
import 'follow_sheet.dart';

/// Alerts tab: explained notification permission, the medicines the patient
/// follows (edit / remove with undo) and the feed of alerts that already fired.
class AlertsPage extends ConsumerStatefulWidget {
  const AlertsPage({super.key});

  @override
  ConsumerState<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends ConsumerState<AlertsPage> {
  bool _permissionDismissed = false;
  bool _permissionDenied = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(alertEventsProvider.notifier).markAllSeen();
      }
    });
  }

  Future<void> _requestPermission() async {
    await ref.read(notificationPermissionProvider.notifier).request();
    final granted =
        ref.read(notificationPermissionProvider).value ==
        NotificationPermission.granted;
    if (!granted && mounted) {
      setState(() => _permissionDenied = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final subscriptions = ref.watch(alertSubscriptionsProvider);
    final permission = ref.watch(notificationPermissionProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navAlerts),
        actions: [
          IconButton(
            tooltip: l10n.savedTitle,
            icon: const Icon(Icons.bookmark_border_rounded),
            onPressed: () => context.push('/saved'),
          ),
        ],
      ),
      body: subscriptions.when(
        data: (subs) => ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.xl,
            AppSpacing.lg,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          children: [
            if (permission.value != NotificationPermission.granted &&
                !_permissionDismissed) ...[
              PermissionExplainer(
                denied: _permissionDenied,
                onAllow: _requestPermission,
                onNotNow: () => setState(() => _permissionDismissed = true),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            Text(
              l10n.alertsMockLimitation,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            SectionHeader(title: l10n.alertsFollowingTitle),
            const SizedBox(height: AppSpacing.sm),
            if (subs.isEmpty)
              EmptyState(
                icon: Icons.notifications_none_rounded,
                title: l10n.alertsEmptyTitle,
                message: l10n.alertsEmptyBody,
                action: FilledButton(
                  onPressed: () => context.go('/search'),
                  child: Text(l10n.alertsFindMedicine),
                ),
              )
            else
              for (final subscription in subs) ...[
                _SubscriptionTile(subscription: subscription),
                const SizedBox(height: AppSpacing.sm),
              ],
            const SizedBox(height: AppSpacing.lg),
            _RecentAlertsSection(events: ref.watch(alertEventsProvider).value),
          ],
        ),
        loading: () => const AppLoader(),
        error: (error, stack) => ErrorView(
          message: describeError(error, l10n),
          onRetry: () => ref.invalidate(alertSubscriptionsProvider),
        ),
      ),
    );
  }
}

class _SubscriptionTile extends ConsumerWidget {
  const _SubscriptionTile({required this.subscription});

  final RestockAlertSubscription subscription;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.semanticColors;

    return Container(
      decoration: BoxDecoration(
        color: colors.cardSurface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.hairline),
      ),
      child: ListTile(
        title: DrugName(subscription.medicineName),
        subtitle: Text(
          l10n.alertsRadiusSummary(
            subscription.radiusKm == subscription.radiusKm.roundToDouble()
                ? subscription.radiusKm.toInt().toString()
                : subscription.radiusKm.toString(),
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: l10n.alertsEdit,
              icon: const Icon(Icons.tune_rounded),
              onPressed: () => FollowSheet.show(
                context,
                medicineId: subscription.medicineId,
                medicineName: subscription.medicineName,
              ),
            ),
            IconButton(
              tooltip: l10n.alertsDelete,
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () async {
                await ref
                    .read(alertSubscriptionsProvider.notifier)
                    .unfollow(subscription.medicineId);
                if (!context.mounted) {
                  return;
                }
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      content: Text(
                        l10n.alertsRemoved(
                          isolateLtr(subscription.medicineName),
                        ),
                      ),
                      action: SnackBarAction(
                        label: l10n.commonUndo,
                        onPressed: () => ref
                            .read(alertSubscriptionsProvider.notifier)
                            .follow(
                              medicineId: subscription.medicineId,
                              medicineName: subscription.medicineName,
                              radiusKm: subscription.radiusKm,
                            ),
                      ),
                    ),
                  );
              },
              color: theme.colorScheme.outline,
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentAlertsSection extends ConsumerWidget {
  const _RecentAlertsSection({required this.events});

  final List<AlertEvent>? events;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    final list = events ?? const <AlertEvent>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: SectionHeader(title: l10n.alertsRecentTitle)),
            if (list.isNotEmpty)
              TextButton(
                onPressed: () =>
                    ref.read(alertEventsProvider.notifier).clear(),
                child: Text(l10n.alertsClearRecent),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        if (list.isEmpty)
          Text(
            l10n.alertsRecentEmpty,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.outline,
            ),
          )
        else
          Column(
            children: [
              for (final event in list)
                Container(
                  margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                  padding: AppSpacing.card,
                  decoration: BoxDecoration(
                    color: colors.cardSurface,
                    borderRadius: AppRadius.lgAll,
                    border: Border.all(color: colors.hairline),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.notifications_active_rounded,
                        color: colors.statusIn,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.alertsAlert(
                                isolateLtr(event.medicineName),
                                event.pharmacyName,
                              ),
                              style: theme.textTheme.bodyMedium,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              relativeTimeFor(context, event.firedAt),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.outline,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              if (kDebugMode) ...[
                const SizedBox(height: AppSpacing.sm),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: () =>
                        ref.read(alertMonitorProvider).evaluate(),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(l10n.alertsDevRecheck),
                  ),
                ),
              ],
            ],
          ),
      ],
    );
  }
}
