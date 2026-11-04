import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../config/constants.dart';
import '../theme/app_spacing.dart';
import '../utils/arabic_numbers.dart';
import '../utils/validators.dart';

/// Egyptian mobile input: fixed `+20` prefix, 11 local digits starting
/// 010/011/012/015, inline validation and Arabic-Indic digit support.
///
/// The controller always holds the raw user text (Western or Arabic-Indic
/// digits plus separators). Use [normalizeEgyptianPhone] on the value when it
/// is submitted; Arabic-Indic digits are converted as the user types so the
/// field displays familiar Western digits.
class PhoneField extends StatelessWidget {
  const PhoneField({
    super.key,
    required this.controller,
    this.autofocus = false,
    this.enabled = true,
    this.onChanged,
    this.onSubmitted,
    this.errorText,
    this.textInputAction = TextInputAction.done,
  });

  final TextEditingController controller;
  final bool autofocus;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  /// External error override (e.g. from a failed request). When null the field
  /// validates inline via the form.
  final String? errorText;
  final TextInputAction textInputAction;

  static final RegExp _allowed = RegExp(r'[0-9٠-٩۰-۹ ]');

  static String? validate(AppLocalizations l10n, String? value) {
    final raw = value ?? '';
    if (raw.trim().isEmpty) {
      return l10n.authPhoneRequired;
    }
    if (!isValidEgyptianMobile(raw)) {
      return l10n.authInvalidPhone;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return TextFormField(
      controller: controller,
      enabled: enabled,
      autofocus: autofocus,
      keyboardType: TextInputType.phone,
      textInputAction: textInputAction,
      autofillHints: const [AutofillHints.telephoneNumber],
      textDirection: TextDirection.ltr,
      maxLength: 11,
      inputFormatters: [
        FilteringTextInputFormatter.allow(_allowed),
        _ArabicToWesternFormatter(),
      ],
      decoration: InputDecoration(
        labelText: l10n.authPhoneLabel,
        hintText: l10n.authPhoneHint,
        errorText: errorText,
        counterText: '',
        prefixIcon: Padding(
          padding: const EdgeInsetsDirectional.only(
            start: AppSpacing.lg,
            end: AppSpacing.sm,
            top: 15,
          ),
          child: Text(
            kEgyptCountryCode,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
      ),
      validator: (value) => validate(l10n, value),
      onChanged: onChanged,
      onFieldSubmitted: onSubmitted,
    );
  }
}

/// Rewrites Arabic-Indic digits to Western as the user types so the field is
/// always readable and [normalizeEgyptianPhone] stays simple.
class _ArabicToWesternFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (!hasArabicIndicDigits(newValue.text)) {
      return newValue;
    }
    return newValue.copyWith(text: toWesternDigits(newValue.text));
  }
}
