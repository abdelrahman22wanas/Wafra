import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// A single selectable filter chip following the app's tokens.
class AppFilterChip extends StatelessWidget {
  const AppFilterChip({
    super.key,
    required this.label,
    this.icon,
    this.selected = false,
    this.onSelected,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final ValueChanged<bool>? onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.semanticColors;

    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: AppSizes.absoluteMinTouchTarget,
      ),
      child: FilterChip(
        label: Text(label),
        avatar: icon == null
            ? null
            : Icon(
                icon,
                size: AppSizes.iconMd,
                color:
                    selected ? colors.brandAccent : theme.colorScheme.outline,
              ),
        selected: selected,
        showCheckmark: false,
        onSelected: onSelected,
        selectedColor: colors.brandAccent.withValues(alpha: 0.12),
        checkmarkColor: colors.brandAccent,
        labelStyle: theme.textTheme.labelLarge?.copyWith(
          color: selected ? colors.brandAccent : theme.colorScheme.onSurface,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
        backgroundColor: theme.colorScheme.surface,
        side: BorderSide(
          color: selected ? colors.brandAccent : colors.hairline,
          width: selected ? 1.5 : 1,
        ),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.pillAll),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

/// Horizontally scrollable row of [AppFilterChip]s.
class FilterChipsRow extends StatelessWidget {
  const FilterChipsRow({super.key, this.children = const []});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        children: [
          for (final (index, child) in children.indexed) ...[
            if (index > 0) const SizedBox(width: AppSpacing.sm),
            child,
          ],
        ],
      ),
    );
  }
}