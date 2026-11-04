import 'package:meta/meta.dart';

import '../../shared/models/enums.dart';

/// Result of turning a raw dataset row into the parsed medicine identity.
///
/// Everything is nullable: the Egyptian drug dataset keeps brand, strength,
/// pack size and dosage form inside `commercial_name_en`, and none of them are
/// guaranteed to parse. Unparseable fields stay `null` so the product is never
/// presented as a confirmable alternative.
@immutable
class ParsedMedicine {
  const ParsedMedicine({
    required this.brand,
    this.form,
    this.strength,
    this.packSize,
    this.formViaRoute = false,
  });

  /// Clean commercial brand (e.g. "PANADOL EXTRA"). Falls back to the full
  /// name when no brand can be isolated (never empty).
  final String brand;

  /// Best-effort dosage form. `null` when neither the name nor the route
  /// allowed a confident mapping.
  final MedicineForm? form;

  /// Parsed + unit-normalised strength(s), e.g. "1000 mg", "500 mg / 125 mg".
  /// `null` when the name carries no parseable strength.
  final String? strength;

  /// Units per pack (tablets/capsules) or liquid volume in ml.
  final int? packSize;

  /// True when [form] came from the dataset `route` column rather than the
  /// name (lower confidence, still a valid form).
  final bool formViaRoute;
}

/// Tokeniser + parser + normaliser for `commercial_name_en` / `scientific_name`
/// / `route`. Pure Dart so the build tool and the app share it.
///
/// The trade name layout is `<brand?> <strength?> <pack?> <form?>`:
/// "AUGMENTIN 1 GM 14 F.C. TABS." → brand "AUGMENTIN", strength "1000 mg",
/// 14 units, tablet; "PANADOL EXTRA 48 F.C. TABS." → "PANADOL EXTRA",
/// 48 units, tablet, no strength.
class MedicineParser {
  const MedicineParser._();

  // -------------------------------------------------------------------------
  // Ingredient lists (`scientific_name`)
  // -------------------------------------------------------------------------

  /// Splits a scientific composition on `+` and strips parenthetical
  /// synonyms/annotations, e.g. "CHLORPHENIRAMINE+PARACETAMOL(ACETAMINOPHEN)"
  /// → ["CHLORPHENIRAMINE", "PARACETAMOL"]. Returns uppercase, trimmed names.
  static List<String> parseIngredients(String scientific) {
    return scientific
        .split('+')
        .map((token) {
          return token
              .replaceAll(RegExp(r'\s*\([^()]*\)\s*'), ' ')
              .replaceAll(RegExp(r'\s+'), ' ')
              .trim()
              .toUpperCase();
        })
        .where((cleaned) => cleaned.isNotEmpty)
        .toList();
  }

  // -------------------------------------------------------------------------
  // Brand / form / strength / pack parsing
  // -------------------------------------------------------------------------

  static ParsedMedicine parseName({required String name, String? route}) {
    final tokens = _tokenize(name);
    var pos = tokens.length - 1;

    int? packSize;

    // 1) Trailing pack volume: `<number> <unit>` right at the end
    //    (e.g. "… SUSP. 80 ML", "… SUSP. 150ML").
    if (pos >= 1 && tokens[pos] is _Unit && tokens[pos - 1] is _Num) {
      final volume = (tokens[pos - 1] as _Num).value.toInt();
      if (volume > 0) {
        packSize = volume;
        pos -= 2;
      }
    }

    // 2) Form phrase from the end.
    final formSegments = <String>[];
    while (pos >= 0) {
      final token = tokens[pos];
      if (token is _Sep) {
        pos--;
        continue;
      }
      if (token is _Word && _wordFormSegments(token.raw).isNotEmpty) {
        formSegments.addAll(_wordFormSegments(token.raw));
        pos--;
        continue;
      }
      break;
    }

    // 3) Leading pack count right before the form phrase
    //    (e.g. "… 48 F.C.TABS." → 48).
    if (pos >= 0 && tokens[pos] is _Num) {
      final count = (tokens[pos] as _Num).value.toInt();
      if (count > 0) {
        packSize ??= count;
        pos--;
      }
    }

    // 4) Strength expression (consecutive numbers/units/separators).
    final strengthTokens = <_Token>[];
    while (pos >= 0) {
      final token = tokens[pos];
      if (token is _Num || token is _Unit || token is _Sep) {
        strengthTokens.add(token);
        pos--;
      } else {
        break;
      }
    }
    final reversed = strengthTokens.reversed.toList();

    // 5) Brand = leftover word tokens.
    final brandTokens = <String>[
      for (final token in tokens.take(pos + 1))
        if (token is _Word && token.raw.trim().isNotEmpty) token.raw.trim(),
    ];
    final brand = brandTokens.isEmpty
        ? name.trim()
        : brandTokens.join(' ').replaceAll(RegExp(r'\s+'), ' ').trim();

    var form = _formFromSegments(formSegments);
    var formViaRoute = false;
    if (form == null && route != null && route.trim().isNotEmpty) {
      form = _formFromRoute(route);
      formViaRoute = form != null;
    }

    return ParsedMedicine(
      brand: brand.isEmpty ? name.trim() : brand,
      form: form,
      strength: _strengthFromTokens(reversed),
      packSize: packSize,
      formViaRoute: formViaRoute,
    );
  }

  // -------------------------------------------------------------------------
  // Display name for rows whose strength/form could not be parsed
  // -------------------------------------------------------------------------

  /// Turns a raw `commercial_name_en` into a readable display name.
  ///
  /// Used only when the strength or dosage form could not be parsed, where the
  /// brand alone would hide the dose and pack. Words are title-cased, dotted
  /// abbreviations keep their dots (`F.C.`), and unit tokens stay uppercase
  /// (`GM`, `MG`, `ML`, `MCG`, `IU`, `UI`).
  static String cleanDisplayName(String raw) {
    final trimmed = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (trimmed.isEmpty) {
      return trimmed;
    }
    // "ACNETIN- A" / "Abivit - A" -> "ACNETIN-A" / "Abivit-A": only join a
    // hyphen that sits between two letters, so "SPF 45 - 60 ML" is untouched.
    var normalized = trimmed;
    String previous;
    do {
      previous = normalized;
      normalized = normalized.replaceAllMapped(
        RegExp(r'([A-Za-z])\s*-\s*([A-Za-z])'),
        (match) => '${match.group(1)}-${match.group(2)}',
      );
    } while (normalized != previous);
    return normalized
        .split(' ')
        .map(_cleanWord)
        .where((word) => word.isNotEmpty)
        .join(' ');
  }

  static String _cleanWord(String word) {
    return word.split('/').map(_cleanPart).join('/');
  }

  static String _cleanPart(String part) {
    if (part.isEmpty) {
      return part;
    }
    // Keep punctuation that hugs a token ("ML(N", "A)") while cleaning the
    // letters/digits in the middle, so "20 ML(N/A)" stays "20 ML(N/A)".
    final match = RegExp(
      r'^([^A-Za-z0-9.%-]*)([A-Za-z0-9.%-]+)([^A-Za-z0-9.%-]*)$',
    ).firstMatch(part);
    if (match == null) {
      return part;
    }
    return '${match.group(1)!}${_cleanCore(match.group(2)!)}${match.group(3)!}';
  }

  static String _cleanCore(String part) {
    final upper = part.toUpperCase();
    // Units attached to a number: "5ML" -> "5ML", "0.5ML" -> "0.5ML",
    // "500mg" -> "500MG", "30MIU" -> "30MIU", "1.82KG" -> "1.82KG".
    final unitMatch = RegExp(
      r'^(\d+(?:\.\d+)?)(MG|MCG|MIU|ML|GM|KG|IU|UI)$',
    ).firstMatch(upper);
    if (unitMatch != null) {
      return '${unitMatch.group(1)}${unitMatch.group(2)}';
    }
    final noDots = upper.replaceAll('.', '');
    if (_displayUnits.contains(noDots)) {
      return noDots;
    }
    // Hyphenated brand tokens: "ABIVIT-A" -> "Abivit-A",
    // "ACNETIN-A" -> "Acnetin-A", "5-FLUOROURACIL-EBEWE" ->
    // "5-Fluorouracil-Ebewe". A single letter after the hyphen is uppercase
    // ("Abivit-A"), and short segments after a number stay uppercase ("5-HT").
    if (part.contains('-')) {
      final segments = part.split('-');
      return segments
          .asMap()
          .entries
          .map((entry) {
            final index = entry.key;
            final segment = entry.value;
            if (segment.isEmpty) {
              return segment;
            }
            final letters = RegExp(r'^[A-Za-z]+$').hasMatch(segment);
            if (letters && segment.length == 1) {
              return segment.toUpperCase();
            }
            if (letters &&
                segment.length <= 2 &&
                index > 0 &&
                RegExp(r'^\d+$').hasMatch(segments[index - 1])) {
              return segment.toUpperCase();
            }
            return _cleanCore(segment);
          })
          .join('-');
    }
    if (part.contains('.')) {
      final segments = part.split('.');
      final cleaned = segments
          .map((segment) {
            if (segment.isEmpty) {
              return '';
            }
            final segmentUpper = segment.toUpperCase();
            if (_displayUnits.contains(segmentUpper)) {
              return segmentUpper;
            }
            // Single/double-letter abbreviations stay uppercase: F.C.
            if (segment.length <= 2 &&
                RegExp(r'^[A-Za-z]+$').hasMatch(segment)) {
              return segmentUpper;
            }
            return _titleCase(segment);
          })
          .join('.');
      return cleaned;
    }
    return _titleCase(part);
  }

  static String _titleCase(String word) {
    final lower = word.toLowerCase();
    return lower[0].toUpperCase() + lower.substring(1);
  }

  static const _displayUnits = <String>{
    'MG',
    'MCG',
    'MIU',
    'GM',
    'G',
    'KG',
    'ML',
    'IU',
    'UI',
    '%',
  };

  // -------------------------------------------------------------------------
  // Tokeniser
  // -------------------------------------------------------------------------

  @visibleForTesting
  static String debugTokens(String name) {
    return _tokenize(name)
        .map(
          (t) => t is _Num
              ? 'N(${t.value})'
              : t is _Unit
              ? 'U(${t.unit})'
              : t is _Sep
              ? 'S(${t.sep})'
              : 'W(${(t as _Word).raw})',
        )
        .join(' ');
  }

  static List<_Token> _tokenize(String text) {
    final tokens = <_Token>[];
    final truncated = text.replaceAll(
      RegExp(r'\s*\(\s*N\s*[/.]?\s*A\s*\)?\s*$', caseSensitive: false),
      '',
    );
    var i = 0;
    while (i < truncated.length) {
      final c = truncated[i];
      if (c == ' ') {
        i++;
        continue;
      }
      if (c == '/' || c == '+' || c == '&') {
        tokens.add(_Sep(c));
        i++;
        continue;
      }
      if (_isDigit(c)) {
        final start = i;
        while (i < truncated.length &&
            (_isDigit(truncated[i]) ||
                truncated[i] == '.' ||
                truncated[i] == ',')) {
          i++;
        }
        final numText = truncated.substring(start, i);
        // A number glued to a hyphenated word is part of the brand, not a
        // strength/pack number: "5-FLUOROURACIL-EBEWE", "5-HT".
        if (i + 1 < truncated.length &&
            truncated[i] == '-' &&
            _isLetter(truncated[i + 1])) {
          while (i < truncated.length) {
            final ch = truncated[i];
            if (ch == ' ' || ch == '/' || ch == '+' || ch == '&') {
              break;
            }
            i++;
          }
          tokens.add(_Word(truncated.substring(start, i)));
          continue;
        }
        final parsed = double.tryParse(numText.replaceAll(',', '.'));
        if (parsed != null) {
          tokens.add(_Num(parsed, numText));
        } else {
          final upper = numText.replaceAll('.', '').toUpperCase();
          tokens.add(_units.contains(upper) ? _Unit(upper) : _Word(numText));
        }
        continue;
      }
      final start = i;
      while (i < truncated.length) {
        final ch = truncated[i];
        if (ch == ' ' || ch == '/' || ch == '+' || ch == '&') {
          break;
        }
        i++;
      }
      final run = truncated.substring(start, i);
      final upper = run.replaceAll('.', '').toUpperCase();
      if (_units.contains(upper)) {
        tokens.add(_Unit(upper));
      } else {
        tokens.add(_Word(run));
      }
    }
    return tokens;
  }

  static bool _isDigit(String c) =>
      c.codeUnitAt(0) <= 0x39 && c.codeUnitAt(0) >= 0x30;

  static bool _isLetter(String c) {
    final code = c.codeUnitAt(0);
    return (code >= 0x41 && code <= 0x5A) || (code >= 0x61 && code <= 0x7A);
  }

  // -------------------------------------------------------------------------
  // Form-word handling
  // -------------------------------------------------------------------------

  static const _units = <String>{'MG', 'MCG', 'GM', 'G', 'ML', 'IU', 'UI', '%'};

  static const _formWords = <String>{
    // tablet
    'TAB', 'TABS', 'TABLET', 'TABLETS', 'FCTAB', 'FCTABS',
    // capsule
    'CAP', 'CAPS', 'CAPSULE', 'CAPSULES', 'FCCAPS',
    'SOFTCAP', 'SOFTCAPS', 'SOFTGELATIN', 'HARDGELATIN',
    // injection
    'INJ', 'INJECTABLE', 'INJECTION', 'IV', 'INF', 'INFUSION',
    'VIAL', 'VIALS', 'AMP', 'AMPL', 'AMPOULE', 'AMPOULES',
    'PARENTERAL', 'SC', 'IM',
    // syrup / solutions
    'SYRUP', 'SYRUPS', 'SUSP', 'SUSPENSION', 'SOL', 'SOLUTION', 'ELIXIR',
    // topical semi-solids
    'CREAM', 'GEL', 'GELS', 'LOTION', 'LOTIONS', 'FOAM', 'MOUSSE',
    // ointment
    'OINT', 'OINTMENT',
    // drops
    'DROP', 'DROPS', 'EYEDROPS', 'EARDROPS',
    // inhaler / nasal
    'INHALER', 'INHALATION', 'AEROSOL', 'NASAL',
    // suppository / vaginal
    'SUPP', 'SUPPOSITORY', 'SUPPOSITORIES', 'PESSARY', 'VAGINAL', 'RECTAL',
    // sachet / powder
    'SACHET', 'SACHETS', 'GRANULES', 'POWDER', 'PWD', 'EFF', 'WAFER', 'WAFERS',
    // form modifiers (not forms by themselves)
    'FC', 'FILM', 'COATED', 'ENTERIC', 'EC', 'SUSTAINED', 'EXTENDED',
    'MODIFIED', 'DELAYED', 'RELEASE', 'RETARD', 'SR', 'MR', 'ER', 'XR', 'CR',
    'CHRONO', 'MULTILAYER', 'IMMEDIATE', 'ORAL', 'TOPICAL', 'OPHTH',
    'OPHTHALMIC', 'OTIC', 'EAR', 'EYE', 'OCULAR', 'CLEAR', 'WITH', 'PLUS',
    'SEMI', 'HARD', 'GELATIN', 'FAST', 'DISPERSIBLE', 'CHEWABLE', 'SOLUBLE',
    'EFFERVESCENT', 'FOR', 'SUGAR',
  };

  /// Form-word segments for a raw word token (dots removed, `foo/bar` split).
  static List<String> _wordFormSegments(String raw) {
    final segments = raw.replaceAll('.', '').toUpperCase().split('/');
    return segments
        .where(
          (s) =>
              s.isNotEmpty &&
              (_formWords.contains(s) || _formFromSegments([s]) != null),
        )
        .toList();
  }

  static MedicineForm? _formFromSegments(List<String> segments) {
    if (segments.isEmpty) {
      return null;
    }
    if (segments.any(_isInjectionWord)) {
      return MedicineForm.injection;
    }
    if (segments.any(_isSuppositoryWord)) {
      return MedicineForm.suppository;
    }
    if (segments.any(_isSachetWord)) {
      return MedicineForm.sachet;
    }
    if (segments.any(_isCreamWord)) {
      return MedicineForm.cream;
    }
    if (segments.any(_isOintmentWord)) {
      return MedicineForm.ointment;
    }
    if (segments.any(_isDropsWord)) {
      return MedicineForm.drops;
    }
    if (segments.any(_isInhalerWord)) {
      return MedicineForm.inhaler;
    }
    if (segments.any(_isCapsuleWord)) {
      return MedicineForm.capsule;
    }
    if (segments.any(_isLiquidWord)) {
      return MedicineForm.syrup;
    }
    if (segments.any(_isTabletWord)) {
      return MedicineForm.tablet;
    }
    return null;
  }

  static bool _isInjectionWord(String t) =>
      const {
        'INJ',
        'IV',
        'INF',
        'INFUSION',
        'INJECTION',
        'VIAL',
        'VIALS',
      }.contains(t) ||
      t.startsWith('AMP');

  static bool _isSuppositoryWord(String t) => const {
    'SUPP',
    'SUPPOSITORY',
    'SUPPOSITORIES',
    'PESSARY',
    'RECTAL',
    'VAGINAL',
  }.contains(t);

  static bool _isSachetWord(String t) =>
      const {'SACHET', 'SACHETS', 'GRANULES', 'POWDER', 'PWD'}.contains(t) ||
      t == 'EFF' ||
      t == 'WAFER' ||
      t == 'WAFERS';

  static bool _isCreamWord(String t) =>
      const {'CREAM', 'GEL', 'GELS', 'LOTION', 'LOTIONS', 'FOAM'}.contains(t);

  static bool _isOintmentWord(String t) =>
      const {'OINT', 'OINTMENT'}.contains(t);

  static bool _isDropsWord(String t) =>
      const {'DROP', 'DROPS', 'EYEDROPS', 'EARDROPS'}.contains(t) ||
      t.startsWith('EYEDROPS') ||
      t.startsWith('EARDROPS');

  static bool _isInhalerWord(String t) =>
      const {'INHALER', 'INHALATION', 'AEROSOL', 'NASAL'}.contains(t);

  static bool _isCapsuleWord(String t) =>
      const {
        'CAP',
        'CAPS',
        'CAPSULE',
        'CAPSULES',
        'SOFTCAP',
        'SOFTCAPS',
      }.contains(t) ||
      t.startsWith('CAPS') ||
      t.startsWith('SOFTCAP');

  static bool _isTabletWord(String t) =>
      const {'TAB', 'TABS', 'TABLET', 'TABLETS'}.contains(t) ||
      t.startsWith('TAB') ||
      t.endsWith('TABS') ||
      t.endsWith('TABLETS');

  static bool _isLiquidWord(String t) => const {
    'SYRUP',
    'SYRUPS',
    'SUSP',
    'SUSPENSION',
    'SOLUTION',
    'ELIXIR',
  }.contains(t);

  /// Route-column fallback for dosage forms. Assumes the dataset's `route`
  /// codes (e.g. ORAL.SOLID, ORAL.LIQUID, INJECTION, TOPICAL).
  static MedicineForm? _formFromRoute(String route) {
    final r = route.toUpperCase();
    if (r.contains('INJECTION') || r.contains('IV') || r.contains('INF')) {
      return MedicineForm.injection;
    }
    if (r.contains('OPHTHALMIC') || r.contains('OTIC') || r.contains('NASAL')) {
      return r.contains('NASAL') ? MedicineForm.inhaler : MedicineForm.drops;
    }
    if (r.contains('ORAL.LIQUID') ||
        r.contains('LIQUID') ||
        r.contains('ORAL SOLUTION')) {
      return MedicineForm.syrup;
    }
    if (r.contains('RECTAL') || r.contains('VAGINAL')) {
      return MedicineForm.suppository;
    }
    if (r.contains('TOPICAL') ||
        r.contains('CREAM') ||
        r.contains('OINTMENT')) {
      return r.contains('OINTMENT') || r.contains('OINT')
          ? MedicineForm.ointment
          : MedicineForm.cream;
    }
    if (r.contains('INHALATION')) {
      return MedicineForm.inhaler;
    }
    if (r.contains('ORAL.SOLID') || r.contains('SOLID') || r.contains('ORAL')) {
      return MedicineForm.tablet;
    }
    return null;
  }

  // -------------------------------------------------------------------------
  // Strength interpretation + unit normalisation
  // -------------------------------------------------------------------------

  static String? _strengthFromTokens(List<_Token> tokens) {
    if (tokens.isEmpty) {
      return null;
    }
    final parts = <String>[];
    var i = 0;
    while (i < tokens.length) {
      final token = tokens[i];
      if (token is _Sep) {
        if (i + 1 < tokens.length &&
            tokens[i + 1] is _Unit &&
            !(i + 2 < tokens.length && tokens[i + 2] is _Num)) {
          final unit = (tokens[i + 1] as _Unit).unit.toLowerCase();
          parts.add('/ $unit');
          i += 2;
        } else {
          parts.add('/');
          i++;
        }
        continue;
      }
      if (token is _Num) {
        if (i + 1 < tokens.length && tokens[i + 1] is _Unit) {
          parts.add(_convert(token, tokens[i + 1] as _Unit));
          i += 2;
        } else {
          i++; // orphan number (e.g. a pack count) is not a strength
        }
        continue;
      }
      i++; // orphan unit
    }
    while (parts.isNotEmpty && parts.first == '/') {
      parts.removeAt(0);
    }
    while (parts.isNotEmpty && parts.last == '/') {
      parts.removeLast();
    }
    if (parts.isEmpty) {
      return null;
    }
    return parts.join(' ');
  }

  static String _convert(_Num number, _Unit unit) {
    var value = _numericValue(number, unit);
    var unitLower = unit.unit.toLowerCase();
    if (unitLower == 'g' || unitLower == 'gm') {
      value *= 1000;
      unitLower = 'mg';
    }
    final text = value == value.roundToDouble()
        ? value.round().toString()
        : value.toString();
    return '$text $unitLower';
  }

  /// European thousands separators are used for large IU/MCG counts in the
  /// dataset ("50.000 I.U." = 50,000 IU, "10.000 MCG" = 10,000 mcg). Only the
  /// count units get this treatment: "1.102G" and "3.125MG" are decimals.
  static double _numericValue(_Num number, _Unit unit) {
    final unitLower = unit.unit.toLowerCase();
    if (_countUnits.contains(unitLower) &&
        RegExp(r'^\d{1,3}(?:\.\d{3})+$').hasMatch(number.raw)) {
      final digits = int.tryParse(number.raw.replaceAll('.', ''));
      if (digits != null) {
        return digits.toDouble();
      }
    }
    return number.value;
  }

  static const _countUnits = <String>{'iu', 'ui', 'mcg'};
}

sealed class _Token {
  const _Token();
}

class _Num extends _Token {
  const _Num(this.value, this.raw);
  final double value;
  final String raw;
}

class _Unit extends _Token {
  const _Unit(this.unit);
  final String unit;
}

class _Sep extends _Token {
  const _Sep(this.sep);
  final String sep;
}

class _Word extends _Token {
  const _Word(this.raw);
  final String raw;
}
