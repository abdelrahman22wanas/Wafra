import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads an Arabic-capable font for golden tests.
///
/// `flutter_test` only ships a placeholder font that draws every glyph as a
/// box, so Arabic text would be meaningless in a golden image. We register a
/// real system font instead and apply it to the golden theme.
///
/// Consequence: golden images are reproducible only on a machine with the same
/// font, so they must be regenerated on the target platform with
/// `flutter test --update-goldens`. Set `WAFRA_GOLDEN_FONT` to point at a
/// specific `.ttf` (e.g. a bundled Cairo) when one is available.
///
/// Returns the family name registered, or `null` when no candidate exists (the
/// placeholder font is then used and Arabic renders as boxes).
Future<String?> loadGoldenFont() async {
  final candidates = <String>[
    if ((Platform.environment['WAFRA_GOLDEN_FONT'] ?? '').isNotEmpty)
      Platform.environment['WAFRA_GOLDEN_FONT']!,
    r'C:\Windows\Fonts\segoeui.ttf',
    r'C:\Windows\Fonts\tahoma.ttf',
    r'C:\Windows\Fonts\arial.ttf',
    '/Library/Fonts/Arial Unicode.ttf',
    '/Library/Fonts/Arial.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
    '/usr/share/fonts/truetype/noto/NotoNaskhArabic-Regular.ttf',
  ];

  for (final path in candidates) {
    final file = File(path);
    if (!file.existsSync()) {
      continue;
    }
    final bytes = await file.readAsBytes();
    final loader = FontLoader('GoldenFont')
      ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
    await loader.load();
    return 'GoldenFont';
  }
  return null;
}
