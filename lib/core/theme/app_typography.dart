import 'package:flutter/material.dart';

/// Typography scale.
///
/// Design-system scale (size / line height, weight):
/// display 32/40 w800, headline 24/32 w800, title 20/28 w600,
/// subtitle 16/24 w600, body 16/24 w400, bodySmall 14/20 w400,
/// label 15/20 w600, caption 13/18 w400. Nothing is smaller than 12 sp.
///
/// Arabic text gets about 10% more line height ([arabicLineHeightFactor]).
///
/// Cairo is the intended UI font but its files are not in the repo yet, so the
/// family itself is not declared. We rely on [fontFamilyFallback] to pick the
/// best available Arabic-capable font on each platform. Once the `.ttf` files
/// are dropped into `assets/fonts/` and declared in `pubspec.yaml`, set
/// [fontFamily] to `'Cairo'` here (single line) and nothing else changes.
class AppTypography {
  const AppTypography._();

  static const String? fontFamily = null;

  static const List<String> fontFamilyFallback = <String>[
    'Cairo',
    'Noto Kufi Arabic',
    'Noto Sans Arabic',
    'Segoe UI',
    'Tahoma',
  ];

  /// Extra line height applied for Arabic.
  static const double arabicLineHeightFactor = 1.1;

  static TextTheme textTheme({bool arabic = true}) {
    final k = arabic ? arabicLineHeightFactor : 1.0;
    // Line heights are expressed as a multiple of the font size.
    TextStyle style(double size, double line, FontWeight weight) => TextStyle(
          fontSize: size,
          height: (line / size) * k,
          fontWeight: weight,
        );

    final base = TextTheme(
      displayLarge: style(32, 40, FontWeight.w800),
      displayMedium: style(28, 36, FontWeight.w800),
      headlineLarge: style(24, 32, FontWeight.w800),
      headlineMedium: style(22, 30, FontWeight.w700),
      headlineSmall: style(20, 28, FontWeight.w600),
      titleLarge: style(20, 28, FontWeight.w600),
      titleMedium: style(16, 24, FontWeight.w600),
      titleSmall: style(14, 20, FontWeight.w600),
      bodyLarge: style(16, 24, FontWeight.w400),
      bodyMedium: style(14, 20, FontWeight.w400),
      bodySmall: style(13, 18, FontWeight.w400),
      labelLarge: style(15, 20, FontWeight.w600),
      labelMedium: style(13, 18, FontWeight.w600),
      labelSmall: style(12, 16, FontWeight.w500),
    );
    return base.apply(fontFamilyFallback: fontFamilyFallback);
  }
}
