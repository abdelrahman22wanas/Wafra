import 'package:flutter/material.dart';

/// Motion tokens (durations and curves).
///
/// Use [AppMotion.resolve] instead of reading a duration directly so that the
/// platform "reduce motion" setting is honoured: movement is replaced by a
/// short fade.
class AppMotion {
  const AppMotion._();

  static const Duration fast = Duration(milliseconds: 120);
  static const Duration base = Duration(milliseconds: 200);
  static const Duration slow = Duration(milliseconds: 320);
  static const Duration draw = Duration(milliseconds: 400);

  /// Duration of one shimmer loop on skeleton loaders.
  static const Duration shimmer = Duration(milliseconds: 1200);

  /// Per-item delay of a staggered list entrance.
  static const Duration stagger = Duration(milliseconds: 30);

  /// Maximum number of items that receive a stagger delay.
  static const int staggerMax = 8;

  /// Scale applied while a button is pressed.
  static const double pressScale = 0.97;

  /// Maximum duration when the user asked to reduce motion.
  static const Duration reduced = Duration(milliseconds: 100);

  static const Curve standard = Curves.easeInOutCubic;
  static const Curve enter = Curves.easeOutCubic;
  static const Curve exit = Curves.easeInCubic;
  static const Curve emphasized = Cubic(0.2, 0, 0, 1);

  /// Only for the check-badge scale-in.
  static const Curve overshoot = Curves.easeOutBack;

  /// True when the platform asks apps to minimise animation.
  static bool reduceMotion(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// Returns [duration], or [reduced] when motion should be minimised.
  static Duration resolve(BuildContext context, Duration duration) {
    if (!reduceMotion(context)) {
      return duration;
    }
    return duration < reduced ? duration : reduced;
  }
}
