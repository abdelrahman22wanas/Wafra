import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';

/// Heart toggle for saving / unsaving a medicine or pharmacy.
///
/// [saved] drives both the icon and the toggled semantics state, so the action
/// is never conveyed by colour alone. Keeps a 48 dp touch target by default.
class SaveHeartButton extends StatelessWidget {
  const SaveHeartButton({
    super.key,
    required this.saved,
    required this.onPressed,
    this.activeColor,
    this.iconSize,
  });

  final bool saved;
  final VoidCallback? onPressed;
  final Color? activeColor;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final active = activeColor ?? theme.colorScheme.primary;

    return IconButton(
      tooltip: saved ? l10n.savedRemove : l10n.savedAdd,
      isSelected: saved,
      onPressed: onPressed,
      iconSize: iconSize,
      icon: const Icon(Icons.favorite_border_rounded),
      selectedIcon: Icon(Icons.favorite_rounded, color: active),
      color: theme.colorScheme.outline,
    );
  }
}
