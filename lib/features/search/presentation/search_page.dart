import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/error/app_error_messages.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/data/catalog_providers.dart';
import '../../../shared/models/enums_l10n.dart';
import '../../../shared/models/medicine.dart';

/// Holds the search box state (text + active filters) for the search tab.
class SearchQueryController extends Notifier<SearchQuery> {
  @override
  SearchQuery build() => const SearchQuery();

  void setQuery(SearchQuery query) => state = query;
}

final searchPageQueryProvider =
    NotifierProvider<SearchQueryController, SearchQuery>(
      SearchQueryController.new,
    );

/// The live search experience: type (debounced) to get suggestions with the
/// matched brand highlighted, apply availability / "open now" filters, fall
/// back to an active-ingredient search, and open any medicine's details.
class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;

  SearchQuery get _query => ref.read(searchPageQueryProvider);

  void _setQuery(SearchQuery query) {
    ref.read(searchPageQueryProvider.notifier).setQuery(query);
  }

  void _onTextChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      _setQuery(_query.copyWith(query: value));
    });
  }

  void _onSubmitted(String value) {
    _debounce?.cancel();
    _setQuery(_query.copyWith(query: value));
    unawaited(ref.read(recentSearchesProvider.notifier).addSearch(value));
  }

  void _onRecentTap(String recent) {
    _controller.text = recent;
    _controller.selection = TextSelection.collapsed(offset: recent.length);
    _setQuery(_query.copyWith(query: recent));
    unawaited(ref.read(recentSearchesProvider.notifier).addSearch(recent));
  }

  void _openMedicine(Medicine medicine) {
    unawaited(ref.read(recentSearchesProvider.notifier).addSearch(medicine.name));
    _setQuery(_query.copyWith(query: medicine.name));
    context.push('/medicine/${medicine.id}');
  }

  void _toggleInStock(bool selected) {
    _setQuery(_query.copyWith(inStockOnly: selected));
  }

  void _toggleOpenNow(bool selected) {
    _setQuery(_query.copyWith(openNowOnly: selected));
  }

  void _toggleIngredientOnly(bool selected) {
    _setQuery(_query.copyWith(ingredientOnly: selected));
  }

  void _openScanner() {
    context.push('/scan');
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
    final query = ref.watch(searchPageQueryProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.searchTitle)),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.xl,
                AppSpacing.md,
                AppSpacing.xl,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: AppSearchField(
                      controller: _controller,
                      hintText: l10n.searchHint,
                      onChanged: _onTextChanged,
                      onSubmitted: _onSubmitted,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  IconButton(
                    tooltip: l10n.searchBarcodeTooltip,
                    onPressed: _openScanner,
                    icon: const Icon(Icons.qr_code_scanner_rounded),
                  ),
                ],
              ),
            ),
            if (query.query.trim().isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              FilterChipsRow(
                children: [
                  AppFilterChip(
                    label: l10n.filterInStock,
                    icon: Icons.check_circle_outline_rounded,
                    selected: query.inStockOnly,
                    onSelected: _toggleInStock,
                  ),
                  AppFilterChip(
                    label: l10n.filterOpenNow,
                    icon: Icons.schedule_rounded,
                    selected: query.openNowOnly,
                    onSelected: _toggleOpenNow,
                  ),
                ],
              ),
              searchResultsGap,
            ],
            Expanded(
              child: query.query.trim().isEmpty
                  ? _IdleView(
                      onRecentTap: _onRecentTap,
                      onMedicineTap: _openMedicine,
                    )
                  : _SuggestionsView(
                      query: query,
                      ingredientOnly: query.ingredientOnly,
                      onIngredientOnly: _toggleIngredientOnly,
                      onMedicineTap: _openMedicine,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown before any text is typed: recent searches, common medicines and a
/// short safety note.
class _IdleView extends ConsumerWidget {
  const _IdleView({required this.onRecentTap, required this.onMedicineTap});

  final ValueChanged<String> onRecentTap;
  final ValueChanged<Medicine> onMedicineTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final recents = ref.watch(recentSearchesProvider);
    final medicines = ref.watch(allMedicinesProvider);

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
                    label: DrugName(item),
                    onPressed: () => onRecentTap(item),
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
            onRetry: () => ref.invalidate(allMedicinesProvider),
          ),
          data: (list) {
            return Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final medicine in list.take(8))
                  ActionChip(
                    avatar: const Icon(Icons.medication_outlined, size: 18),
                    label: DrugName(medicine.name),
                    onPressed: () => onMedicineTap(medicine),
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

/// Live suggestions + results for the typed text, with the matched brand
/// highlighted.
class _SuggestionsView extends ConsumerWidget {
  const _SuggestionsView({
    required this.query,
    required this.ingredientOnly,
    required this.onIngredientOnly,
    required this.onMedicineTap,
  });

  final SearchQuery query;
  final bool ingredientOnly;
  final ValueChanged<bool> onIngredientOnly;
  final ValueChanged<Medicine> onMedicineTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final results = ref.watch(searchResultsProvider(query));

    return results.when(
      data: (list) {
        if (list.isEmpty) {
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            children: [
              const SizedBox(height: AppSpacing.xxl),
              Icon(
                Icons.search_off_rounded,
                size: 48,
                color: Theme.of(context).colorScheme.outline,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                l10n.searchNoResults,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.searchNoResultsHint,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.outline,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Center(
                child: FilledButton.tonalIcon(
                  onPressed: () => onIngredientOnly(!ingredientOnly),
                  icon: const Icon(Icons.science_outlined),
                  label: Text(l10n.searchByIngredient),
                ),
              ),
            ],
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
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final result = list[index];
            return _SuggestionTile(
              result: result,
              query: query.query,
              onTap: () => onMedicineTap(result.medicine),
            );
          },
        );
      },
      loading: () => const AppLoader(),
      error: (error, _) => ErrorView(
        message: describeError(error, l10n),
        onRetry: () => ref.invalidate(searchResultsProvider(query)),
      ),
    );
  }
}

/// A suggestion row: the medicine name with the matched text highlighted, the
/// active ingredients, and the "500 mg · tablet · 20" summary line.
class _SuggestionTile extends StatelessWidget {
  const _SuggestionTile({
    required this.result,
    required this.query,
    required this.onTap,
  });

  final MedicineSearchResult result;
  final String query;
  final VoidCallback onTap;

  String? _summary(AppLocalizations l10n) {
    final parts = <String>[
      if (result.medicine.strengths.isNotEmpty) result.medicine.strengths.first,
      if (result.medicine.forms.isNotEmpty)
        result.medicine.forms.first.label(l10n),
      if (result.medicine.packSize != null) '${result.medicine.packSize}',
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    final l10n = AppLocalizations.of(context);
    final medicine = result.medicine;
    final outline = theme.colorScheme.outline;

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
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DrugName.rich(
                      _highlight(
                        medicine.name,
                        query,
                        theme.textTheme.titleMedium,
                        colors.brandAccent,
                      ),
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    if (medicine.activeIngredients.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        medicine.activeIngredients
                            .map((ingredient) => ingredient.name)
                            .join(', '),
                        style: theme.textTheme.bodySmall?.copyWith(color: outline),
                      ),
                    ],
                    if (_summary(l10n) != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        _summary(l10n)!,
                        style: theme.textTheme.labelSmall?.copyWith(color: outline),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              if (result.availableCount > 0 || result.needsCheckCount > 0) ...[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Icon(
                      result.availableCount > 0
                          ? Icons.check_circle_rounded
                          : Icons.report_problem_rounded,
                      size: 20,
                      color: result.availableCount > 0
                          ? colors.statusIn
                          : colors.warningText,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    if (result.availableCount > 0)
                      Text(
                        l10n.medicineStockCount(result.availableCount),
                        style: theme.textTheme.labelSmall
                            ?.copyWith(color: colors.statusIn),
                      ),
                    if (result.needsCheckCount > 0)
                      Text(
                        l10n.medicineNeedsCheckCount(result.needsCheckCount),
                        style: theme.textTheme.labelSmall
                            ?.copyWith(color: colors.warningText),
                      ),
                  ],
                ),
              ] else ...[
                Icon(Icons.help_outline_rounded, size: 20, color: outline),
              ],
            ],
          ),
        ),
      ),
    );
  }

  TextSpan _highlight(
    String text,
    String query,
    TextStyle? baseStyle,
    Color highlightColor,
  ) {
    final needle = query.trim();
    if (needle.isEmpty) {
      return TextSpan(text: text);
    }
    final lower = text.toLowerCase();
    final start = lower.indexOf(needle.toLowerCase());
    if (start < 0) {
      return TextSpan(text: text);
    }
    final highlight = TextStyle(
      color: highlightColor,
      fontWeight: FontWeight.w800,
    );
    return TextSpan(
      text: text,
      style: baseStyle,
      children: [
        TextSpan(
          text: text.substring(0, start),
        ),
        TextSpan(
          text: text.substring(start, start + needle.length),
          style: highlight,
        ),
        TextSpan(text: text.substring(start + needle.length)),
      ],
    );
  }
}