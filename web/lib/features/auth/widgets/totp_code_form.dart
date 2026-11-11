import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/generated/app_localizations.dart';

/// Shared six-digit TOTP field and submit button.
class TotpCodeForm extends StatefulWidget {
  const TotpCodeForm({
    required this.controller,
    required this.busy,
    required this.onSubmit,
    super.key,
  });

  final TextEditingController controller;
  final bool busy;
  final ValueChanged<String> onSubmit;

  @override
  State<TotpCodeForm> createState() => _TotpCodeFormState();
}

class _TotpCodeFormState extends State<TotpCodeForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  void _submit() {
    if (widget.busy) {
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    widget.onSubmit(widget.controller.text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            key: const Key('totpCode'),
            controller: widget.controller,
            enabled: !widget.busy,
            autofocus: true,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            decoration: InputDecoration(
              labelText: l10n.portalAuthTotpCode,
              border: const OutlineInputBorder(),
              counterText: '',
            ),
            maxLength: 6,
            validator: (value) {
              final code = value?.trim() ?? '';
              if (code.isEmpty) {
                return l10n.portalAuthCodeRequired;
              }
              if (code.length != 6) {
                return l10n.portalAuthCodeInvalidLength;
              }
              return null;
            },
            onFieldSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('totpVerify'),
            onPressed: widget.busy ? null : _submit,
            child: widget.busy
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
                      Text(l10n.portalAuthTotpVerifying),
                    ],
                  )
                : Text(l10n.portalAuthTotpVerify),
          ),
        ],
      ),
    );
  }
}
