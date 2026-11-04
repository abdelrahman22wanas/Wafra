import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/motion.dart';

/// Fades and lifts its child into place on first build, delayed by
/// `index * AppMotion.stagger` (capped at [AppMotion.staggerMax] items).
///
/// When the platform asks to reduce motion the child is shown immediately.
class StaggeredEntrance extends StatefulWidget {
  const StaggeredEntrance({
    super.key,
    required this.index,
    required this.child,
    this.delay,
  });

  final int index;
  final Widget child;

  /// Overrides the per-item delay (defaults to [AppMotion.stagger]).
  final Duration? delay;

  @override
  State<StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState extends State<StaggeredEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    final step = widget.delay ?? AppMotion.stagger;
    final capped = math.min(widget.index, AppMotion.staggerMax);
    final delay = step * capped;
    final total = delay + AppMotion.base;
    _controller = AnimationController(vsync: this, duration: total);
    _animation = CurvedAnimation(
      parent: _controller,
      curve: total.inMicroseconds == 0
          ? AppMotion.enter
          : Interval(
              delay.inMicroseconds / total.inMicroseconds,
              1,
              curve: AppMotion.enter,
            ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduceMotion(context)) {
      _controller.value = 1;
    } else if (_controller.value == 0 && !_controller.isAnimating) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        final t = _animation.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 12),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}
