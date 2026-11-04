import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../l10n/generated/app_localizations.dart';

/// What the user chose on the "barcode not recognised" sheet.
enum BarcodeUnknownAction { search, link }

/// Bottom sheet shown when a scanned barcode has no link on this device.
/// Wafra never guesses a medicine from a barcode.
class BarcodeUnknownSheet extends StatelessWidget {
  const BarcodeUnknownSheet({super.key, required this.barcode});

  final String barcode;

  static Future<BarcodeUnknownAction?> show(
    BuildContext context, {
    required String barcode,
  }) {
    return showModalBottomSheet<BarcodeUnknownAction>(
      context: context,
      showDragHandle: true,
      builder: (_) => BarcodeUnknownSheet(barcode: barcode),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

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
            Row(
              children: [
                Icon(
                  Icons.qr_code_scanner_rounded,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.barcodeUnknownTitle,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(l10n.barcodeUnknownBody, style: theme.textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(
              barcode,
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                icon: const Icon(Icons.search_rounded),
                label: Text(l10n.barcodeSearchByName),
                onPressed: () =>
                    Navigator.pop(context, BarcodeUnknownAction.search),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.link_rounded),
                label: Text(l10n.barcodeLinkAction),
                onPressed: () =>
                    Navigator.pop(context, BarcodeUnknownAction.link),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
