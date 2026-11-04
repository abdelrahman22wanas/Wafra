import '../../../core/utils/arabic_numbers.dart';

/// Shortest supported barcode (EAN-8).
const int kBarcodeMinLength = 8;

/// Longest supported barcode (ITF-14 / GTIN-14).
const int kBarcodeMaxLength = 14;

/// The same code detected again within this window is treated as a duplicate
/// (cameras report the same barcode many times per second).
const Duration kBarcodeRescanCooldown = Duration(seconds: 2);

/// Strips everything but digits and converts Arabic-Indic / Extended
/// Arabic-Indic digits first, then returns the digits when they form a
/// plausible barcode length (8–14).
///
/// Returns `null` otherwise. This never pads or guesses: a barcode that is too
/// short or too long is simply not accepted.
String? normalizeBarcode(String raw) {
  final digits = toWesternDigits(raw).replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.length < kBarcodeMinLength || digits.length > kBarcodeMaxLength) {
    return null;
  }
  return digits;
}

/// True when [raw] normalises to a plausible barcode.
bool isValidBarcode(String raw) => normalizeBarcode(raw) != null;

/// Rejects the same code seen again inside [kBarcodeRescanCooldown].
class BarcodeDeduplicator {
  BarcodeDeduplicator({this.cooldown = kBarcodeRescanCooldown});

  final Duration cooldown;

  String? _lastCode;
  DateTime? _lastSeenAt;

  /// True when [code] was already seen within the cooldown window. Records
  /// [code] and [now] as the most recent sighting either way.
  bool isDuplicate(String code, DateTime now) {
    final lastCode = _lastCode;
    final lastSeenAt = _lastSeenAt;
    final duplicate =
        lastCode == code &&
        lastSeenAt != null &&
        now.difference(lastSeenAt) < cooldown;
    _lastCode = code;
    _lastSeenAt = now;
    return duplicate;
  }

  void reset() {
    _lastCode = null;
    _lastSeenAt = null;
  }
}
