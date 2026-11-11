import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/theme/portal_colors.dart';
import '../../l10n/generated/app_localizations.dart';
import 'auth_error_message.dart';
import 'portal_auth_client.dart';
import 'portal_auth_controller.dart';
import 'widgets/portal_auth_scaffold.dart';
import 'widgets/portal_message_banner.dart';
import 'widgets/totp_code_form.dart';

class TotpEnrollmentPage extends StatefulWidget {
  const TotpEnrollmentPage({
    required this.controller,
    required this.locale,
    required this.onLocaleChanged,
    super.key,
  });

  final PortalAuthController controller;
  final Locale locale;
  final ValueChanged<Locale> onLocaleChanged;

  @override
  State<TotpEnrollmentPage> createState() => _TotpEnrollmentPageState();
}

class _TotpEnrollmentPageState extends State<TotpEnrollmentPage> {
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
    final enrollment = controller.enrollment;

    return PortalAuthScaffold(
      key: const Key('authEnrollmentScreen'),
      title: l10n.portalAuthTotpEnrollTitle,
      subtitle: l10n.portalAuthTotpEnrollBody,
      locale: widget.locale,
      onLocaleChanged: widget.onLocaleChanged,
      maxWidth: 520,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (controller.error != null) ...[
            PortalMessageBanner(
              message: controller.error == PortalAuthError.invalidCode
                  ? portalAuthErrorMessage(l10n, controller.error)
                  : l10n.portalAuthTotpEnrollmentFailed,
              tone: PortalBannerTone.error,
            ),
            const SizedBox(height: 16),
          ],
          if (enrollment == null && controller.isBusy) ...[
            const Center(child: CircularProgressIndicator()),
            const SizedBox(height: 12),
            Text(
              l10n.portalAuthTotpPreparing,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: PortalColors.muted),
            ),
          ] else if (enrollment == null) ...[
            FilledButton(
              key: const Key('totpRetry'),
              onPressed: controller.retryEnrollment,
              child: Text(l10n.portalAuthTotpRetry),
            ),
          ] else ...[
            Center(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: PortalColors.border),
                ),
                child: QrImageView(
                  data: enrollment.uri,
                  size: 200,
                  backgroundColor: Colors.white,
                  semanticsLabel: l10n.portalAuthTotpQrLabel,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              l10n.portalAuthTotpSecretLabel,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: PortalColors.muted,
                  ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: PortalColors.background,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: PortalColors.border),
              ),
              child: SelectableText(
                enrollment.secret,
                key: const Key('totpSecret'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 16,
                  letterSpacing: 1.5,
                  color: PortalColors.ink,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.portalAuthTotpSecretHint,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: PortalColors.muted,
                  ),
            ),
            const SizedBox(height: 24),
            TotpCodeForm(
              controller: _code,
              busy: controller.isBusy,
              onSubmit: controller.verifyEnrollment,
            ),
          ],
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
