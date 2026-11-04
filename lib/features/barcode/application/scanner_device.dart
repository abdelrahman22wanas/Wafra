import 'package:flutter/widgets.dart';

/// Outcome of bringing the camera up.
enum ScannerStatus {
  /// The camera is running.
  ready,

  /// The user (or the OS) denied camera access.
  permissionDenied,

  /// No usable camera, or the platform does not support scanning.
  unavailable,
}

/// Thin seam over the device camera so the scan screen can be tested without a
/// real camera. The production implementation wraps `mobile_scanner`.
abstract interface class ScannerDevice {
  /// The camera preview. [onDetect] receives the raw scanned value.
  Widget buildPreview({required ValueChanged<String> onDetect});

  /// Starts the camera and reports the outcome. Safe to call again after
  /// [stop] (used when returning to the screen or resuming from background).
  Future<ScannerStatus> start();

  Future<void> stop();

  Future<void> dispose();

  Future<void> toggleTorch();

  /// Whether the torch is currently on.
  bool get torchOn;
}
