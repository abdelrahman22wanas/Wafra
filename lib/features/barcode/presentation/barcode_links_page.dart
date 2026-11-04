import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error_messages.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/barcode_providers.dart';

/// Lists the barcode → medicine links saved on this device and lets the user
/// remove them. Links are personal and unverified.
class BarcodeLinksPage extends ConsumerWidget {
  const BarcodeLinksPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final links = ref.watch(barcodeLinksListProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.barcodeLinksTitle)),
      body: links.when(
        data: (list) {
          if (list.isEmpty) {
            return EmptyState(
              icon: Icons.qr_code_scanner_rounded,
              title: l10n.barcodeLinksEmpty,
              message: l10n.barcodeLinksEmptyHint,
            );
          }
          return ListView.separated(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.xl,
              AppSpacing.xl,
            ),
            itemCount: list.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              if (index == 0) {
                return const _PersonalNote();
              }
              final entry = list[index - 1];
              return _LinkRow(
                medicineName: entry.medicine.name,
                barcode: entry.link.barcode,
                onTap: () =>
                    context.push('/medicine/${entry.medicine.id}?linked=1'),
                onRemove: () async {
                  await ref
                      .read(barcodeLinksProvider.notifier)
                      .unlink(entry.link.barcode);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(content: Text(l10n.barcodeLinkRemoved)),
                    );
                },
              );
            },
          );
        },
        loading: () => const AppLoader(),
        error: (error, _) => ErrorView(
          message: describeError(error, l10n),
          onRetry: () => ref.invalidate(barcodeLinksListProvider),
        ),
      ),
    );
  }
}

class _PersonalNote extends StatelessWidget {
  const _PersonalNote();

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
              l10n.barcodePersonalNote,
              style: theme.textTheme.bodySmall?.copyWith(color: colors.infoText),
            ),
          ),
        ],
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.medicineName,
    required this.barcode,
    required this.onTap,
    required this.onRemove,
  });

  final String medicineName;
  final String barcode;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    final l10n = AppLocalizations.of(context);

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
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.sm,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              Icon(Icons.qr_code_2_rounded, color: theme.colorScheme.primary),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DrugName(
                      medicineName,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      barcode,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: theme.colorScheme.outline),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.barcodeLinkRemove,
                onPressed: onRemove,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
