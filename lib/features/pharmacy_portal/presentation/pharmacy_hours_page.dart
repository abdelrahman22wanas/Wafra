import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/time_utils.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/data/catalog_providers.dart';
import '../../../shared/models/opening_hours.dart';
import '../application/portal_providers.dart';

/// Opening-hours editor for the pharmacy's own schedule.
///
/// Seven weekday rows, up to two periods per day, an optional night-duty flag
/// and a "permanently closed" confirmation. Overnight periods (close earlier
/// than open) are allowed. Device local time only.
class PharmacyHoursPage extends ConsumerWidget {
  const PharmacyHoursPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final pharmacy = ref.watch(myPharmacyProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.portalHoursTitle)),
      body: pharmacy.when(
        loading: () => const Center(child: AppLoader()),
        error: (error, _) => ErrorView(
          message: l10n.errorUnknown,
          onRetry: () => ref.invalidate(myPharmacyProvider),
        ),
        data: (bound) {
          if (bound == null) {
            return EmptyState(
              icon: Icons.schedule_outlined,
              title: l10n.portalNoPharmacyTitle,
              message: l10n.portalNoPharmacyBody,
            );
          }
          return _HoursEditor(pharmacyId: bound.id);
        },
      ),
    );
  }
}

class _HoursEditor extends ConsumerStatefulWidget {
  const _HoursEditor({required this.pharmacyId});

  final String pharmacyId;

  @override
  ConsumerState<_HoursEditor> createState() => _HoursEditorState();
}

class _HoursEditorState extends ConsumerState<_HoursEditor> {
  OpeningHours? _draft;
  bool _loading = true;
  bool _saving = false;
  bool _dirty = false;
  bool _permanentlyClosed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final hours = await ref.read(pharmacyHoursProvider(widget.pharmacyId).future);
    if (!mounted) {
      return;
    }
    setState(() {
      _draft = hours;
      _permanentlyClosed = hours.isAllClosed;
      _loading = false;
    });
  }

  void _update(OpeningHours next) {
    setState(() {
      _draft = next;
      _dirty = true;
    });
  }

  Future<void> _editTime({
    required int dayIndex,
    required int periodIndex,
    required bool isClose,
  }) async {
    final draft = _draft!;
    final period = draft.days[dayIndex].periods[periodIndex];
    final initialMinutes = isClose ? period.closeMinutes : period.openMinutes;
    final initial = TimeOfDay(
      hour: (initialMinutes % (24 * 60)) ~/ 60,
      minute: initialMinutes % 60,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) {
      return;
    }
    var minutes = picked.hour * 60 + picked.minute;
    if (isClose && minutes == 0 && period.openMinutes != 0) {
      minutes = 24 * 60;
    }
    _replacePeriod(
      dayIndex,
      periodIndex,
      TimePeriod(
        openMinutes: isClose ? period.openMinutes : minutes,
        closeMinutes: isClose ? minutes : period.closeMinutes,
      ),
    );
  }

  void _replacePeriod(int dayIndex, int periodIndex, TimePeriod period) {
    final draft = _draft!;
    final days = [...draft.days];
    final periods = [...days[dayIndex].periods];
    periods[periodIndex] = period;
    days[dayIndex] = DayHours(periods: periods);
    _update(OpeningHours(days: days, nightDuty: draft.nightDuty));
  }

  void _toggleDay(int dayIndex, bool open) {
    final draft = _draft!;
    final days = [...draft.days];
    days[dayIndex] = open
        ? const DayHours(
            periods: [TimePeriod(openMinutes: 9 * 60, closeMinutes: 21 * 60)],
          )
        : const DayHours();
    _update(OpeningHours(days: days, nightDuty: draft.nightDuty));
  }

  void _addPeriod(int dayIndex) {
    final draft = _draft!;
    if (draft.days[dayIndex].periods.length >= 2) {
      return;
    }
    final days = [...draft.days];
    final periods = [
      ...days[dayIndex].periods,
      const TimePeriod(openMinutes: 17 * 60, closeMinutes: 21 * 60),
    ];
    days[dayIndex] = DayHours(periods: periods);
    _update(OpeningHours(days: days, nightDuty: draft.nightDuty));
  }

  void _removePeriod(int dayIndex, int periodIndex) {
    final draft = _draft!;
    final days = [...draft.days];
    final periods = [...days[dayIndex].periods]..removeAt(periodIndex);
    days[dayIndex] = DayHours(periods: periods);
    _update(OpeningHours(days: days, nightDuty: draft.nightDuty));
  }

  void _setNightDuty(bool value) {
    final draft = _draft!;
    _update(OpeningHours(days: draft.days, nightDuty: value));
  }

  String _errorMessage(AppLocalizations l10n, HoursError error) {
    return switch (error) {
      HoursError.equalTimes => l10n.hoursErrorEqual,
      HoursError.overlap => l10n.hoursErrorOverlap,
      HoursError.allClosed => l10n.hoursErrorAllClosed,
    };
  }

  Future<void> _save() async {
    final draft = _draft;
    if (draft == null || _saving) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final errors = draft.validate(permanentlyClosed: _permanentlyClosed);
    if (errors.isNotEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(_errorMessage(l10n, errors.first))));
      return;
    }
    setState(() => _saving = true);
    await ref
        .read(catalogRepositoryProvider)
        .setPharmacyHours(widget.pharmacyId, draft);
    ref.read(hoursVersionProvider.notifier).bump();
    if (!mounted) {
      return;
    }
    setState(() {
      _saving = false;
      _dirty = false;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.hoursSaved)));
  }

  Future<bool> _confirmDiscard() async {
    final l10n = AppLocalizations.of(context);
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.hoursUnsavedTitle),
        content: Text(l10n.hoursUnsavedBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.hoursKeepEditing),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.hoursDiscard),
          ),
        ],
      ),
    );
    return discard ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final draft = _draft;
    if (_loading || draft == null) {
      return const Center(child: AppLoader());
    }

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) {
          return;
        }
        final leave = await _confirmDiscard();
        if (leave && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.xl,
                AppSpacing.lg,
                AppSpacing.xl,
                AppSpacing.lg,
              ),
              children: [
                for (var day = 0; day < 7; day++)
                  _DayRow(
                    label: _weekdayLabel(l10n, day),
                    day: draft.days[day],
                    onToggle: (open) => _toggleDay(day, open),
                    onEditOpen: (i) =>
                        _editTime(dayIndex: day, periodIndex: i, isClose: false),
                    onEditClose: (i) =>
                        _editTime(dayIndex: day, periodIndex: i, isClose: true),
                    onAddPeriod: () => _addPeriod(day),
                    onRemovePeriod: (i) => _removePeriod(day, i),
                  ),
                const SizedBox(height: AppSpacing.md),
                SwitchListTile(
                  value: draft.nightDuty,
                  onChanged: _setNightDuty,
                  title: Text(l10n.hoursNightDuty),
                  subtitle: Text(l10n.hoursNightDutyHint),
                ),
                CheckboxListTile(
                  value: _permanentlyClosed,
                  onChanged: (value) =>
                      setState(() => _permanentlyClosed = value ?? false),
                  title: Text(l10n.hoursPermanentlyClosed),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.xl,
                AppSpacing.sm,
                AppSpacing.xl,
                AppSpacing.md,
              ),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.hoursSave),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.label,
    required this.day,
    required this.onToggle,
    required this.onEditOpen,
    required this.onEditClose,
    required this.onAddPeriod,
    required this.onRemovePeriod,
  });

  final String label;
  final DayHours day;
  final ValueChanged<bool> onToggle;
  final ValueChanged<int> onEditOpen;
  final ValueChanged<int> onEditClose;
  final VoidCallback onAddPeriod;
  final ValueChanged<int> onRemovePeriod;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final open = !day.isClosed;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                open ? l10n.hoursOpen : l10n.hoursClosed,
                style: theme.textTheme.bodySmall,
              ),
              Switch(value: open, onChanged: onToggle),
            ],
          ),
          if (open) ...[
            for (var i = 0; i < day.periods.length; i++)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: AppSpacing.md,
                  bottom: AppSpacing.xs,
                ),
                child: Row(
                  children: [
                    _TimeButton(
                      value: formatMinutesOfDay(day.periods[i].openMinutes),
                      semanticLabel: l10n.hoursOpenTime,
                      onTap: () => onEditOpen(i),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                      ),
                      child: Text('–', style: theme.textTheme.bodyLarge),
                    ),
                    _TimeButton(
                      value: formatCloseTime(day.periods[i].closeMinutes),
                      semanticLabel: l10n.hoursCloseTime,
                      onTap: () => onEditClose(i),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: l10n.hoursRemovePeriod,
                      onPressed: () => onRemovePeriod(i),
                      icon: const Icon(Icons.delete_outline_rounded),
                    ),
                  ],
                ),
              ),
            if (day.periods.length < 2)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: AppSpacing.md),
                child: TextButton.icon(
                  onPressed: onAddPeriod,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(l10n.hoursAddPeriod),
                ),
              ),
          ],
          Divider(color: context.semanticColors.hairline),
        ],
      ),
    );
  }
}

class _TimeButton extends StatelessWidget {
  const _TimeButton({
    required this.value,
    required this.semanticLabel,
    required this.onTap,
  });

  final String value;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$semanticLabel $value',
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, AppSizes.absoluteMinTouchTarget),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        ),
        child: Text(value),
      ),
    );
  }
}

String _weekdayLabel(AppLocalizations l10n, int index) {
  return switch (index) {
    0 => l10n.weekdayMon,
    1 => l10n.weekdayTue,
    2 => l10n.weekdayWed,
    3 => l10n.weekdayThu,
    4 => l10n.weekdayFri,
    5 => l10n.weekdaySat,
    _ => l10n.weekdaySun,
  };
}
