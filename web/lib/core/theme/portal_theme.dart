import 'package:flutter/material.dart';

import 'portal_colors.dart';

/// Minimal light theme for the admin portal shell.
class PortalTheme {
  const PortalTheme._();

  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: PortalColors.pine,
      onPrimary: Colors.white,
      secondary: PortalColors.signal,
      onSecondary: PortalColors.onSignal,
      surface: PortalColors.surface,
      onSurface: PortalColors.ink,
      error: PortalColors.red,
      onError: Colors.white,
      outline: PortalColors.border,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: PortalColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: PortalColors.surface,
        foregroundColor: PortalColors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 1,
      ),
      navigationRailTheme: const NavigationRailThemeData(
        backgroundColor: PortalColors.surface,
        indicatorColor: PortalColors.statusInBg,
        selectedIconTheme: IconThemeData(color: PortalColors.pine),
        selectedLabelTextStyle: TextStyle(
          color: PortalColors.pine,
          fontWeight: FontWeight.w700,
        ),
        unselectedIconTheme: IconThemeData(color: PortalColors.muted),
        unselectedLabelTextStyle: TextStyle(color: PortalColors.muted),
      ),
      dividerTheme: const DividerThemeData(
        color: PortalColors.border,
        thickness: 1,
        space: 1,
      ),
      cardTheme: const CardThemeData(
        color: PortalColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: PortalColors.border),
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
    );
  }
}
