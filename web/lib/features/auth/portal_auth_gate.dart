import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../directory/portal_directory_client.dart';
import '../approvals/portal_approvals_client.dart';
import '../catalogue/portal_catalogue_client.dart';
import '../curation/portal_curation_client.dart';
import '../dashboard/portal_dashboard_client.dart';
import '../exports/portal_exports_client.dart';
import '../shell/portal_shell.dart';
import 'login_page.dart';
import 'portal_access_page.dart';
import 'portal_auth_controller.dart';
import 'totp_challenge_page.dart';
import 'totp_enrollment_page.dart';

/// Routes between login, TOTP and the portal shell.
///
/// The shell is only built for [PortalAuthStage.ready], which the controller
/// sets after Supabase reports `aal2`.
class PortalAuthGate extends StatelessWidget {
  const PortalAuthGate({
    required this.controller,
    required this.locale,
    required this.onLocaleChanged,
    this.directoryClient,
    this.approvalsClient,
    this.catalogueClient,
    this.curationClient,
    this.dashboardClient,
    this.exportsClient,
    super.key,
  });

  final PortalAuthController controller;
  final Locale locale;
  final ValueChanged<Locale> onLocaleChanged;
  final PortalDirectoryClient? directoryClient;
  final PortalApprovalsClient? approvalsClient;
  final PortalCatalogueClient? catalogueClient;
  final PortalCurationClient? curationClient;
  final PortalDashboardClient? dashboardClient;
  final PortalExportsClient? exportsClient;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return switch (controller.stage) {
          PortalAuthStage.starting => const AuthStartingPage(),
          PortalAuthStage.signedOut => LoginPage(
            controller: controller,
            locale: locale,
            onLocaleChanged: onLocaleChanged,
          ),
          PortalAuthStage.enrollmentRequired => TotpEnrollmentPage(
            controller: controller,
            locale: locale,
            onLocaleChanged: onLocaleChanged,
          ),
          PortalAuthStage.challengeRequired => TotpChallengePage(
            controller: controller,
            locale: locale,
            onLocaleChanged: onLocaleChanged,
          ),
          PortalAuthStage.noAccess => PortalAccessPage(
            controller: controller,
            locale: locale,
            onLocaleChanged: onLocaleChanged,
            retryable: false,
          ),
          PortalAuthStage.accessCheckFailed => PortalAccessPage(
            controller: controller,
            locale: locale,
            onLocaleChanged: onLocaleChanged,
            retryable: true,
          ),
          PortalAuthStage.ready => Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (_) => controller.recordActivity(),
            child: PortalShell(
              locale: locale,
              directoryClient: directoryClient,
              approvalsClient: approvalsClient,
              catalogueClient: catalogueClient,
              curationClient: curationClient,
              dashboardClient: dashboardClient,
              exportsClient: exportsClient,
              onLocaleChanged: onLocaleChanged,
              userEmail: controller.email,
              idleWarning: controller.idleWarning,
              onStaySignedIn: controller.recordActivity,
              onSignOut: () {
                controller.signOut(reason: PortalSignOutReason.user);
              },
              onBeforeNavigate: controller.checkSession,
              onActivity: controller.recordActivity,
            ),
          ),
        };
      },
    );
  }
}

class AuthStartingPage extends StatelessWidget {
  const AuthStartingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      key: const Key('authStartingScreen'),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(l10n.portalAuthStarting),
          ],
        ),
      ),
    );
  }
}
