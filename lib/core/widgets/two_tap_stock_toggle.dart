import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../shared/models/enums.dart';
import '../../shared/models/enums_l10n.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/motion.dart';
import 'press_scale.dart';

/// Segmented stock control requiring two taps on the same option to confirm.
///
/// The first tap arms the option; a second tap on the same option invokes
/// [onConfirmed]. Tapping a different option moves the armed selection. This
/// guards against accidental one-tap stock changes.
///
/// Set [instantConfirm] to invoke [onConfirmed] on the first tap instead. This
/// is used on the counter-facing pharmacy tool, where a single deliberate tap
/// should publish and the page offers an Undo.
class TwoTapStockToggle extends StatefulWidget {
  const TwoTapStockToggle({
    super.key,
    required this.value,
    required this.onConfirmed,
    this.submitting = false,
    this.instantConfirm = false,
    this.options = const [
      StockStatus.inStock,
      StockStatus.low,
      StockStatus.out,
    ],
  });

  final StockStatus? value;
  final ValueChanged<StockStatus> onConfirmed;
  final bool submitting;

  /// When true, a single tap invokes [onConfirmed] (no arming step).
  final bool instantConfirm;
  final List<StockStatus> options;

  @override
  State<TwoTapStockToggle> createState() => _TwoTapStockToggleState();
}

class _TwoTapStockToggleState extends State<TwoTapStockToggle> {
  StockStatus? _armed;

  @override
  void didUpdateWidget(TwoTapStockToggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _armed = null;
    }
  }

  void _onTap(StockStatus option) {
    if (widget.submitting) {
      return;
    }
    if (widget.instantConfirm) {
      widget.onConfirmed(option);
      return;
    }
    if (_armed == option) {
      setState(() => _armed = null);
      widget.onConfirmed(option);
    } else {
      setState(() => _armed = option);
    }
  }

  IconData _icon(StockStatus status) => switch (status) {
        StockStatus.inStock => Icons.check_circle_outline,
        StockStatus.low => Icons.remove_circle_outline,
        StockStatus.out => Icons.cancel_outlined,
      };

  Color _color(AppSemanticColors colors, StockStatus status) => switch (status) {
        StockStatus.inStock => colors.statusIn,
        StockStatus.low => colors.statusLow,
        StockStatus.out => colors.statusOut,
      };

  /// Readable text colour (>= 4.5:1) for a status on the option background.
  Color _textColor(AppSemanticColors colors, StockStatus status) =>
      switch (status) {
        StockStatus.inStock => colors.statusInText,
        StockStatus.low => colors.statusLowText,
        StockStatus.out => colors.statusOutText,
      };

  Color _bgColor(AppSemanticColors colors, StockStatus status) =>
      switch (status) {
        StockStatus.inStock => colors.statusInBg,
        StockStatus.low => colors.statusLowBg,
        StockStatus.out => colors.statusOutBg,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.semanticColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (var i = 0; i < widget.options.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _OptionButton(
                  label: widget.options[i].label(l10n),
                  icon: _icon(widget.options[i]),
                  color: _color(colors, widget.options[i]),
                  textColor: _textColor(colors, widget.options[i]),
                  bgColor: _bgColor(colors, widget.options[i]),
                  selected: widget.value == widget.options[i],
                  armed: _armed == widget.options[i],
                  enabled: !widget.submitting,
                  onTap: () => _onTap(widget.options[i]),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AnimatedSwitcher(
          duration: AppMotion.resolve(context, AppMotion.base),
          child: widget.submitting
              ? Row(
                  key: const ValueKey('submitting'),
                  children: [
                    const SizedBox(
                      width: AppSizes.iconSm,
                      height: AppSizes.iconSm,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(l10n.stockUpdateSubmitting,
                        style: theme.textTheme.bodySmall),
                  ],
                )
              : _armed != null
                  ? Row(
                      key: const ValueKey('armed'),
                      children: [
                        Icon(Icons.touch_app_outlined,
                            size: AppSizes.iconSm,
                            color: theme.colorScheme.primary),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            l10n.twoTapInstruction,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                      ],
                    )
                  : const SizedBox.shrink(key: ValueKey('idle')),
        ),
      ],
    );
  }
}

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.textColor,
    required this.bgColor,
    required this.selected,
    required this.armed,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color textColor;
  final Color bgColor;
  final bool selected;
  final bool armed;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final highlighted = selected || armed;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: AppRadius.mdAll,
          child: PressScale(
            enabled: enabled,
            child: AnimatedContainer(
              duration: AppMotion.resolve(context, AppMotion.fast),
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              decoration: BoxDecoration(
                color: highlighted ? bgColor : theme.colorScheme.surface,
                borderRadius: AppRadius.mdAll,
                border: Border.all(
                  color: armed
                      ? color
                      : highlighted
                          ? color.withValues(alpha: 0.5)
                          : context.semanticColors.hairline,
                  width: armed ? 2 : 1,
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    icon,
                    color: highlighted ? color : theme.colorScheme.outline,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color:
                          highlighted ? textColor : theme.colorScheme.onSurface,
                      fontWeight:
                          highlighted ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
