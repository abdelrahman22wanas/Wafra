import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error_messages.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/data/catalog_providers.dart';
import '../../../shared/models/medicine.dart';

/// Home tab: brand header, a search field leading to the full search tab,
/// recent searches and common medications.
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.xl,
                AppSpacing.lg,
                AppSpacing.xl,
                AppSpacing.lg,
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 40,
                    height: 40,
                    child: SvgPicture.asset('assets/logo/wafra_mark.svg'),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.appTitle,
                          style: theme.textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          l10n.appTagline,
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: theme.colorScheme.outline),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: Row(
                children: [
                  Expanded(
                    child: _HomeSearchField(
                      hintText: l10n.searchHint,
                      onTap: () => context.go('/search'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  IconButton(
                    tooltip: l10n.searchBarcodeTooltip,
                    onPressed: () => context.push('/scan'),
                    icon: const Icon(Icons.qr_code_scanner_rounded),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Expanded(
              child: _HomeBody(),
            ),
          ],
        ),
      ),
    );
  }
}

/// Read-only view of the search field; tapping sends the user to the search
/// tab with the keyboard focused on the real field.
class _HomeSearchField extends StatelessWidget {
  const _HomeSearchField({required this.hintText, required this.onTap});

  final String hintText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.lgAll,
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.lgAll,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              const Icon(Icons.search_rounded),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  hintText,
                  style: theme.textTheme.bodyLarge
                      ?.copyWith(color: theme.colorScheme.outline),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Recents, common medications and the safety note.
class _HomeBody extends ConsumerWidget {
  const _HomeBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final recents = ref.watch(recentSearchesProvider);
    final medicines = ref.watch(commonMedicinesProvider);

    void openMedicine(Medicine medicine) {
      unawaited(
        ref.read(recentSearchesProvider.notifier).addSearch(medicine.name),
      );
      context.push('/medicine/${medicine.id}');
    }

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.xl,
        0,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      children: [
        SectionHeader(
          title: l10n.searchRecent,
          actionLabel: l10n.searchClearRecent,
          onAction: () {
            unawaited(
              ref.read(recentSearchesProvider.notifier).clearSearches(),
            );
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        recents.when(
          loading: () => const SizedBox.shrink(),
          error: (error, _) => ErrorView(
            message: describeError(error, l10n),
            onRetry: () => ref.invalidate(recentSearchesProvider),
          ),
          data: (items) {
            if (items.isEmpty) {
              return Text(
                l10n.searchNoRecent,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.outline),
              );
            }
            return Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final item in items)
                  ActionChip(
                    avatar: const Icon(Icons.history_rounded, size: 18),
                    label: Text(item),
                    onPressed: () {
                      unawaited(
                        ref
                            .read(recentSearchesProvider.notifier)
                            .addSearch(item),
                      );
                      context.push('/search');
                    },
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.xl),
        SectionHeader(title: l10n.homeCommonMedicines),
        const SizedBox(height: AppSpacing.sm),
        medicines.when(
          loading: () => const AppLoader(),
          error: (error, _) => ErrorView(
            message: describeError(error, l10n),
            onRetry: () => ref.invalidate(commonMedicinesProvider),
          ),
          data: (list) {
            return Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final medicine in list)
                  ActionChip(
                    avatar: const Icon(Icons.medication_outlined, size: 18),
                    label: DrugName(medicine.name),
                    onPressed: () => openMedicine(medicine),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.xl),
        _HomeSafetyNote(),
      ],
    );
  }
}

class _HomeSafetyNote extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    final l10n = AppLocalizations.of(context);

    return Container(
      padding: AppSpacing.card,
      decoration: BoxDecoration(
        color: colors.infoBg,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.infoText.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 20, color: colors.infoText),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              l10n.homeSafetyHint,
              style: theme.textTheme.bodySmall?.copyWith(color: colors.infoText),
            ),
          ),
        ],
      ),
    );
  }
}