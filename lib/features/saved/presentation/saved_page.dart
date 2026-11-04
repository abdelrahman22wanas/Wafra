import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error_messages.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/data/catalog_providers.dart';
import '../application/saved_providers.dart';

/// Saved screen: medicines and pharmacies the patient bookmarked, split into
/// two segments. Everything is stored on this device only.
class SavedPage extends ConsumerStatefulWidget {
  const SavedPage({super.key});

  @override
  ConsumerState<SavedPage> createState() => _SavedPageState();
}

class _SavedPageState extends ConsumerState<SavedPage> {
  int _segment = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.savedTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.xl,
              AppSpacing.sm,
            ),
            child: SegmentedButton<int>(
              segments: [
                ButtonSegment(
                  value: 0,
                  label: Text(l10n.savedSegmentMedicines),
                  icon: const Icon(Icons.medication_outlined),
                ),
                ButtonSegment(
                  value: 1,
                  label: Text(l10n.savedSegmentPharmacies),
                  icon: const Icon(Icons.local_pharmacy_outlined),
                ),
              ],
              selected: {_segment},
              onSelectionChanged: (value) =>
                  setState(() => _segment = value.first),
            ),
          ),
          Expanded(
            child: _segment == 0
                ? const _SavedMedicines()
                : const _SavedPharmacies(),
          ),
        ],
      ),
    );
  }
}

class _SavedMedicines extends ConsumerWidget {
  const _SavedMedicines();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final medicines = ref.watch(savedMedicinesProvider);

    return medicines.when(
      data: (list) {
        if (list.isEmpty) {
          return EmptyState(
            icon: Icons.favorite_border_rounded,
            title: l10n.savedEmptyMedicines,
            message: l10n.savedEmptyHint,
          );
        }
        return ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.xl,
            AppSpacing.sm,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          children: [
            for (final medicine in list) ...[

              MedicineTile(
                medicine: medicine,
                inStockCount:
                    ref
                        .watch(rankedPharmaciesProvider(medicine.id))
                        .value
                        ?.length ??
                    0,
                saved: true,
                onTap: () => context.push('/medicine/${medicine.id}'),
                onToggleSaved: () => ref
                    .read(savedProvider.notifier)
                    .toggleMedicine(medicine.id),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ],
        );
      },
      loading: () => const AppLoader(),
      error: (error, stack) => ErrorView(
        message: describeError(error, l10n),
        onRetry: () => ref.invalidate(savedMedicinesProvider),
      ),
    );
  }
}

class _SavedPharmacies extends ConsumerWidget {
  const _SavedPharmacies();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final pharmacies = ref.watch(savedPharmaciesProvider);
    final anchor = ref.watch(userLocationProvider);

    return pharmacies.when(
      data: (list) {
        if (list.isEmpty) {
          return EmptyState(
            icon: Icons.favorite_border_rounded,
            title: l10n.savedEmptyPharmacies,
            message: l10n.savedEmptyHint,
          );
        }
        return ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.xl,
            AppSpacing.sm,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          children: [
            for (final pharmacy in list) ...[
              PharmacyCard(
                pharmacy: pharmacy,
                anchor: anchor,
                saved: true,
                onToggleSaved: () =>
                    ref.read(savedProvider.notifier).togglePharmacy(pharmacy.id),
                onTap: () => context.push('/pharmacy/${pharmacy.id}'),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ],
        );
      },
      loading: () => const AppLoader(),
      error: (error, stack) => ErrorView(
        message: describeError(error, l10n),
        onRetry: () => ref.invalidate(savedPharmaciesProvider),
      ),
    );
  }
}
