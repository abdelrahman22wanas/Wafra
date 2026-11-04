import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../l10n/generated/app_localizations.dart';
import 'app_providers.dart';
import 'router/app_router.dart';

/// Root widget. Handles routing, theming and localization.
class WafraApp extends ConsumerWidget {
  const WafraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(goRouterProvider);
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);
    final isArabic = locale.languageCode == 'ar';

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'Wafra',
      theme: AppTheme.light(arabic: isArabic),
      darkTheme: AppTheme.dark(arabic: isArabic),
      themeMode: themeMode,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: router,
    );
  }
}