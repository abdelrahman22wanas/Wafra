import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error_messages.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../../../features/saved/application/saved_providers.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/data/catalog_providers.dart';

/// Pharmacies tab: the phase-1 pharmacy list around the mock city centre, each
/// showing live opening state, distance and call / maps actions.
class PharmaciesPage extends ConsumerWidget {
  const PharmaciesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final pharmacies = ref.watch(allPharmaciesProvider);
    final anchor = ref.watch(userLocationProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.pharmaciesTitle)),
      body: pharmacies.when(
        data: (list) {
          if (list.isEmpty) {
            return EmptyState(
              icon: Icons.local_pharmacy_outlined,
              title: l10n.pharmaciesTitle,
              message: l10n.comingSoonBody,
            );
          }
          return ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.xl,
              AppSpacing.xl,
            ),
            children: [
              SectionHeader(title: l10n.pharmaciesNearby),
              const SizedBox(height: AppSpacing.sm),
              for (final pharmacy in list) ...[
                PharmacyCard(
                  pharmacy: pharmacy,
                  anchor: anchor,
                  onTap: () => context.push('/pharmacy/${pharmacy.id}'),
                  saved: ref.watch(isPharmacySavedProvider(pharmacy.id)),
                  onToggleSaved: () => ref
                      .read(savedProvider.notifier)
                      .togglePharmacy(pharmacy.id),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            ],
          );
        },
        loading: () => const AppLoader(),
        error: (error, stack) => ErrorView(
          message: describeError(error, l10n),
          onRetry: () => ref.invalidate(allPharmaciesProvider),
        ),
      ),
    );
  }
}
