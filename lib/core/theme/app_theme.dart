import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_typography.dart';
import 'page_transitions.dart';

/// Builds the light and dark [ThemeData] for Wafra.
///
/// Design rules encoded here:
/// * Primary action buttons are Signal green with dark text (#04261A).
/// * Brand colour (navigation, links, emphasis) is Pine on light and mint on
///   dark.
/// * Text colours come from [ColorScheme.onSurface] (ink) and
///   [ColorScheme.outline] (muted); borders from the semantic `hairline`.
class AppTheme {
  const AppTheme._();

  static ThemeData light({bool arabic = true, String? fontFamily}) =>
      _build(Brightness.light, arabic, fontFamily);

  static ThemeData dark({bool arabic = true, String? fontFamily}) =>
      _build(Brightness.dark, arabic, fontFamily);

  static ThemeData _build(
    Brightness brightness,
    bool arabic,
    String? fontFamily,
  ) {
    final isDark = brightness == Brightness.dark;
    final semantics = isDark ? AppSemanticColors.dark : AppSemanticColors.light;

    final background =
        isDark ? AppColors.backgroundDark : AppColors.backgroundLight;
    final surface = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final ink = isDark ? AppColors.inkDark : AppColors.inkLight;
    final muted = isDark ? AppColors.mutedDark : AppColors.mutedLight;
    final border = isDark ? AppColors.borderDark : AppColors.borderLight;
    final brand = semantics.brandAccent;
    final error = isDark ? AppColors.errorDark : AppColors.errorLight;

    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.pine,
      brightness: brightness,
    ).copyWith(
      primary: brand,
      onPrimary: isDark ? AppColors.backgroundDark : Colors.white,
      secondary: AppColors.signal,
      onSecondary: AppColors.onSignal,
      error: error,
      onError: isDark ? AppColors.backgroundDark : Colors.white,
      surface: surface,
      onSurface: ink,
      outline: muted,
      outlineVariant: border,
    );

    final textTheme = AppTypography.textTheme(arabic: arabic).apply(
      bodyColor: ink,
      displayColor: ink,
      fontFamily: fontFamily,
    );

    final outline = OutlineInputBorder(
      borderRadius: AppRadius.mdAll,
      borderSide: BorderSide(color: border),
    );

    const buttonShape = RoundedRectangleBorder(
      borderRadius: AppRadius.buttonAll,
    );
    const buttonSize = Size(AppSizes.buttonMinWidth, AppSizes.buttonHeight);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: background,
      splashFactory: InkSparkle.splashFactory,
      extensions: <ThemeExtension<dynamic>>[semantics],
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: SharedAxisPageTransitionsBuilder(),
          TargetPlatform.iOS: SharedAxisPageTransitionsBuilder(),
          TargetPlatform.macOS: SharedAxisPageTransitionsBuilder(),
          TargetPlatform.windows: SharedAxisPageTransitionsBuilder(),
          TargetPlatform.linux: SharedAxisPageTransitionsBuilder(),
          TargetPlatform.fuchsia: SharedAxisPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0.5,
        backgroundColor: background,
        foregroundColor: ink,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(color: ink),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        border: outline,
        enabledBorder: outline,
        focusedBorder: outline.copyWith(
          borderSide: BorderSide(color: brand, width: 1.6),
        ),
        errorBorder: outline.copyWith(borderSide: BorderSide(color: error)),
        focusedErrorBorder: outline.copyWith(
          borderSide: BorderSide(color: error, width: 1.6),
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(color: muted),
      ),
      // Primary action: Signal green with dark text.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonSize,
          backgroundColor: AppColors.signal,
          foregroundColor: AppColors.onSignal,
          disabledBackgroundColor: AppColors.signal.withValues(alpha: 0.4),
          disabledForegroundColor: AppColors.onSignal.withValues(alpha: 0.6),
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: buttonSize,
          backgroundColor: AppColors.signal,
          foregroundColor: AppColors.onSignal,
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      // Secondary action: outlined in the brand colour.
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          foregroundColor: brand,
          side: BorderSide(color: brand),
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: brand,
          minimumSize: const Size(
            AppSizes.absoluteMinTouchTarget,
            AppSizes.absoluteMinTouchTarget,
          ),
          textStyle: textTheme.labelLarge,
          shape: buttonShape,
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.pillAll),
        side: BorderSide(color: border),
        labelStyle: textTheme.labelMedium,
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        elevation: 0,
        backgroundColor: surface,
        indicatorColor: brand.withValues(alpha: 0.12),
        indicatorShape: const RoundedRectangleBorder(
          borderRadius: AppRadius.mdAll,
        ),
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData>(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? brand : muted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>(
          (states) => textTheme.labelSmall?.copyWith(
            color: states.contains(WidgetState.selected) ? brand : muted,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: semantics.snackbarBg,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: semantics.snackbarText,
        ),
        actionTextColor: semantics.snackbarAction,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
        ),
        showDragHandle: true,
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xs,
        ),
      ),
    );
  }
}
