import 'package:flutter/material.dart';

/// Raw brand palette derived from the Wafra mark (Pine pin + Signal check).
///
/// Do not use these directly in feature widgets — read [ColorScheme] roles or
/// the [AppSemanticColors] theme extension so light and dark stay consistent.
class AppColors {
  const AppColors._();

  // Brand
  /// Pine: brand colour (headers, active navigation on light).
  static const Color pine = Color(0xFF0E4D45);

  /// Deep pine: splash background on dark surfaces.
  static const Color pineDeep = Color(0xFF08302B);

  /// Signal: primary action and "in stock".
  static const Color signal = Color(0xFF1FB37A);

  /// Text/icons placed on [signal] (6.0:1 contrast).
  static const Color onSignal = Color(0xFF04261A);

  /// Brand accent used instead of [pine] on dark surfaces.
  static const Color brandAccentDark = Color(0xFF7FD8B5);

  // Light neutrals
  static const Color backgroundLight = Color(0xFFF6F8F7);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color inkLight = Color(0xFF12201D);
  static const Color mutedLight = Color(0xFF5B6B67);
  static const Color borderLight = Color(0xFFDCE5E2);

  // Dark neutrals
  static const Color backgroundDark = Color(0xFF0C1614);
  static const Color surfaceDark = Color(0xFF13211E);
  static const Color inkDark = Color(0xFFEAF3F0);
  static const Color mutedDark = Color(0xFF9DB1AB);
  static const Color borderDark = Color(0xFF24372F);

  // Status accents (icons, borders). Text uses the dedicated *Text colours in
  // [AppSemanticColors] to keep contrast at 4.5:1 or better.
  static const Color amber = Color(0xFFE8A33D);
  static const Color red = Color(0xFFC8453B);
  static const Color unconfirmedAccent = Color(0xFF8A9A96);

  // Error colours for form fields.
  static const Color errorLight = Color(0xFFC8453B);
  static const Color errorDark = Color(0xFFE5736F);
}

/// Semantic colours that are not part of Material's [ColorScheme].
///
/// Every status has three colours: [statusIn] (accent for icons and borders),
/// [statusInBg] (pill background) and [statusInText] (text on that background,
/// at least 4.5:1). Status is never conveyed by colour alone: badges also carry
/// an icon and a word.
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.statusIn,
    required this.statusInBg,
    required this.statusInText,
    required this.statusLow,
    required this.statusLowBg,
    required this.statusLowText,
    required this.statusOut,
    required this.statusOutBg,
    required this.statusOutText,
    required this.statusUnconfirmed,
    required this.statusUnconfirmedBg,
    required this.statusUnconfirmedText,
    required this.warningBg,
    required this.warningText,
    required this.infoBg,
    required this.infoText,
    required this.cardSurface,
    required this.hairline,
    required this.skeletonBase,
    required this.skeletonHighlight,
    required this.brandAccent,
    required this.snackbarBg,
    required this.snackbarText,
    required this.snackbarAction,
    required this.splashBackground,
    required this.scannerScrim,
    required this.scannerOnScrim,
  });

  final Color statusIn;
  final Color statusInBg;
  final Color statusInText;
  final Color statusLow;
  final Color statusLowBg;
  final Color statusLowText;
  final Color statusOut;
  final Color statusOutBg;
  final Color statusOutText;
  final Color statusUnconfirmed;
  final Color statusUnconfirmedBg;
  final Color statusUnconfirmedText;

  /// Medical-notice / interaction warning banner.
  final Color warningBg;
  final Color warningText;

  /// Neutral information banner.
  final Color infoBg;
  final Color infoText;

  final Color cardSurface;
  final Color hairline;

  /// Base fill of a skeleton placeholder and the moving highlight drawn over it.
  final Color skeletonBase;
  final Color skeletonHighlight;

  /// Brand colour for navigation and emphasis: Pine on light, mint on dark.
  final Color brandAccent;

  final Color snackbarBg;
  final Color snackbarText;
  final Color snackbarAction;

  /// Background of the launch splash (brand Pine).
  final Color splashBackground;

  /// Darkened overlay drawn over the camera preview on the barcode scanner.
  /// Fixed (not theme-dependent) so the preview stays legible on any image.
  final Color scannerScrim;

  /// Text and icon colour used on top of [scannerScrim].
  final Color scannerOnScrim;

  static const AppSemanticColors light = AppSemanticColors(
    statusIn: AppColors.signal,
    statusInBg: Color(0xFFE3F4EC),
    statusInText: Color(0xFF0E7A52),
    statusLow: AppColors.amber,
    statusLowBg: Color(0xFFFBEBCF),
    statusLowText: Color(0xFF8A5A0B),
    statusOut: AppColors.red,
    statusOutBg: Color(0xFFF7DAD6),
    statusOutText: Color(0xFF9B2E25),
    statusUnconfirmed: AppColors.unconfirmedAccent,
    statusUnconfirmedBg: Color(0xFFECEFEE),
    statusUnconfirmedText: AppColors.mutedLight,
    warningBg: Color(0xFFFBEBCF),
    warningText: Color(0xFF8A5A0B),
    infoBg: Color(0xFFE6F0F8),
    infoText: Color(0xFF1F4E79),
    cardSurface: AppColors.surfaceLight,
    hairline: AppColors.borderLight,
    skeletonBase: Color(0xFFE4EAE8),
    skeletonHighlight: Color(0xFFF3F7F5),
    brandAccent: AppColors.pine,
    snackbarBg: AppColors.inkLight,
    snackbarText: Color(0xFFFFFFFF),
    snackbarAction: Color(0xFF7FD8B5),
    splashBackground: AppColors.pine,
    scannerScrim: Color(0xB3000000),
    scannerOnScrim: Color(0xFFFFFFFF),
  );

  static const AppSemanticColors dark = AppSemanticColors(
    statusIn: AppColors.signal,
    statusInBg: Color(0xFF16322A),
    statusInText: Color(0xFF7FE0B5),
    statusLow: AppColors.amber,
    statusLowBg: Color(0xFF3A2E14),
    statusLowText: Color(0xFFF0C16E),
    statusOut: Color(0xFFE5736F),
    statusOutBg: Color(0xFF3B1D1A),
    statusOutText: Color(0xFFF0958C),
    statusUnconfirmed: AppColors.unconfirmedAccent,
    statusUnconfirmedBg: Color(0xFF1C2926),
    statusUnconfirmedText: AppColors.mutedDark,
    warningBg: Color(0xFF3A2E14),
    warningText: Color(0xFFF0C16E),
    infoBg: Color(0xFF152838),
    infoText: Color(0xFF7FAFD4),
    cardSurface: AppColors.surfaceDark,
    hairline: AppColors.borderDark,
    skeletonBase: Color(0xFF1B2A27),
    skeletonHighlight: Color(0xFF2A423C),
    brandAccent: AppColors.brandAccentDark,
    snackbarBg: Color(0xFF1F322D),
    snackbarText: AppColors.inkDark,
    snackbarAction: Color(0xFF7FD8B5),
    splashBackground: AppColors.pineDeep,
    scannerScrim: Color(0xB3000000),
    scannerOnScrim: Color(0xFFFFFFFF),
  );

  @override
  AppSemanticColors copyWith({
    Color? statusIn,
    Color? statusInBg,
    Color? statusInText,
    Color? statusLow,
    Color? statusLowBg,
    Color? statusLowText,
    Color? statusOut,
    Color? statusOutBg,
    Color? statusOutText,
    Color? statusUnconfirmed,
    Color? statusUnconfirmedBg,
    Color? statusUnconfirmedText,
    Color? warningBg,
    Color? warningText,
    Color? infoBg,
    Color? infoText,
    Color? cardSurface,
    Color? hairline,
    Color? skeletonBase,
    Color? skeletonHighlight,
    Color? brandAccent,
    Color? snackbarBg,
    Color? snackbarText,
    Color? snackbarAction,
    Color? splashBackground,
    Color? scannerScrim,
    Color? scannerOnScrim,
  }) {
    return AppSemanticColors(
      statusIn: statusIn ?? this.statusIn,
      statusInBg: statusInBg ?? this.statusInBg,
      statusInText: statusInText ?? this.statusInText,
      statusLow: statusLow ?? this.statusLow,
      statusLowBg: statusLowBg ?? this.statusLowBg,
      statusLowText: statusLowText ?? this.statusLowText,
      statusOut: statusOut ?? this.statusOut,
      statusOutBg: statusOutBg ?? this.statusOutBg,
      statusOutText: statusOutText ?? this.statusOutText,
      statusUnconfirmed: statusUnconfirmed ?? this.statusUnconfirmed,
      statusUnconfirmedBg: statusUnconfirmedBg ?? this.statusUnconfirmedBg,
      statusUnconfirmedText:
          statusUnconfirmedText ?? this.statusUnconfirmedText,
      warningBg: warningBg ?? this.warningBg,
      warningText: warningText ?? this.warningText,
      infoBg: infoBg ?? this.infoBg,
      infoText: infoText ?? this.infoText,
      cardSurface: cardSurface ?? this.cardSurface,
      hairline: hairline ?? this.hairline,
      skeletonBase: skeletonBase ?? this.skeletonBase,
      skeletonHighlight: skeletonHighlight ?? this.skeletonHighlight,
      brandAccent: brandAccent ?? this.brandAccent,
      snackbarBg: snackbarBg ?? this.snackbarBg,
      snackbarText: snackbarText ?? this.snackbarText,
      snackbarAction: snackbarAction ?? this.snackbarAction,
      splashBackground: splashBackground ?? this.splashBackground,
      scannerScrim: scannerScrim ?? this.scannerScrim,
      scannerOnScrim: scannerOnScrim ?? this.scannerOnScrim,
    );
  }

  @override
  AppSemanticColors lerp(ThemeExtension<AppSemanticColors>? other, double t) {
    if (other is! AppSemanticColors) {
      return this;
    }
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppSemanticColors(
      statusIn: mix(statusIn, other.statusIn),
      statusInBg: mix(statusInBg, other.statusInBg),
      statusInText: mix(statusInText, other.statusInText),
      statusLow: mix(statusLow, other.statusLow),
      statusLowBg: mix(statusLowBg, other.statusLowBg),
      statusLowText: mix(statusLowText, other.statusLowText),
      statusOut: mix(statusOut, other.statusOut),
      statusOutBg: mix(statusOutBg, other.statusOutBg),
      statusOutText: mix(statusOutText, other.statusOutText),
      statusUnconfirmed: mix(statusUnconfirmed, other.statusUnconfirmed),
      statusUnconfirmedBg: mix(statusUnconfirmedBg, other.statusUnconfirmedBg),
      statusUnconfirmedText:
          mix(statusUnconfirmedText, other.statusUnconfirmedText),
      warningBg: mix(warningBg, other.warningBg),
      warningText: mix(warningText, other.warningText),
      infoBg: mix(infoBg, other.infoBg),
      infoText: mix(infoText, other.infoText),
      cardSurface: mix(cardSurface, other.cardSurface),
      hairline: mix(hairline, other.hairline),
      skeletonBase: mix(skeletonBase, other.skeletonBase),
      skeletonHighlight: mix(skeletonHighlight, other.skeletonHighlight),
      brandAccent: mix(brandAccent, other.brandAccent),
      snackbarBg: mix(snackbarBg, other.snackbarBg),
      snackbarText: mix(snackbarText, other.snackbarText),
      snackbarAction: mix(snackbarAction, other.snackbarAction),
      splashBackground: mix(splashBackground, other.splashBackground),
      scannerScrim: mix(scannerScrim, other.scannerScrim),
      scannerOnScrim: mix(scannerOnScrim, other.scannerOnScrim),
    );
  }
}

/// Convenience accessor: `context.semanticColors`.
extension AppSemanticColorsX on BuildContext {
  AppSemanticColors get semanticColors =>
      Theme.of(this).extension<AppSemanticColors>() ?? AppSemanticColors.light;
}
