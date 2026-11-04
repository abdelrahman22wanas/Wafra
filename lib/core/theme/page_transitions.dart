import 'package:flutter/material.dart';

import 'motion.dart';

/// A shared-axis page transition: the incoming page slides in along the
/// horizontal (z) axis while fading, and the outgoing page slides the opposite
/// way. The direction follows [Directionality] so it is mirrored in RTL.
///
/// When the platform asks to reduce motion the slide is dropped and only a
/// short cross-fade is played.
class SharedAxisPageTransitionsBuilder extends PageTransitionsBuilder {
  const SharedAxisPageTransitionsBuilder({this.reverse = false});

  /// When true the primary axis is reversed (used for the secondary route
  /// animation, e.g. returning to the previous page).
  final bool reverse;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return _SharedAxisTransition(
      animation: animation,
      secondaryAnimation: secondaryAnimation,
      reverse: reverse,
      child: child,
    );
  }
}

class _SharedAxisTransition extends StatelessWidget {
  const _SharedAxisTransition({
    required this.animation,
    required this.secondaryAnimation,
    required this.reverse,
    required this.child,
  });

  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final bool reverse;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduceMotion(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // Entering from the trailing edge (mirrored in RTL).
    final enterSign = (rtl ? -1.0 : 1.0) * (reverse ? -1 : 1);

    final curved = CurvedAnimation(
      parent: animation,
      curve: AppMotion.emphasized,
      reverseCurve: AppMotion.exit,
    );

    if (reduce) {
      return FadeTransition(
        opacity: curved,
        child: child,
      );
    }

    return SlideTransition(
      position: Tween<Offset>(
        begin: Offset(0.15 * enterSign, 0),
        end: Offset.zero,
      ).animate(curved),
      child: FadeTransition(opacity: curved, child: child),
    );
  }
}
