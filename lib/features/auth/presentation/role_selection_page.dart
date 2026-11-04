import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../shared/models/enums.dart';
import '../application/auth_providers.dart';

/// After OTP, the user picks how they use Wafra: as a patient looking for a
/// medicine, or as a pharmacy that keeps stock up to date.
class RoleSelectionPage extends ConsumerStatefulWidget {
  const RoleSelectionPage({super.key});

  @override
  ConsumerState<RoleSelectionPage> createState() => _RoleSelectionPageState();
}

class _RoleSelectionPageState extends ConsumerState<RoleSelectionPage> {
  UserRole? _selected;
  bool _submitting = false;

  Future<void> _continue() async {
    final phone = ref.read(pendingPhoneProvider);
    final role = _selected;
    if (phone == null || role == null) {
      return;
    }
    setState(() => _submitting = true);
    await ref.read(authSessionProvider.notifier).signIn(
          rawPhone: phone,
          role: role,
        );
    ref.read(pendingPhoneProvider.notifier).clear();
    if (!mounted) {
      return;
    }
    context.go(role == UserRole.pharmacist ? '/pharmacy/pending' : '/');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.roleTitle,
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.roleSubtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    _RoleCard(
                      icon: Icons.person_search_outlined,
                      title: l10n.rolePatientTitle,
                      description: l10n.rolePatientDescription,
                      selected: _selected == UserRole.patient,
                      onTap: () =>
                          setState(() => _selected = UserRole.patient),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _RoleCard(
                      icon: Icons.local_pharmacy_outlined,
                      title: l10n.rolePharmacistTitle,
                      description: l10n.rolePharmacistDescription,
                      selected: _selected == UserRole.pharmacist,
                      onTap: () =>
                          setState(() => _selected = UserRole.pharmacist),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _selected == null || _submitting
                      ? null
                      : _continue,
                  child: Text(l10n.commonContinue),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.semanticColors;

    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.lgAll,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: AppRadius.lgAll,
            border: Border.all(
              color: selected ? theme.colorScheme.primary : colors.hairline,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.10),
                  borderRadius: AppRadius.mdAll,
                ),
                child: Icon(icon, color: theme.colorScheme.primary),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                Icon(
                  Icons.check_circle_rounded,
                  color: theme.colorScheme.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
