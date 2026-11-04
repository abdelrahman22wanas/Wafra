import 'package:flutter/material.dart';

/// Spacing scale (4-pt grid).
class AppSpacing {
  const AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double huge = 40;

  /// Common EdgeInsets presets.
  static const EdgeInsets page = EdgeInsets.symmetric(horizontal: lg);
  static const EdgeInsets card = EdgeInsets.all(lg);
}

/// Corner radii.
class AppRadius {
  const AppRadius._();

  static const double sm = 8;

  /// Buttons.
  static const double button = 10;

  /// Inputs and banners.
  static const double md = 12;

  /// Cards.
  static const double lg = 14;

  /// Bottom sheets (top corners).
  static const double xl = 24;
  static const double pill = 999;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius buttonAll =
      BorderRadius.all(Radius.circular(button));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius pillAll = BorderRadius.all(Radius.circular(pill));
}

/// Fixed component sizes used across the design system.
class AppSizes {
  const AppSizes._();

  static const double buttonHeight = 48;

  /// Minimum width so a button never shrinks below a comfortable tap target;
  /// callers that want a full-width button wrap it in
  /// `SizedBox(width: double.infinity)`.
  static const double buttonMinWidth = 88;
  static const double inputHeight = 52;

  // Icon scale (inline icon + label pairs and standalone icons).
  static const double iconXs = 14;
  static const double iconSm = 16;
  static const double iconMd = 20;
  static const double iconLg = 24;
  static const double iconXl = 32;

  // Illustration scale (empty / error / success states).
  static const double illustrationSm = 44;
  static const double illustrationMd = 48;
  static const double illustrationLg = 56;
  static const double illustrationXl = 64;

  static const double avatarMd = 44;
  static const double logoMark = 72;
  static const double appBarHeight = 56;
  static const double minTouchTarget = 48;

  /// Absolute minimum interactive size (design-system rule: 44 x 44).
  static const double absoluteMinTouchTarget = 44;
}
