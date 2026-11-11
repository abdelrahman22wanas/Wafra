import 'package:flutter/material.dart';

import '../../../core/theme/portal_colors.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Shared layout for the pre-portal screens (login, TOTP, setup).
class PortalAuthScaffold extends StatelessWidget {
  const PortalAuthScaffold({
    required this.title,
    required this.subtitle,
    required this.child,
    required this.locale,
    required this.onLocaleChanged,
    this.maxWidth = 460,
    this.footer,
    super.key,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final Locale locale;
  final ValueChanged<Locale> onLocaleChanged;
  final double maxWidth;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 16, 0),
              child: Row(
                children: [
                  const Icon(
                    Icons.health_and_safety_outlined,
                    color: PortalColors.pine,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    l10n.portalAppTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: PortalColors.pine,
                    ),
                  ),
                  const Spacer(),
                  PopupMenuButton<Locale>(
                    tooltip: l10n.portalLanguage,
                    initialValue: locale,
                    onSelected: onLocaleChanged,
                    itemBuilder: (context) => [
                      PopupMenuItem<Locale>(
                        value: const Locale('ar'),
                        child: Text(l10n.portalLanguageArabic),
                      ),
                      PopupMenuItem<Locale>(
                        value: const Locale('en'),
                        child: Text(l10n.portalLanguageEnglish),
                      ),
                    ],
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.language, size: 20),
                        const SizedBox(width: 6),
                        Text(
                          locale.languageCode == 'ar'
                              ? l10n.portalLanguageArabic
                              : l10n.portalLanguageEnglish,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxWidth),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              title,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: PortalColors.ink,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              subtitle,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: PortalColors.muted,
                              ),
                            ),
                            const SizedBox(height: 24),
                            child,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (footer != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: footer,
              ),
          ],
        ),
      ),
    );
  }
}
