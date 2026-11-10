import 'package:flutter/material.dart';

import 'core/theme/portal_theme.dart';
import 'features/shell/portal_shell.dart';
import 'l10n/generated/app_localizations.dart';

/// Root of the Wafra admin web portal.
///
/// The shell is intentionally backend-free in this stage. No Supabase client
/// is created and no network calls are made.
class WafraAdminApp extends StatefulWidget {
  const WafraAdminApp({super.key});

  @override
  State<WafraAdminApp> createState() => _WafraAdminAppState();
}

class _WafraAdminAppState extends State<WafraAdminApp> {
  Locale _locale = const Locale('ar');

  void _changeLocale(Locale locale) {
    setState(() => _locale = locale);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).portalAppTitle,
      debugShowCheckedModeBanner: false,
      locale: _locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: PortalTheme.light(),
      home: PortalShell(
        locale: _locale,
        onLocaleChanged: _changeLocale,
      ),
    );
  }
}
