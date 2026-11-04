import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/motion.dart';

/// Wraps a child and scales it to [AppMotion.pressScale] while a pointer is
/// down, with a light haptic tap. Uses a [Listener] so it never competes with
/// the child's own tap handling.
///
/// Under reduced motion the scale is skipped (the child stays full size); the
/// light haptic is still emitted.
class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.child,
    this.enabled = true,
    this.haptic = true,
    this.scale = AppMotion.pressScale,
  });

  final Widget child;
  final bool enabled;
  final bool haptic;
  final double scale;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  bool get _reduce => AppMotion.reduceMotion(context);

  void _down(PointerDownEvent _) {
    if (!widget.enabled) {
      return;
    }
    if (widget.haptic) {
      HapticFeedback.lightImpact();
    }
    setState(() => _pressed = true);
  }

  void _up() {
    if (_pressed) {
      setState(() => _pressed = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final target = (_pressed && widget.enabled && !_reduce)
        ? widget.scale
        : 1.0;
    return Listener(
      onPointerDown: _down,
      onPointerUp: (_) => _up(),
      onPointerCancel: (_) => _up(),
      child: AnimatedScale(
        scale: target,
        duration: AppMotion.resolve(context, AppMotion.fast),
        curve: AppMotion.standard,
        child: widget.child,
      ),
    );
  }
}
