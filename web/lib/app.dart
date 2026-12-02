import 'dart:async';

import 'package:flutter/material.dart';

import 'core/config/portal_config.dart';
import 'core/theme/portal_theme.dart';
import 'features/auth/portal_auth_client.dart';
import 'features/auth/portal_auth_controller.dart';
import 'features/auth/portal_auth_gate.dart';
import 'features/auth/portal_clock.dart';
import 'features/auth/setup_required_page.dart';
import 'features/directory/portal_directory_client.dart';
import 'features/approvals/portal_approvals_client.dart';
import 'features/catalogue/portal_catalogue_client.dart';
import 'features/curation/portal_curation_client.dart';
import 'features/dashboard/portal_dashboard_client.dart';
import 'features/exports/portal_exports_client.dart';
import 'l10n/generated/app_localizations.dart';

/// Root of the Wafra admin web portal.
///
/// The auth controller is created only when the build-time configuration is
/// complete and an auth client was supplied. Otherwise the setup screen is
/// shown and no network calls are made.
class WafraAdminApp extends StatefulWidget {
  const WafraAdminApp({
    super.key,
    this.config = const PortalConfig.fromEnvironment(),
    this.authClient,
    this.directoryClient,
    this.approvalsClient,
    this.catalogueClient,
    this.curationClient,
    this.dashboardClient,
    this.exportsClient,
    this.clock = const SystemPortalClock(),
  });

  final PortalConfig config;
  final PortalAuthClient? authClient;
  final PortalDirectoryClient? directoryClient;
  final PortalApprovalsClient? approvalsClient;
  final PortalCatalogueClient? catalogueClient;
  final PortalCurationClient? curationClient;
  final PortalDashboardClient? dashboardClient;
  final PortalExportsClient? exportsClient;
  final PortalClock clock;

  @override
  State<WafraAdminApp> createState() => _WafraAdminAppState();
}

class _WafraAdminAppState extends State<WafraAdminApp> {
  Locale _locale = const Locale('ar');
  PortalAuthController? _authController;

  @override
  void initState() {
    super.initState();
    final authClient = widget.authClient;
    if (widget.config.isConfigured && authClient != null) {
      final controller = PortalAuthController(
        client: authClient,
        clock: widget.clock,
      );
      _authController = controller;
      unawaited(controller.initialize());
    }
  }

  @override
  void dispose() {
    _authController?.dispose();
    super.dispose();
  }

  void _changeLocale(Locale locale) {
    setState(() => _locale = locale);
  }

  @override
  Widget build(BuildContext context) {
    final controller = _authController;

    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).portalAppTitle,
      debugShowCheckedModeBanner: false,
      locale: _locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: PortalTheme.light(),
      home: controller == null
          ? SetupRequiredPage(
              config: widget.config,
              locale: _locale,
              onLocaleChanged: _changeLocale,
              clientUnavailable: widget.config.isConfigured,
            )
          : PortalAuthGate(
              controller: controller,
              directoryClient: widget.directoryClient,
              approvalsClient: widget.approvalsClient,
              catalogueClient: widget.catalogueClient,
              curationClient: widget.curationClient,
              dashboardClient: widget.dashboardClient,
              exportsClient: widget.exportsClient,
              locale: _locale,
              onLocaleChanged: _changeLocale,
            ),
    );
  }
}
