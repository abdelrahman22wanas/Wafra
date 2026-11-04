/// Search normalisation shared by the offline build tool and the runtime
/// search. Pure Dart so it can be imported from `tool/build_drug_db.dart`.
///
/// Matching is case-insensitive and tolerant of the common Arabic spelling
/// variants people actually type: diacritics (tashkeel), tatweel, the several
/// alef forms, alef maqsura vs. yeh, ta marbuta vs. heh, and Arabic-Indic
/// digits. Variants are folded to a canonical form for *search only*; the
/// original text is always kept for display.
///
/// English search is punctuation-tolerant: dots inside abbreviations are
/// dropped (`F.C.` == `FC`), `-`, `/`, `+` and `&` act as word separators, and
/// the gram unit folds to `g` so `1g`, `1 g` and `1 gm` all match the same
/// product.
library;

const _harakatRanges = <String>[
  '[\u064b-\u0652\u0653-\u065f\u0670]',
  '\u0640',
];

final RegExp _tashkeel = RegExp(_harakatRanges.join('|'));

const Map<int, String> _arabicFold = {
  0x0623: 'ا',
  0x0625: 'ا',
  0x0622: 'ا',
  0x0671: 'ا',
  0x0672: 'ا',
  0x0673: 'ا',
  0x0624: 'و',
  0x0626: 'ي',
  0x0649: 'ي',
  0x0629: 'ه',
  0x06a9: 'ك',
  0x06cc: 'ي',
};

const List<String> _arabicDigits = [
  '0', '1', '2', '3', '4', '5', '6', '7', '8', '9',
];

String _foldArabicDigits(String runeChar) {
  final code = runeChar.codeUnitAt(0);
  if (code >= 0x0660 && code <= 0x0669) {
    return _arabicDigits[code - 0x0660];
  }
  if (code >= 0x06f0 && code <= 0x06f9) {
    return _arabicDigits[code - 0x06f0];
  }
  return runeChar;
}

/// Lowercases and folds the Arabic spelling variants (diacritics, tatweel,
/// alef forms, alef maqsura/yeh, ta marbuta/heh) plus Arabic-Indic digits.
String _fold(String input) {
  final lower = input.trim().toLowerCase();
  final stripped = lower.replaceAll(_tashkeel, '');

  final buffer = StringBuffer();
  for (final unit in stripped.split('')) {
    final code = unit.codeUnitAt(0);
    if (code > 0x7f && _arabicFold.containsKey(code)) {
      buffer.write(_arabicFold[code]);
    } else {
      buffer.write(_foldArabicDigits(unit));
    }
  }
  return buffer.toString();
}

/// Turns punctuation into word boundaries. Dots inside a decimal number are
/// preserved; every other dot is dropped so `F.C.` becomes `fc`.
String _separatePunctuation(String input) {
  final buffer = StringBuffer();
  for (var i = 0; i < input.length; i++) {
    final char = input[i];
    final code = char.codeUnitAt(0);

    final isAsciiLetter =
        (code >= 0x61 && code <= 0x7a) || (code >= 0x30 && code <= 0x39);
    final isArabic = code >= 0x0600 && code <= 0x06ff;
    if (isAsciiLetter || isArabic) {
      buffer.write(char);
      continue;
    }
    if (char == ' ') {
      buffer.write(' ');
      continue;
    }
    if (char == '.') {
      final previousIsDigit =
          i > 0 && _isAsciiDigit(input.codeUnitAt(i - 1));
      final nextIsDigit =
          i + 1 < input.length && _isAsciiDigit(input.codeUnitAt(i + 1));
      if (previousIsDigit && nextIsDigit) {
        buffer.write('.');
      }
      // Otherwise drop the dot entirely: "F.C." -> "fc".
      continue;
    }
    // `-`, `/`, `+`, `&`, commas, brackets and every other punctuation mark
    // separate tokens.
    buffer.write(' ');
  }
  return buffer.toString();
}

bool _isAsciiDigit(int code) => code >= 0x30 && code <= 0x39;

/// Lowercases, removes Arabic diacritics/tatweel, folds the canonical Arabic
/// spelling variants and Arabic-Indic digits, then normalises English
/// punctuation and units.
///
/// With [keepSpaces] the result keeps single spaces between tokens (used to
/// build the FTS5 index so words stay separate); otherwise whitespace is
/// stripped entirely (used for prefix/`LIKE` matching).
///
/// The result is used to build and compare search keys. It is not a
/// transliteration map: ASCII characters pass through unchanged apart from
/// case folding.
String normalizeSearch(String input, {bool keepSpaces = false}) {
  final folded = _separatePunctuation(_fold(input));
  // The gram unit is written both `g` and `gm`; fold to one token so "1 gm"
  // and "1g" produce the same search key. A number and its unit are joined so
  // "1 g", "1g" and "1GM" are all the single token "1g".
  final withUnits = folded
      .replaceAll(RegExp(r'\bgm\b'), 'g')
      .replaceAllMapped(
        RegExp(r'(\d)\s*(g|gm|mcg|mg|ml|iu|ui)\b'),
        (match) => '${match.group(1)}${match.group(2) == 'gm' ? 'g' : match.group(2)}',
      );
  final collapsed = withUnits.replaceAll(RegExp(r'\s+'), ' ').trim();
  return keepSpaces ? collapsed : collapsed.replaceAll(' ', '');
}

/// Splits [input] into normalised search tokens (Arabic/English, punctuation
/// already folded). Empty when the input has no searchable characters.
List<String> searchTokens(String input) {
  final spaced = normalizeSearch(input, keepSpaces: true);
  if (spaced.isEmpty) {
    return const [];
  }
  return spaced.split(' ').where((token) => token.isNotEmpty).toList();
}

/// The pre-Stage-2 normalisation used to derive deterministic product ids.
///
/// Product ids must never change when the search rules evolve, so this keeps
/// the original behaviour exactly (no punctuation or unit folding). Do not use
/// it for matching.
String normalizeIdentity(String input) {
  final folded = _fold(input);
  return folded.replaceAll(RegExp(r'\s+'), '');
}
