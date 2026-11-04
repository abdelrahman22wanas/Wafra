import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/barcode_providers.dart';
import '../application/scanner_device.dart';
import '../domain/barcode.dart';
import 'barcode_unknown_sheet.dart';

/// Full-screen barcode scanner. The camera is only started after the user
/// allows it; manual entry always stays available. A scanned code opens the
/// medicine it is linked to on this device, or offers to search/link it — it is
/// never guessed.
class BarcodeScannerPage extends ConsumerStatefulWidget {
  const BarcodeScannerPage({super.key});

  @override
  ConsumerState<BarcodeScannerPage> createState() => _BarcodeScannerPageState();
}

class _BarcodeScannerPageState extends ConsumerState<BarcodeScannerPage>
    with WidgetsBindingObserver {
  late final ScannerDevice _device;
  final TextEditingController _manualController = TextEditingController();
  final BarcodeDeduplicator _dedupe = BarcodeDeduplicator();

  bool _wantCamera = false;
  bool _handling = false;
  bool _manualError = false;
  bool _cameraUnavailable = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _device = ref.read(scannerDeviceFactoryProvider)();
    if (ref.read(cameraAccessProvider) == CameraAccess.granted) {
      _wantCamera = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_startCamera());
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _manualController.dispose();
    unawaited(_device.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_wantCamera || ref.read(cameraAccessProvider) != CameraAccess.granted) {
      return;
    }
    if (state == AppLifecycleState.resumed) {
      unawaited(_device.start());
    } else {
      unawaited(_device.stop());
    }
  }

  Future<void> _startCamera() async {
    final status = await _device.start();
    if (!mounted) return;
    switch (status) {
      case ScannerStatus.ready:
        ref.read(cameraAccessProvider.notifier).markGranted();
        setState(() => _cameraUnavailable = false);
      case ScannerStatus.permissionDenied:
        ref.read(cameraAccessProvider.notifier).markDenied();
      case ScannerStatus.unavailable:
        setState(() => _cameraUnavailable = true);
    }
  }

  void _allowCamera() {
    setState(() => _wantCamera = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_startCamera());
    });
  }

  void _openSettings() {
    unawaited(ref.read(openAppSettingsProvider)());
  }

  Future<void> _toggleTorch() async {
    await _device.toggleTorch();
    if (mounted) setState(() {});
  }

  void _onDetect(String raw) {
    final code = normalizeBarcode(raw);
    if (code == null) return;
    if (_dedupe.isDuplicate(code, DateTime.now())) return;
    unawaited(_resolve(code));
  }

  void _submitManual() {
    final code = normalizeBarcode(_manualController.text);
    if (code == null) {
      setState(() => _manualError = true);
      return;
    }
    setState(() => _manualError = false);
    _dedupe.reset();
    unawaited(_resolve(code));
  }

  Future<void> _resolve(String code) async {
    if (_handling || !mounted) return;
    _handling = true;
    unawaited(HapticFeedback.lightImpact());
    await _device.stop();
    if (!mounted) {
      _handling = false;
      return;
    }

    final l10n = AppLocalizations.of(context);
    final link = (await ref.read(barcodeLinksProvider.future))[code];
    if (!mounted) {
      _handling = false;
      return;
    }

    if (link != null) {
      _announce(l10n.barcodeFoundAnnounce);
      await context.push('/medicine/${link.productId}?linked=1');
      _resumeCamera();
      _handling = false;
      return;
    }

    _announce(l10n.barcodeNotRecognisedAnnounce);
    final action = await BarcodeUnknownSheet.show(context, barcode: code);
    if (!mounted) {
      _handling = false;
      return;
    }
    switch (action) {
      case BarcodeUnknownAction.search:
        context.go('/search');
      case BarcodeUnknownAction.link:
        await context.push('/barcode-link?code=$code');
        _resumeCamera();
      case null:
        _resumeCamera();
    }
    _handling = false;
  }

  void _resumeCamera() {
    if (!mounted) return;
    if (_wantCamera && ref.read(cameraAccessProvider) == CameraAccess.granted) {
      unawaited(_device.start());
    }
  }

  void _announce(String message) {
    SemanticsService.sendAnnouncement(
      View.of(context),
      message,
      Directionality.of(context),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final access = ref.watch(cameraAccessProvider);
    final showPreview = _wantCamera && access != CameraAccess.denied;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          tooltip: l10n.barcodeClose,
          onPressed: () => context.pop(),
          icon: const Icon(Icons.close_rounded),
        ),
        actions: [
          if (showPreview && !_cameraUnavailable)
            IconButton(
              tooltip: _device.torchOn
                  ? l10n.barcodeTorchOff
                  : l10n.barcodeTorchOn,
              onPressed: _toggleTorch,
              icon: Icon(
                _device.torchOn
                    ? Icons.flashlight_off_rounded
                    : Icons.flashlight_on_rounded,
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: showPreview && !_cameraUnavailable
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      _device.buildPreview(onDetect: _onDetect),
                      const _ScanWindowOverlay(),
                    ],
                  )
                : _StatusArea(
                    access: access,
                    cameraUnavailable: _cameraUnavailable,
                    onAllow: _allowCamera,
                    onOpenSettings: _openSettings,
                  ),
          ),
          _ManualEntryBar(
            controller: _manualController,
            error: _manualError,
            onSubmit: _submitManual,
          ),
        ],
      ),
    );
  }
}

/// Explainer / denied / unavailable card shown instead of the preview.
class _StatusArea extends StatelessWidget {
  const _StatusArea({
    required this.access,
    required this.cameraUnavailable,
    required this.onAllow,
    required this.onOpenSettings,
  });

  final CameraAccess access;
  final bool cameraUnavailable;
  final VoidCallback onAllow;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    final Widget card;
    if (cameraUnavailable) {
      card = _CameraErrorCard(
        title: l10n.barcodeCameraErrorTitle,
        message: l10n.barcodeCameraErrorBody,
      );
    } else if (access == CameraAccess.denied) {
      card = PermissionExplainer(
        icon: Icons.photo_camera_outlined,
        title: l10n.barcodePermissionTitle,
        denied: true,
        deniedBody: l10n.barcodePermissionDeniedHint,
        enableLabel: l10n.barcodePermissionEnable,
        onAllow: onOpenSettings,
        onNotNow: null,
      );
    } else {
      card = PermissionExplainer(
        icon: Icons.photo_camera_outlined,
        title: l10n.barcodePermissionTitle,
        body: l10n.barcodePermissionBody,
        allowLabel: l10n.barcodePermissionAllow,
        onAllow: onAllow,
        onNotNow: null,
      );
    }

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              card,
              const SizedBox(height: AppSpacing.lg),
              Text(
                l10n.barcodeManualHint,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CameraErrorCard extends StatelessWidget {
  const _CameraErrorCard({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.semanticColors;
    return Container(
      padding: AppSpacing.card,
      decoration: BoxDecoration(
        color: colors.cardSurface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.no_photography_outlined, color: colors.warningText),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(title, style: theme.textTheme.titleMedium),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(message, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}

/// Manual barcode entry. Always available, even when the camera is unavailable.
class _ManualEntryBar extends StatelessWidget {
  const _ManualEntryBar({
    required this.controller,
    required this.error,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final bool error;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surface,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.xl,
          AppSpacing.md,
          AppSpacing.xl,
          AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.barcodeManualLabel, style: theme.textTheme.labelLarge),
            const SizedBox(height: AppSpacing.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => onSubmit(),
                    decoration: InputDecoration(
                      hintText: l10n.barcodeManualPlaceholder,
                      errorText: error ? l10n.barcodeManualInvalid : null,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                FilledButton(
                  onPressed: onSubmit,
                  child: Text(l10n.barcodeManualSubmit),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Camera overlay: a darkened scrim with a clear scan window and the hint.
class _ScanWindowOverlay extends StatelessWidget {
  const _ScanWindowOverlay();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.semanticColors;
    final theme = Theme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final window = _scanWindowRect(size);
        return Semantics(
          liveRegion: false,
          label: l10n.barcodeScanHint,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: _ScanWindowPainter(
                  scrim: colors.scannerScrim,
                  frame: colors.scannerOnScrim,
                  window: window,
                ),
              ),
              PositionedDirectional(
                start: 0,
                end: 0,
                top: window.bottom + AppSpacing.lg,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                  child: Text(
                    l10n.barcodeScanHint,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.scannerOnScrim,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The clear window, slightly above the vertical centre.
Rect _scanWindowRect(Size size) {
  final width = math.min(size.width * 0.72, 300.0);
  final height = width * 0.62;
  final left = (size.width - width) / 2;
  final top = size.height * 0.5 - height / 2 - size.height * 0.08;
  return Rect.fromLTWH(left, top, width, height);
}

class _ScanWindowPainter extends CustomPainter {
  const _ScanWindowPainter({
    required this.scrim,
    required this.frame,
    required this.window,
  });

  final Color scrim;
  final Color frame;
  final Rect window;

  @override
  void paint(Canvas canvas, Size size) {
    const radius = Radius.circular(AppRadius.md);
    final rrect = RRect.fromRectAndRadius(window, radius);
    final path = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(rrect)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, Paint()..color = scrim);
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = frame,
    );
  }

  @override
  bool shouldRepaint(_ScanWindowPainter oldDelegate) =>
      oldDelegate.scrim != scrim ||
      oldDelegate.frame != frame ||
      oldDelegate.window != window;
}
