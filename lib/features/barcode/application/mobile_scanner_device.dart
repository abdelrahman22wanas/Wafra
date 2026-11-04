import 'package:flutter/widgets.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'scanner_device.dart';

/// Production [ScannerDevice] backed by `mobile_scanner`.
///
/// The camera is started manually (never on build) so the permission
/// explainer is always shown before the OS prompt.
class MobileScannerDevice implements ScannerDevice {
  MobileScannerDevice()
    : _controller = MobileScannerController(
        autoStart: false,
        facing: CameraFacing.back,
        formats: const [
          BarcodeFormat.ean13,
          BarcodeFormat.ean8,
          BarcodeFormat.upcA,
          BarcodeFormat.code128,
        ],
      );

  final MobileScannerController _controller;
  bool _disposed = false;

  @override
  Widget buildPreview({required ValueChanged<String> onDetect}) {
    return MobileScanner(
      controller: _controller,
      fit: BoxFit.cover,
      onDetect: (capture) {
        for (final barcode in capture.barcodes) {
          final raw = barcode.rawValue;
          if (raw != null && raw.isNotEmpty) {
            onDetect(raw);
            return;
          }
        }
      },
    );
  }

  @override
  Future<ScannerStatus> start() async {
    if (_disposed) return ScannerStatus.unavailable;
    try {
      await _controller.start();
    } on MobileScannerException catch (error) {
      return _statusFor(error.errorCode);
    } catch (_) {
      return ScannerStatus.unavailable;
    }
    final error = _controller.value.error;
    if (error != null) {
      return _statusFor(error.errorCode);
    }
    return _controller.value.isRunning
        ? ScannerStatus.ready
        : ScannerStatus.unavailable;
  }

  ScannerStatus _statusFor(MobileScannerErrorCode code) => switch (code) {
    MobileScannerErrorCode.permissionDenied => ScannerStatus.permissionDenied,
    _ => ScannerStatus.unavailable,
  };

  @override
  Future<void> stop() async {
    if (_disposed) return;
    await _controller.stop();
  }

  @override
  Future<void> toggleTorch() async {
    if (_disposed) return;
    await _controller.toggleTorch();
  }

  @override
  bool get torchOn => !_disposed && _controller.value.torchState == TorchState.on;

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _controller.dispose();
  }
}
