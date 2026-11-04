import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/env.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/arabic_numbers.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/auth_providers.dart';

/// Six-digit OTP entry. The field auto-submits on completion; the mock code
/// comes from [Env.devOtpCode]. On success the flow moves to role selection.
class OtpPage extends ConsumerStatefulWidget {
  const OtpPage({super.key});

  @override
  ConsumerState<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends ConsumerState<OtpPage> {
  String? _error;

  void _verify(String code) {
    final l10n = AppLocalizations.of(context);
    final normalized = toWesternDigits(code.trim());
    if (!isValidOtp(normalized)) {
      setState(() => _error = l10n.authInvalidOtp);
      return;
    }
    if (normalized != Env.devOtpCode) {
      setState(() => _error = l10n.authWrongOtp);
      return;
    }
    setState(() => _error = null);
    context.go('/role');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final phone = ref.watch(pendingPhoneProvider);

    if (phone == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.go('/login');
        }
      });
      return const Scaffold(body: SizedBox.shrink());
    }

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.xl,
            AppSpacing.lg,
            AppSpacing.xl,
            AppSpacing.xxl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                Icons.mark_email_read_outlined,
                size: 48,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(l10n.authOtpTitle, style: theme.textTheme.headlineSmall),
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.authOtpSubtitle(phone),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              OtpField(
                errorText: _error,
                onChangeNumber: () {
                  ref.read(pendingPhoneProvider.notifier).clear();
                  context.go('/login');
                },
                onResend: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.authOtpResent)),
                  );
                },
                onCompleted: _verify,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
