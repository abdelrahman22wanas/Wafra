import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utils/arabic_numbers.dart';

/// Six-box one-time-code input with auto-advance, paste support, an optional
/// 30-second resend countdown and a "change number" affordance.
///
/// [onCompleted] fires with the full 6-digit code (Western digits) once every
/// box is filled. Paste of a full code fills all boxes at once.
class OtpField extends StatefulWidget {
  const OtpField({
    super.key,
    required this.onCompleted,
    this.length = 6,
    this.autofocus = true,
    this.enabled = true,
    this.errorText,
    this.resendSeconds = 30,
    this.onResend,
    this.onChangeNumber,
    this.autoSubmit = true,
  });

  final int length;
  final bool autofocus;
  final bool enabled;
  final String? errorText;

  /// Seconds before the resend action becomes available (0 hides it).
  final int resendSeconds;
  final VoidCallback? onResend;
  final VoidCallback? onChangeNumber;

  /// Whether [onCompleted] fires automatically when the last box is filled.
  final bool autoSubmit;

  final ValueChanged<String> onCompleted;

  @override
  State<OtpField> createState() => _OtpFieldState();
}

class _OtpFieldState extends State<OtpField> {
  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focusNodes;
  Timer? _timer;
  int _secondsLeft = 0;

  static final RegExp _allowed = RegExp(r'[0-9٠-٩۰-۹]');

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(widget.length, (_) => TextEditingController());
    _focusNodes = List.generate(widget.length, (_) => FocusNode());
    _startTimer();
    if (widget.autofocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _focus(0));
    }
  }

  void _startTimer() {
    _secondsLeft = widget.resendSeconds;
    _timer?.cancel();
    if (widget.resendSeconds <= 0) {
      return;
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        return;
      }
      setState(() {
        _secondsLeft -= 1;
        if (_secondsLeft <= 0) {
          timer.cancel();
        }
      });
    });
  }

  void _focus(int index) {
    if (index < 0 || index >= widget.length) {
      return;
    }
    _focusNodes[index].requestFocus();
  }

  String get _code => _controllers.map((c) => c.text).join();

  void _emitIfComplete() {
    if (_controllers.every((c) => c.text.length == 1)) {
      widget.onCompleted(_code);
    }
  }

  void _onChanged(int index, String value) {
    final digits = toWesternDigits(value).replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      _controllers[index].text = '';
      return;
    }
    // Paste or fast typing: distribute across boxes from the current one.
    if (digits.length > 1) {
      var cursor = index;
      for (final digit in digits.split('')) {
        if (cursor >= widget.length) {
          break;
        }
        _controllers[cursor].text = digit;
        cursor += 1;
      }
      final next = cursor.clamp(0, widget.length);
      if (next < widget.length) {
        _focus(next);
      } else {
        _focusNodes.last.unfocus();
        if (widget.autoSubmit) {
          _emitIfComplete();
        }
      }
      setState(() {});
      return;
    }
    _controllers[index].text = digits;
    if (index < widget.length - 1) {
      _focus(index + 1);
    } else {
      _focusNodes[index].unfocus();
      if (widget.autoSubmit) {
        _emitIfComplete();
      }
    }
    setState(() {});
  }

  void _onKey(int index, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return;
    }
    if (event.logicalKey == LogicalKeyboardKey.backspace &&
        _controllers[index].text.isEmpty &&
        index > 0) {
      _controllers[index - 1].clear();
      _focus(index - 1);
      setState(() {});
    }
  }

  void _reset() {
    for (final controller in _controllers) {
      controller.clear();
    }
    _focus(0);
  }

  void _resend() {
    _reset();
    _startTimer();
    widget.onResend?.call();
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    final hasError = widget.errorText != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < widget.length; i++) ...[
                if (i > 0) const SizedBox(width: AppSpacing.sm),
                _OtpBox(
                  controller: _controllers[i],
                  focusNode: _focusNodes[i],
                  enabled: widget.enabled,
                  hasError: hasError,
                  onChanged: (value) => _onChanged(i, value),
                  onKey: (event) => _onKey(i, event),
                ),
              ],
            ],
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            widget.errorText!,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (widget.onChangeNumber != null)
              TextButton(
                onPressed: widget.enabled ? widget.onChangeNumber : null,
                child: Text(l10n.authChangeNumber),
              )
            else
              const SizedBox.shrink(),
            if (widget.resendSeconds > 0)
              TextButton(
                onPressed:
                    widget.enabled && _secondsLeft == 0 ? _resend : null,
                child: Text(
                  _secondsLeft == 0
                      ? l10n.authResend
                      : l10n.authResendIn(_secondsLeft),
                  style: TextStyle(
                    color: _secondsLeft == 0
                        ? theme.colorScheme.primary
                        : colors.statusUnconfirmed,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _OtpBox extends StatelessWidget {
  const _OtpBox({
    required this.controller,
    required this.focusNode,
    required this.enabled,
    required this.hasError,
    required this.onChanged,
    required this.onKey,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool enabled;
  final bool hasError;
  final ValueChanged<String> onChanged;
  final ValueChanged<KeyEvent> onKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    final borderColor = hasError
        ? theme.colorScheme.error
        : colors.hairline;

    return SizedBox(
      width: 48,
      height: 56,
      child: Focus(
        onKeyEvent: (node, event) {
          onKey(event);
          return KeyEventResult.ignored;
        },
        child: TextField(
          controller: controller,
          focusNode: focusNode,
          enabled: enabled,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          textDirection: TextDirection.ltr,
          style: theme.textTheme.headlineSmall,
          inputFormatters: [
            FilteringTextInputFormatter.allow(_OtpFieldState._allowed),
          ],
          decoration: InputDecoration(
            counterText: '',
            contentPadding: EdgeInsets.zero,
            enabledBorder: OutlineInputBorder(
              borderRadius: AppRadius.mdAll,
              borderSide: BorderSide(color: borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: AppRadius.mdAll,
              borderSide: BorderSide(
                color: hasError
                    ? theme.colorScheme.error
                    : theme.colorScheme.primary,
                width: 1.6,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: AppRadius.mdAll,
              borderSide: BorderSide(color: theme.colorScheme.error),
            ),
          ),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
