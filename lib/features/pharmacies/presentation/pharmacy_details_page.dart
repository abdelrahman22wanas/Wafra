import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/constants.dart';
import '../../../core/error/app_error_messages.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/geo_utils.dart';
import '../../../core/utils/relative_time.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/data/catalog_providers.dart';
import '../../../shared/domain/ranking.dart';
import '../../../shared/domain/stock_types.dart';
import '../../../shared/models/enums.dart';
import '../../../shared/models/medicine.dart';
import '../../../shared/models/stock_dispute.dart';
import '../../../shared/models/stock_update.dart';

/// One pharmacy: its details, actions, and a lookup to see or correct the stock
/// reported for any medicine here ("Report wrong stock").
class PharmacyDetailsPage extends ConsumerStatefulWidget {
  const PharmacyDetailsPage({super.key, required this.pharmacyId});

  final String pharmacyId;

  @override
  ConsumerState<PharmacyDetailsPage> createState() =>
      _PharmacyDetailsPageState();
}

class _PharmacyDetailsPageState extends ConsumerState<PharmacyDetailsPage> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  String _query = '';

  void _onTextChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) {
        setState(() => _query = value);
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final pharmacyAsync = ref.watch(pharmacyByIdProvider(widget.pharmacyId));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.pharmacyDetailsTitle)),
      body: pharmacyAsync.when(
        loading: () => const AppLoader(),
        error: (error, _) => ErrorView(
          message: describeError(error, l10n),
          onRetry: () =>
              ref.invalidate(pharmacyByIdProvider(widget.pharmacyId)),
        ),
        data: (pharmacy) {
          if (pharmacy == null) {
            return EmptyState(
              icon: Icons.local_pharmacy_outlined,
              title: l10n.errorNotFound,
            );
          }
          return _PharmacyBody(
            pharmacy: pharmacy,
            controller: _controller,
            query: _query,
            onTextChanged: _onTextChanged,
          );
        },
      ),
    );
  }
}

/// The [PharmacyDetailsPage] body once the pharmacy has loaded.
class _PharmacyBody extends ConsumerWidget {
  const _PharmacyBody({
    required this.pharmacy,
    required this.controller,
    required this.query,
    required this.onTextChanged,
  });

  final Pharmacy pharmacy;
  final TextEditingController controller;
  final String query;
  final ValueChanged<String> onTextChanged;

  Future<void> _report(BuildContext context, Medicine medicine) async {
    await ReportSheet.show(
      context,
      medicineId: medicine.id,
      medicineName: medicine.name,
      pharmacyId: pharmacy.id,
      pharmacyName: pharmacy.name,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final anchor = ref.watch(userLocationProvider);
    final trimmed = query.trim();
    final results = trimmed.isEmpty
        ? null
        : ref.watch(
            pharmacyMedicinesProvider((
              pharmacyId: pharmacy.id,
              query: trimmed,
            )),
          );

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xxl,
      ),
      children: [
        _PharmacyHeader(pharmacy: pharmacy, anchor: anchor),
        const SizedBox(height: AppSpacing.xl),
        _InStockHereSection(pharmacy: pharmacy),
        const SizedBox(height: AppSpacing.xl),
        SectionHeader(title: l10n.pharmacyFindMedicineHere),
        const SizedBox(height: AppSpacing.sm),
        AppSearchField(
          controller: controller,
          hintText: l10n.pharmacyFindMedicineHint,
          onChanged: onTextChanged,
        ),
        const SizedBox(height: AppSpacing.md),
        if (results == null)
          Text(
            l10n.pharmacyFindMedicinePrompt,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: Theme.of(context).colorScheme.outline),
          )
        else
          results.when(
            loading: () => const AppLoader(),
            error: (error, _) => ErrorView(
              message: describeError(error, l10n),
              onRetry: () => ref.invalidate(
                pharmacyMedicinesProvider((
                  pharmacyId: pharmacy.id,
                  query: trimmed,
                )),
              ),
            ),
            data: (list) {
              if (list.isEmpty) {
                return EmptyState(
                  icon: Icons.search_off_rounded,
                  title: l10n.pharmacyNoMedicinesFound,
                );
              }
              return Column(
                children: [
                  for (final entry in list)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: _MedicineRow(
                        medicine: entry.medicine,
                        update: entry.update,
                        dispute: entry.dispute,
                        onOpen: () =>
                            context.push('/medicine/${entry.medicine.id}'),
                        onReport: () => _report(context, entry.medicine),
                      ),
                    ),
                ],
              );
            },
          ),
        const SizedBox(height: AppSpacing.xl),
        const MedicalNoticeBanner(),
      ],
    );
  }
}

/// Header with the pharmacy's facts and the Call / Directions actions.
class _PharmacyHeader extends StatelessWidget {
  const _PharmacyHeader({required this.pharmacy, required this.anchor});

  final Pharmacy pharmacy;
  final GeoPoint anchor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();
    final open = pharmacy.isOpenAt(now);

    final String hoursLabel = openStatusLabel(pharmacy, now, l10n);

    return Material(
      color: colors.cardSurface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.lgAll,
        side: BorderSide(color: colors.hairline),
      ),
      child: Padding(
        padding: AppSpacing.card,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              pharmacy.name,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              pharmacy.address,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Icon(
                  Icons.near_me_rounded,
                  size: 16,
                  color: theme.colorScheme.outline,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  l10n.commonKm(formatDistance(pharmacy.kmFrom(anchor))),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.outline,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Icon(
                  Icons.schedule_rounded,
                  size: 16,
                  color: open ? colors.statusIn : theme.colorScheme.error,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  hoursLabel,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: open ? colors.statusIn : theme.colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const Divider(height: AppSpacing.xl),
            Row(
              children: [
                _HeaderAction(
                  icon: Icons.phone_rounded,
                  label: l10n.commonCall,
                  onTap: () {
                    final phone = pharmacy.phone.replaceAll(
                      RegExp(r'[^0-9+]'),
                      '',
                    );
                    unawaited(launchUrl(Uri.parse('tel:$phone')));
                  },
                ),
                const SizedBox(width: AppSpacing.md),
                _HeaderAction(
                  icon: Icons.navigation_rounded,
                  label: l10n.commonDirections,
                  onTap: () {
                    unawaited(
                      launchUrl(
                        Uri.parse(
                          'https://www.google.com/maps/search/?api=1'
                          '&query=${pharmacy.geo.latitude},${pharmacy.geo.longitude}',
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

/// "In stock here": confirmed items first (newest first), then a separate
/// "Needs check" group of disputed records. Not just a search field.
class _InStockHereSection extends ConsumerWidget {
  const _InStockHereSection({required this.pharmacy});

  final Pharmacy pharmacy;

  Future<void> _report(BuildContext context, Medicine medicine) async {
    await ReportSheet.show(
      context,
      medicineId: medicine.id,
      medicineName: medicine.name,
      pharmacyId: pharmacy.id,
      pharmacyName: pharmacy.name,
    );
  }

  Widget _row(BuildContext context, PharmacyMedicine entry) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: _MedicineRow(
        medicine: entry.medicine,
        update: entry.update,
        dispute: entry.dispute,
        onOpen: () => context.push('/medicine/${entry.medicine.id}'),
        onReport: () => _report(context, entry.medicine),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final listing = ref.watch(pharmacyInStockProvider(pharmacy.id));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: l10n.pharmacyInStockHere),
        const SizedBox(height: AppSpacing.sm),
        listing.when(
          loading: () => const AppLoader(),
          error: (error, _) => ErrorView(
            message: describeError(error, l10n),
            onRetry: () =>
                ref.invalidate(pharmacyInStockProvider(pharmacy.id)),
          ),
          data: (data) {
            if (data.isEmpty) {
              return Text(
                l10n.pharmacyInStockHereEmpty,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.outline,
                ),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final entry in data.inStock) _row(context, entry),
                if (data.needsCheck.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  SectionHeader(title: l10n.sectionNeedsCheckReports),
                  Text(
                    l10n.sectionNeedsCheckHint,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  for (final entry in data.needsCheck) _row(context, entry),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

/// One medicine row: name, current status at this pharmacy and a report action.
class _MedicineRow extends StatelessWidget {
  const _MedicineRow({
    required this.medicine,
    required this.update,
    required this.onOpen,
    required this.onReport,
    this.dispute,
  });

  final Medicine medicine;
  final PharmacyStockUpdate? update;
  final PharmacyDispute? dispute;
  final VoidCallback onOpen;
  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    final l10n = AppLocalizations.of(context);
    final report = update;
    final needsCheck = hasActiveDispute(dispute, DateTime.now());

    return Material(
      color: colors.cardSurface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.lgAll,
        side: BorderSide(color: colors.hairline),
      ),
      child: InkWell(
        onTap: onOpen,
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DrugName(
                      medicine.name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    if (report == null && !needsCheck)
                      Text(
                        l10n.searchNoReport,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.outline,
                        ),
                      )
                    else
                      Row(
                        children: [
                          StockStatusBadge(
                            status: report?.status ?? StockStatus.out,
                            unconfirmed: report != null &&
                                isUnconfirmed(report.reportedAt),
                            needsCheck: needsCheck,
                            compact: true,
                          ),
                          if (report != null) ...[
                            const SizedBox(width: AppSpacing.sm),
                            Flexible(
                              child: FreshnessLabel(
                                confirmedAt: report.reportedAt,
                                compact: true,
                              ),
                            ),
                          ],
                        ],
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              IconButton(
                tooltip: l10n.pharmacyReportWrongStock,
                icon: const Icon(Icons.report_gmailerrorred_rounded),
                onPressed: onReport,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
