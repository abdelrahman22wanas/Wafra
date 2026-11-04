import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error_messages.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/bidi.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/models/enums_l10n.dart';
import '../../../shared/models/medicine.dart';
import '../application/barcode_providers.dart';

/// Links [barcode] to a medicine on this device: search the catalog, pick a
/// medicine, then confirm it matches the box. This is a personal, unverified
/// shortcut — it never changes alternatives, ranking or stock.
class BarcodeLinkPage extends ConsumerStatefulWidget {
  const BarcodeLinkPage({super.key, required this.barcode});

  final String barcode;

  @override
  ConsumerState<BarcodeLinkPage> createState() => _BarcodeLinkPageState();
}

class _BarcodeLinkPageState extends ConsumerState<BarcodeLinkPage> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';
  Medicine? _selected;
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final medicine = _selected;
    if (medicine == null || _saving) return;
    setState(() => _saving = true);
    final l10n = AppLocalizations.of(context);
    await ref
        .read(barcodeLinksProvider.notifier)
        .link(barcode: widget.barcode, productId: medicine.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.barcodeLinkSaved(isolateLtr(medicine.name))),
        ),
      );
    context.pushReplacement('/medicine/${medicine.id}?linked=1');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.barcodeLinkTitle)),
      body: _selected == null
          ? _SearchStep(
              controller: _controller,
              query: _query,
              onChanged: (value) => setState(() => _query = value),
              onSelected: (medicine) => setState(() => _selected = medicine),
            )
          : _ConfirmStep(
              barcode: widget.barcode,
              medicine: _selected!,
              saving: _saving,
              onChange: () => setState(() => _selected = null),
              onSave: _save,
            ),
    );
  }
}

class _SearchStep extends ConsumerWidget {
  const _SearchStep({
    required this.controller,
    required this.query,
    required this.onChanged,
    required this.onSelected,
  });

  final TextEditingController controller;
  final String query;
  final ValueChanged<String> onChanged;
  final ValueChanged<Medicine> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final results = ref.watch(barcodeLinkSearchProvider(query));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.xl,
            AppSpacing.lg,
            AppSpacing.xl,
            AppSpacing.sm,
          ),
          child: AppSearchField(
            controller: controller,
            hintText: l10n.barcodeLinkSearchHint,
            onChanged: onChanged,
          ),
        ),
        Expanded(
          child: query.trim().isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xxl),
                    child: Text(
                      l10n.barcodeLinkSearchHint,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.outline,
                      ),
                    ),
                  ),
                )
              : results.when(
                  data: (list) {
                    if (list.isEmpty) {
                      return EmptyState(
                        icon: Icons.search_off_rounded,
                        title: l10n.searchNoResults,
                        message: l10n.searchNoResultsHint,
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        AppSpacing.xl,
                        0,
                        AppSpacing.xl,
                        AppSpacing.xl,
                      ),
                      itemCount: list.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) => _MedicineRow(
                        medicine: list[index],
                        onTap: () => onSelected(list[index]),
                      ),
                    );
                  },
                  loading: () => const AppLoader(),
                  error: (error, _) => ErrorView(
                    message: describeError(error, l10n),
                    onRetry: () => ref.invalidate(barcodeLinkSearchProvider(query)),
                  ),
                ),
        ),
      ],
    );
  }
}

class _MedicineRow extends StatelessWidget {
  const _MedicineRow({required this.medicine, required this.onTap});

  final Medicine medicine;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    final l10n = AppLocalizations.of(context);
    final summary = _summary(medicine, l10n);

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
              DrugName(
                medicine.name,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              if (summary != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  summary,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.outline),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ConfirmStep extends ConsumerWidget {
  const _ConfirmStep({
    required this.barcode,
    required this.medicine,
    required this.saving,
    required this.onChange,
    required this.onSave,
  });

  final String barcode;
  final Medicine medicine;
  final bool saving;
  final VoidCallback onChange;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    final previous = ref.watch(linkedMedicineProvider(barcode)).value;
    final replaces = previous != null && previous.id != medicine.id;

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      children: [
        _ProductCard(medicine: medicine),
        const SizedBox(height: AppSpacing.lg),
        Container(
          padding: AppSpacing.card,
          decoration: BoxDecoration(
            color: colors.infoBg,
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: colors.infoText.withValues(alpha: 0.3)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline_rounded, size: 20, color: colors.infoText),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.barcodeConfirmNotice,
                      style: theme.textTheme.bodyMedium,
                    ),
                    if (replaces) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        l10n.barcodeLinkReplaces(previous.name),
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: colors.infoText),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        FilledButton.icon(
          onPressed: saving ? null : onSave,
          icon: const Icon(Icons.link_rounded),
          label: Text(l10n.barcodeSaveLink),
        ),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton(
          onPressed: saving ? null : onChange,
          child: Text(l10n.barcodeLinkChange),
        ),
      ],
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.medicine});

  final Medicine medicine;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    final l10n = AppLocalizations.of(context);

    return Container(
      padding: AppSpacing.card,
      decoration: BoxDecoration(
        color: colors.cardSurface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DrugName(
            medicine.name,
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (medicine.activeIngredients.isNotEmpty)
            InfoRow(
              label: l10n.medicineActiveIngredient,
              value: medicine.activeIngredients
                  .map((ingredient) => ingredient.name)
                  .join(', '),
            ),
          if (medicine.strengths.isNotEmpty)
            InfoRow(
              label: l10n.medicineStrength,
              value: medicine.strengths.join(', '),
            ),
          if (medicine.forms.isNotEmpty)
            InfoRow(
              label: l10n.medicineForm,
              value: medicine.forms.map((form) => form.label(l10n)).join(', '),
            ),
          if (medicine.packSize != null)
            InfoRow(
              label: l10n.barcodePackSize,
              value: '${medicine.packSize}',
            ),
        ],
      ),
    );
  }
}

String? _summary(Medicine medicine, AppLocalizations l10n) {
  final parts = <String>[
    if (medicine.strengths.isNotEmpty) medicine.strengths.first,
    if (medicine.forms.isNotEmpty) medicine.forms.first.label(l10n),
    if (medicine.packSize != null) '${medicine.packSize}',
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}
