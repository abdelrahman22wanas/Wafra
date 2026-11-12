import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import 'portal_auth_controller.dart';
import 'widgets/portal_auth_scaffold.dart';

/// Shown when `portal_me` refuses the session or cannot be reached.
///
/// The screen is deliberately neutral: it does not distinguish a missing
/// portal user, an inactive user or a permission refusal. Only a retryable
/// network/server failure gets a retry action.
class PortalAccessPage extends StatelessWidget {
  const PortalAccessPage({
    required this.controller,
    required this.locale,
    required this.onLocaleChanged,
    required this.retryable,
    super.key,
  });

  final PortalAuthController controller;
  final Locale locale;
  final ValueChanged<Locale> onLocaleChanged;
  final bool retryable;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final busy = controller.isBusy;

    return PortalAuthScaffold(
      key: Key(retryable ? 'authAccessErrorScreen' : 'authNoAccessScreen'),
      title: retryable
          ? l10n.portalAuthAccessErrorTitle
          : l10n.portalAuthNoAccessTitle,
      subtitle: retryable
          ? l10n.portalAuthAccessErrorBody
          : l10n.portalAuthNoAccessBody,
      locale: locale,
      onLocaleChanged: onLocaleChanged,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (retryable) ...[
            FilledButton(
              key: const Key('accessRetry'),
              onPressed: busy ? null : controller.retryAccessCheck,
              child: busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.portalAuthAccessRetry),
            ),
            const SizedBox(height: 12),
          ],
          OutlinedButton(
            key: const Key('noAccessSignOut'),
            onPressed: busy
                ? null
                : () => controller.signOut(reason: PortalSignOutReason.user),
            child: Text(l10n.portalAuthSignOut),
          ),
        ],
      ),
    );
  }
}
