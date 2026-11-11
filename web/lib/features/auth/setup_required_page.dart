import 'package:flutter/material.dart';

import '../../core/config/portal_config.dart';
import '../../core/theme/portal_colors.dart';
import '../../l10n/generated/app_localizations.dart';
import 'widgets/portal_auth_scaffold.dart';
import 'widgets/portal_message_banner.dart';

/// Shown when the build-time Supabase defines are missing or invalid.
///
/// This screen is rendered before any auth client is created, so it makes no
/// network calls.
class SetupRequiredPage extends StatelessWidget {
  const SetupRequiredPage({
    required this.config,
    required this.locale,
    required this.onLocaleChanged,
    this.clientUnavailable = false,
    super.key,
  });

  final PortalConfig config;
  final Locale locale;
  final ValueChanged<Locale> onLocaleChanged;
  final bool clientUnavailable;

  static const String _command =
      'flutter run -d chrome --dart-define=SUPABASE_URL=http://127.0.0.1:54321 '
      '--dart-define=SUPABASE_PUBLISHABLE_KEY=<publishable-key>';

  String _issueMessage(AppLocalizations l10n, PortalConfigIssue issue) {
    return switch (issue) {
      PortalConfigIssue.missingUrl => l10n.portalAuthSetupMissingUrl,
      PortalConfigIssue.invalidUrl => l10n.portalAuthSetupInvalidUrl,
      PortalConfigIssue.missingKey => l10n.portalAuthSetupMissingKey,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final issues = config.issues;

    return PortalAuthScaffold(
      key: const Key('authSetupScreen'),
      title: l10n.portalAuthSetupTitle,
      subtitle: l10n.portalAuthSetupBody,
      locale: locale,
      onLocaleChanged: onLocaleChanged,
      maxWidth: 760,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final issue in issues) ...[
            PortalMessageBanner(
              message: _issueMessage(l10n, issue),
              tone: PortalBannerTone.warning,
            ),
            const SizedBox(height: 12),
          ],
          if (clientUnavailable) ...[
            PortalMessageBanner(
              message: l10n.portalAuthSetupClientUnavailable,
              tone: PortalBannerTone.error,
            ),
            const SizedBox(height: 12),
          ],
          Text(
            l10n.portalAuthSetupCommandLabel,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: PortalColors.muted,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: PortalColors.pineDeep,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const SelectableText(
              _command,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 13,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 20),
          PortalMessageBanner(
            message: l10n.portalAuthSetupNoServiceKey,
            tone: PortalBannerTone.warning,
          ),
        ],
      ),
    );
  }
}
