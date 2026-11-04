/// Arabic-Indic digit handling.
///
/// Egyptian users often type numbers with Arabic-Indic digits (٠١٢٣٤٥٦٧٨٩,
/// U+0660..U+0669) or Extended Arabic-Indic digits (۰۱۲۳۴۵۶۷۸۹,
/// U+06F0..U+06F9). Forms must accept those and convert them to ASCII digits
/// before validation or storage, so the rest of the app only ever sees 0-9.
library;

const String _arabicIndicDigits = '٠١٢٣٤٥٦٧٨٩';
const String _extendedArabicIndicDigits = '۰۱۲۳۴۵۶۷۸۹';

/// Replaces every Arabic-Indic / Extended Arabic-Indic digit with its ASCII
/// equivalent. Other characters are left untouched.
String toWesternDigits(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    final char = String.fromCharCode(rune);
    final indic = _arabicIndicDigits.indexOf(char);
    if (indic >= 0) {
      buffer.write(indic);
      continue;
    }
    final extended = _extendedArabicIndicDigits.indexOf(char);
    if (extended >= 0) {
      buffer.write(extended);
      continue;
    }
    buffer.write(char);
  }
  return buffer.toString();
}

/// True when [input] contains at least one Arabic-Indic digit.
bool hasArabicIndicDigits(String input) {
  for (final rune in input.runes) {
    final char = String.fromCharCode(rune);
    if (_arabicIndicDigits.contains(char) ||
        _extendedArabicIndicDigits.contains(char)) {
      return true;
    }
  }
  return false;
}
