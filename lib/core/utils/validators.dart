import '../config/constants.dart';
import 'arabic_numbers.dart';

final RegExp _egyptianMobile = RegExp(kEgyptMobileRegExp);

/// Strips spaces, dashes and a leading country/trunk code so the result is the
/// 11-digit local Egyptian mobile number (`01xxxxxxxxx`).
///
/// Arabic-Indic and Extended Arabic-Indic digits are converted first, so
/// `٠١٠١٢٣٤٥٦٧٨٩` normalises like `01012345678`.
String normalizeEgyptianPhone(String raw) {
  var digits = toWesternDigits(raw).replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.startsWith('0020')) {
    digits = digits.substring(4);
  } else if (digits.startsWith('20') && digits.length > 11) {
    digits = digits.substring(2);
  }
  if (!digits.startsWith('0') && digits.startsWith('1')) {
    digits = '0$digits';
  }
  return digits;
}

/// E.164 form (`+201xxxxxxxxx`).
String toE164EgyptianPhone(String raw) {
  final local = normalizeEgyptianPhone(raw);
  if (local.length != 11) {
    return '$kEgyptCountryCode$local';
  }
  return '$kEgyptCountryCode${local.substring(1)}';
}

/// True for a valid Egyptian mobile: 11 local digits starting 010/011/012/015.
bool isValidEgyptianMobile(String raw) =>
    _egyptianMobile.hasMatch(normalizeEgyptianPhone(raw));

/// True for a 6-digit OTP (Arabic-Indic digits accepted).
bool isValidOtp(String code) =>
    RegExp(r'^[0-9]{6}$').hasMatch(toWesternDigits(code.trim()));
