import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import 'auth_error_message.dart';
import 'portal_auth_controller.dart';
import 'widgets/portal_auth_scaffold.dart';
import 'widgets/portal_message_banner.dart';
import 'widgets/totp_code_form.dart';

class TotpChallengePage extends StatefulWidget {
  const TotpChallengePage({
    required this.controller,
    required this.locale,
    required this.onLocaleChanged,
    super.key,
  });

  final PortalAuthController controller;
  final Locale locale;
  final ValueChanged<Locale> onLocaleChanged;

  @override
  State<TotpChallengePage> createState() => _TotpChallengePageState();
}

class _TotpChallengePageState extends State<TotpChallengePage> {
  final TextEditingController _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = widget.controller;

    return PortalAuthScaffold(
      key: const Key('authChallengeScreen'),
      title: l10n.portalAuthTotpChallengeTitle,
      subtitle: l10n.portalAuthTotpChallengeBody,
      locale: widget.locale,
      onLocaleChanged: widget.onLocaleChanged,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (controller.error != null) ...[
            PortalMessageBanner(
              message: portalAuthErrorMessage(l10n, controller.error),
              tone: PortalBannerTone.error,
            ),
            const SizedBox(height: 16),
          ],
          TotpCodeForm(
            controller: _code,
            busy: controller.isBusy,
            onSubmit: controller.verifyChallenge,
          ),
          const SizedBox(height: 20),
          TextButton(
            key: const Key('authSignOut'),
            onPressed: controller.isBusy
                ? null
                : () => controller.signOut(
                      reason: PortalSignOutReason.user,
                    ),
            child: Text(l10n.portalAuthUseDifferentAccount),
          ),
        ],
      ),
    );
  }
}
