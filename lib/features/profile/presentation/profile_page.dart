import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_providers.dart';
import '../../../core/config/env.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/url_utils.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/application/auth_providers.dart';
import '../../auth/domain/auth_session.dart';

/// Profile tab: account, security, appearance and language settings.
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(authSessionProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.profileTitle)),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.xl,
          AppSpacing.lg,
          AppSpacing.xl,
          AppSpacing.xxl,
        ),
        children: [
          _AccountCard(session: session),
          const SizedBox(height: AppSpacing.xl),
          const _AppearanceCard(),
          const SizedBox(height: AppSpacing.lg),
          const LanguageSwitcher(showLabel: true),
          if (session?.isPharmacist != true) ...[
            const SizedBox(height: AppSpacing.xl),
            const _SavedCard(),
            const SizedBox(height: AppSpacing.xl),
            const _BarcodeLinksCard(),
          ],
          const SizedBox(height: AppSpacing.xl),
          const _DataCard(),
          if (session != null) ...[
            const SizedBox(height: AppSpacing.xl),
            OutlinedButton.icon(
              onPressed: () => ref.read(authSessionProvider.notifier).signOut(),
              icon: const Icon(Icons.logout),
              label: Text(l10n.authLogout),
            ),
          ],
        ],
      ),
    );
  }
}

/// Greeting + sign-in prompt when signed out, or phone + role when signed in.
class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.session});

  final AuthSession? session;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final auth = session;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: context.semanticColors.hairline),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            child: Icon(
              auth?.isPharmacist == true
                  ? Icons.local_pharmacy_outlined
                  : Icons.person_outline,
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: auth != null
                  ? [
                      Text(
                        l10n.profileSignedInAs(auth.phone),
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        auth.isPharmacist
                            ? l10n.authRolePharmacist
                            : l10n.rolePatientTitle,
                        style: theme.textTheme.bodySmall,
                      ),
                    ]
                  : [
                      Text(
                        l10n.profileGuest,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        l10n.authWelcomeSubtitle,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
            ),
          ),
        ],
      ),
    );
  }
}

/// System / light / dark picker.
class _AppearanceCard extends ConsumerWidget {
  const _AppearanceCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final mode = ref.watch(themeModeProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: l10n.profileTheme),
        SegmentedButton<ThemeMode>(
          segments: [
            ButtonSegment(
              value: ThemeMode.system,
              icon: const Icon(Icons.brightness_auto_outlined),
              label: Text(l10n.themeModeSystem),
            ),
            ButtonSegment(
              value: ThemeMode.light,
              icon: const Icon(Icons.light_mode_outlined),
              label: Text(l10n.themeModeLight),
            ),
            ButtonSegment(
              value: ThemeMode.dark,
              icon: const Icon(Icons.dark_mode_outlined),
              label: Text(l10n.themeModeDark),
            ),
          ],
          selected: {mode},
          onSelectionChanged: (selection) =>
              ref.read(themeModeProvider.notifier).setMode(selection.first),
        ),
      ],
    );
  }
}

/// Entry point to the personal barcode → medicine links (device only).
class _BarcodeLinksCard extends StatelessWidget {
  const _BarcodeLinksCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: l10n.barcodeLinksTitle),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.qr_code_2_rounded),
          title: Text(l10n.profileBarcodeLinks),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.push('/barcode-links'),
        ),
      ],
    );
  }
}

/// Entry point to the locally saved medicines and pharmacies.
class _SavedCard extends StatelessWidget {
  const _SavedCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: l10n.savedTitle),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.bookmark_border_rounded),
          title: Text(l10n.profileSaved),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.push('/saved'),
        ),
      ],
    );
  }
}

/// Privacy policy link and the mock delete-account action.
class _DataCard extends ConsumerWidget {
  const _DataCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: l10n.profileDataAndPrivacy),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.privacy_tip_outlined),
          title: Text(l10n.authPrivacyLink),
          trailing: const Icon(Icons.open_in_new),
          onTap: () {
            final uri = Uri.tryParse(Env.privacyPolicyUrl);
            if (uri != null) {
              openExternalUrl(uri);
            }
          },
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.storage_outlined),
          title: Text(l10n.medicineDataAndSources),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.push('/about'),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            Icons.delete_outline,
            color: theme.colorScheme.error,
          ),
          title: Text(
            l10n.profileDeleteAccount,
            style: TextStyle(color: theme.colorScheme.error),
          ),
          onTap: () => _confirmDelete(context, ref),
        ),
      ],
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.profileDeleteAccountTitle),
        content: Text(l10n.profileDeleteAccountBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(authSessionProvider.notifier).deleteAccount();
    }
  }
}
