import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/env.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/url_utils.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/auth_providers.dart';

/// Phone login: Egyptian mobile entry with inline validation and the privacy
/// line. Sending the code moves to the OTP screen.
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  void _sendCode() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    ref.read(pendingPhoneProvider.notifier).set(_phoneController.text);
    context.go('/otp');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.semanticColors;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.xl,
            AppSpacing.xxl,
            AppSpacing.xl,
            AppSpacing.xxl,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: SvgPicture.asset(
                    'assets/logo/wafra_mark.svg',
                    width: 72,
                    height: 84,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  l10n.authWelcomeTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.authWelcomeSubtitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.outline,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                PhoneField(
                  controller: _phoneController,
                  autofocus: false,
                  onSubmitted: (_) => _sendCode(),
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton.icon(
                  onPressed: _sendCode,
                  icon: const Icon(Icons.sms_outlined),
                  label: Text(l10n.authSendOtp),
                ),
                if (Env.showDevOtpHint) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    l10n.authOtpDevHint,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.statusUnconfirmedText,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xxl),
                _PrivacyLine(l10n: l10n),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "By continuing you agree to our Privacy Policy" with an external link.
class _PrivacyLine extends StatelessWidget {
  const _PrivacyLine({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.outline,
    );
    final link = base?.copyWith(
      color: theme.colorScheme.primary,
      fontWeight: FontWeight.w600,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text('${l10n.authPrivacyPrefix} ', style: base),
          Semantics(
            link: true,
            child: InkWell(
              onTap: () => _openPrivacy(),
              child: Text(l10n.authPrivacyLink, style: link),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openPrivacy() async {
    final uri = Uri.tryParse(Env.privacyPolicyUrl);
    if (uri != null) {
      await openExternalUrl(uri);
    }
  }
}
