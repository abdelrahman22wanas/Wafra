import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_providers.dart';
import '../../l10n/generated/app_localizations.dart';
import 'section_header.dart';

/// Arabic / English picker wired to [localeProvider]. When [showLabel] is true
/// a titled section header is rendered above the control.
class LanguageSwitcher extends ConsumerWidget {
  const LanguageSwitcher({super.key, this.showLabel = false});

  final bool showLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = ref.watch(localeProvider);

    final control = SegmentedButton<String>(
      segments: [
        ButtonSegment(value: 'ar', label: Text(l10n.languageArabic)),
        ButtonSegment(value: 'en', label: Text(l10n.languageEnglish)),
      ],
      selected: {locale.languageCode},
      onSelectionChanged: (selection) =>
          ref.read(localeProvider.notifier).setCode(selection.first),
    );

    if (!showLabel) {
      return control;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: l10n.profileLanguage),
        control,
      ],
    );
  }
}
