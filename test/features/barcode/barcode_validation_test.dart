import 'package:flutter_test/flutter_test.dart';
import 'package:wafra/features/barcode/domain/barcode.dart';

void main() {
  group('normalizeBarcode', () {
    test('accepts a plausible barcode length (8 to 14 digits)', () {
      expect(normalizeBarcode('12345678'), '12345678');
      expect(normalizeBarcode('4006381333931'), '4006381333931');
      expect(normalizeBarcode('12345678901234'), '12345678901234');
    });

    test('strips whitespace and separators', () {
      expect(normalizeBarcode(' 4006 3813 3393 1 '), '4006381333931');
      expect(normalizeBarcode('400-638-133-3931'), '4006381333931');
    });

    test('converts Arabic-Indic digits', () {
      expect(normalizeBarcode('٤٠٠٦٣٨١٣٣٣٩٣١'), '4006381333931');
    });

    test('never pads or guesses short codes', () {
      expect(normalizeBarcode('1234567'), isNull);
    });

    test('rejects codes that are too long', () {
      expect(normalizeBarcode('123456789012345'), isNull);
    });

    test('rejects input without any digits', () {
      expect(normalizeBarcode('abcdefgh'), isNull);
      expect(normalizeBarcode('   '), isNull);
    });
  });

  group('isValidBarcode', () {
    test('mirrors normalizeBarcode', () {
      expect(isValidBarcode('4006381333931'), isTrue);
      expect(isValidBarcode('123'), isFalse);
    });
  });

  group('BarcodeDeduplicator', () {
    final t0 = DateTime(2024, 1, 1, 12);

    test('rejects the same code seen again inside the cooldown', () {
      final dedupe = BarcodeDeduplicator();
      expect(dedupe.isDuplicate('12345678', t0), isFalse);
      expect(
        dedupe.isDuplicate('12345678', t0.add(const Duration(seconds: 1))),
        isTrue,
      );
    });

    test('accepts the same code once the cooldown has passed', () {
      final dedupe = BarcodeDeduplicator();
      dedupe.isDuplicate('12345678', t0);
      expect(
        dedupe.isDuplicate('12345678', t0.add(const Duration(seconds: 3))),
        isFalse,
      );
    });

    test('accepts a different code immediately', () {
      final dedupe = BarcodeDeduplicator();
      dedupe.isDuplicate('12345678', t0);
      expect(dedupe.isDuplicate('87654321', t0), isFalse);
    });

    test('reset forgets the last code', () {
      final dedupe = BarcodeDeduplicator();
      dedupe.isDuplicate('12345678', t0);
      dedupe.reset();
      expect(
        dedupe.isDuplicate('12345678', t0.add(const Duration(seconds: 1))),
        isFalse,
      );
    });
  });
}
