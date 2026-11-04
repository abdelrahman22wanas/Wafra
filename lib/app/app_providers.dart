import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// App-wide theme mode. In-memory only in Phase 1; persistence (shared prefs)
/// is deferred.
class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.system;

  void setMode(ThemeMode mode) => state = mode;
}

final themeModeProvider =
    NotifierProvider<ThemeModeController, ThemeMode>(ThemeModeController.new);

/// App locale. Phase 1 defaults to Arabic; switching is wired from Profile.
class LocaleController extends Notifier<Locale> {
  @override
  Locale build() => const Locale('ar');

  void setCode(String code) => state = Locale(code);
}

final localeProvider =
    NotifierProvider<LocaleController, Locale>(LocaleController.new);