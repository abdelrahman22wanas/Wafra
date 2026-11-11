import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import 'auth_error_message.dart';
import 'portal_auth_controller.dart';
import 'widgets/portal_auth_scaffold.dart';
import 'widgets/portal_message_banner.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({
    required this.controller,
    required this.locale,
    required this.onLocaleChanged,
    super.key,
  });

  final PortalAuthController controller;
  final Locale locale;
  final ValueChanged<Locale> onLocaleChanged;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.controller.isBusy) {
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    widget.controller.signIn(
      email: _email.text,
      password: _password.text,
    );
  }

  String? _signOutMessage(AppLocalizations l10n) {
    return switch (widget.controller.signOutReason) {
      PortalSignOutReason.idleTimeout => l10n.portalAuthIdleSignedOut,
      PortalSignOutReason.absoluteTimeout => l10n.portalAuthSessionExpired,
      PortalSignOutReason.sessionUnverifiable =>
        l10n.portalAuthSessionUnverifiable,
      PortalSignOutReason.user => l10n.portalAuthSignedOut,
      null => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = widget.controller;
    final signOutMessage = _signOutMessage(l10n);

    return PortalAuthScaffold(
      key: const Key('authLoginScreen'),
      title: l10n.portalAuthSignInTitle,
      subtitle: l10n.portalAuthSignInSubtitle,
      locale: widget.locale,
      onLocaleChanged: widget.onLocaleChanged,
      footer: Text(
        l10n.portalAuthInviteOnly,
        textAlign: TextAlign.center,
        style: Theme.of(context)
            .textTheme
            .bodySmall
            ?.copyWith(color: Theme.of(context).colorScheme.outline),
      ),
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (signOutMessage != null) ...[
                PortalMessageBanner(
                  message: signOutMessage,
                  tone: switch (widget.controller.signOutReason) {
                    PortalSignOutReason.absoluteTimeout ||
                    PortalSignOutReason.sessionUnverifiable =>
                      PortalBannerTone.warning,
                    _ => PortalBannerTone.info,
                  },
                ),
                const SizedBox(height: 16),
              ],
              if (controller.error != null) ...[
                PortalMessageBanner(
                  message: portalAuthErrorMessage(l10n, controller.error),
                  tone: PortalBannerTone.error,
                ),
                const SizedBox(height: 16),
              ],
              TextFormField(
                key: const Key('loginEmail'),
                controller: _email,
                enabled: !controller.isBusy,
                autofocus: true,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.username],
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: l10n.portalAuthEmail,
                  border: const OutlineInputBorder(),
                ),
                validator: (value) {
                  final email = value?.trim() ?? '';
                  if (email.isEmpty) {
                    return l10n.portalAuthEmailRequired;
                  }
                  if (!email.contains('@') || email.startsWith('@')) {
                    return l10n.portalAuthEmailInvalid;
                  }
                  return null;
                },
                onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('loginPassword'),
                controller: _password,
                enabled: !controller.isBusy,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                decoration: InputDecoration(
                  labelText: l10n.portalAuthPassword,
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    tooltip: _obscurePassword
                        ? l10n.portalAuthPassword
                        : l10n.portalAuthPassword,
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () {
                      setState(() => _obscurePassword = !_obscurePassword);
                    },
                  ),
                ),
                validator: (value) {
                  if ((value ?? '').isEmpty) {
                    return l10n.portalAuthPasswordRequired;
                  }
                  return null;
                },
                onFieldSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 24),
              FilledButton(
                key: const Key('loginSubmit'),
                onPressed: controller.isBusy ? null : _submit,
                child: controller.isBusy
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          const SizedBox(width: 10),
                          Text(l10n.portalAuthSigningIn),
                        ],
                      )
                    : Text(l10n.portalAuthSignIn),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
