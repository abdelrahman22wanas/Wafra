/// Unicode bidi helpers for embedding left-to-right runs (drug names) inside
/// the right-to-left Arabic interface.
library;

/// FIRST STRONG ISOLATE (FSI).
const String _fsi = '\u2068';

/// POP DIRECTIONAL ISOLATE (PDI).
const String _pdi = '\u2069';

/// Wraps [text] in Unicode isolate controls so a left-to-right run keeps its
/// own direction inside a right-to-left sentence.
///
/// Use this for names embedded in translated sentences, snackbars, semantics
/// labels and notification text. For standalone widgets prefer `DrugName`,
/// which forces `TextDirection.ltr` on the whole text run.
String isolateLtr(String text) {
  if (text.isEmpty) {
    return text;
  }
  return '$_fsi$text$_pdi';
}
