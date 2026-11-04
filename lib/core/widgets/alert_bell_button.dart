import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../theme/motion.dart';

/// Bell button that follows / unfollows a medicine's restock alert.
///
/// When [following] flips from false to true the bell wiggles once for
/// [AppMotion.draw], shortened to [AppMotion.reduced] when the platform asks to
/// reduce motion (see [AppMotion.resolve]).
class AlertBellButton extends StatefulWidget {
  const AlertBellButton({
    super.key,
    required this.following,
    required this.onPressed,
    this.filled = false,
    this.label,
  });

  final bool following;
  final VoidCallback? onPressed;

  /// Render as a filled (primary) button instead of an outlined one.
  final bool filled;

  /// Overrides the default follow/unfollow label.
  final String? label;

  @override
  State<AlertBellButton> createState() => _AlertBellButtonState();
}

class _AlertBellButtonState extends State<AlertBellButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.draw,
  );

  @override
  void didUpdateWidget(AlertBellButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.following && widget.following) {
      _play();
    }
  }

  void _play() {
    _controller.duration = AppMotion.resolve(context, AppMotion.draw);
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final icon = AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        final angle = (1 - t) * 0.35 * math.sin(t * math.pi * 6);
        return Transform.rotate(angle: angle, child: child);
      },
      child: Icon(
        widget.following
            ? Icons.notifications_active_rounded
            : Icons.notifications_none_rounded,
      ),
    );

    final label =
        widget.label ??
        (widget.following
            ? l10n.medicineAlertMeWhenBack
            : l10n.medicineSetRestockAlert);

    return widget.filled
        ? FilledButton.icon(
            onPressed: widget.onPressed,
            icon: icon,
            label: Text(label),
          )
        : OutlinedButton.icon(
            onPressed: widget.onPressed,
            icon: icon,
            label: Text(label),
          );
  }
}
