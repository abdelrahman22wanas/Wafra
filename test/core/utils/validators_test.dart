import 'package:flutter_test/flutter_test.dart';
import 'package:wafra/core/utils/arabic_numbers.dart';
import 'package:wafra/core/utils/validators.dart';

void main() {
  group('arabic_numbers', () {
    test('converts Arabic-Indic and Extended Arabic-Indic digits', () {
      expect(toWesternDigits('٠١٢٣٤٥٦٧٨٩'), '0123456789');
      expect(toWesternDigits('۰۱۲۳۴۵۶۷۸۹'), '0123456789');
    });

    test('leaves Western digits untouched', () {
      expect(toWesternDigits('01012345678'), '01012345678');
    });

    test('detects Arabic-Indic digits', () {
      expect(hasArabicIndicDigits('٠١٠'), isTrue);
      expect(hasArabicIndicDigits('010'), isFalse);
    });
  });

  group('normalizeEgyptianPhone', () {
    test('keeps a bare local number', () {
      expect(normalizeEgyptianPhone('01012345678'), '01012345678');
    });

    test('strips spaces, dashes and the +20 prefix', () {
      expect(normalizeEgyptianPhone('+20 100 000 0000'), '01000000000');
      expect(normalizeEgyptianPhone('0020-101-234-5678'), '01012345678');
    });

    test('adds the leading zero to a 10-digit national number', () {
      expect(normalizeEgyptianPhone('1012345678'), '01012345678');
    });

    test('converts Arabic-Indic input', () {
      expect(normalizeEgyptianPhone('٠١٠١٢٣٤٥٦٧٨'), '01012345678');
    });
  });

  group('isValidEgyptianMobile', () {
    test('accepts 010/011/012/015 numbers', () {
      expect(isValidEgyptianMobile('01012345678'), isTrue);
      expect(isValidEgyptianMobile('01112345678'), isTrue);
      expect(isValidEgyptianMobile('01212345678'), isTrue);
      expect(isValidEgyptianMobile('01512345678'), isTrue);
      expect(isValidEgyptianMobile('+201012345678'), isTrue);
    });

    test('rejects wrong prefixes and lengths', () {
      expect(isValidEgyptianMobile('01312345678'), isFalse);
      expect(isValidEgyptianMobile('0101234567'), isFalse);
      expect(isValidEgyptianMobile(''), isFalse);
    });
  });

  group('isValidOtp', () {
    test('accepts six digits including Arabic-Indic', () {
      expect(isValidOtp('123456'), isTrue);
      expect(isValidOtp('١٢٣٤٥٦'), isTrue);
    });

    test('rejects anything else', () {
      expect(isValidOtp('12345'), isFalse);
      expect(isValidOtp('1234567'), isFalse);
      expect(isValidOtp('abcdef'), isFalse);
    });
  });

  group('toE164EgyptianPhone', () {
    test('formats a valid local number', () {
      expect(toE164EgyptianPhone('01012345678'), '+201012345678');
    });
  });
}
