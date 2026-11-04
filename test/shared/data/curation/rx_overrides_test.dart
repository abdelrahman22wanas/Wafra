import 'package:flutter_test/flutter_test.dart';
import 'package:wafra/shared/data/curation/rx_overrides.dart';
import 'package:wafra/shared/models/enums.dart';

void main() {
  group('RxOverrides.statusFor', () {
    test('a family entry covers the whole brand family', () {
      expect(RxOverrides.fromLists(otc: ['PANADOL']).statusFor('PANADOL EXTRA'),
          RxStatus.otc);
    });

    test('the longest matching entry wins', () {
      expect(RxOverrides.fromLists(
        otc: ['PANADOL'],
        prescriptionOnly: ['PANADOL RX'],
      ).statusFor('PANADOL RX 500 MG'), RxStatus.prescriptionOnly);
    });

    test('matches on a word boundary, not an arbitrary prefix', () {
      expect(RxOverrides.fromLists(otc: ['PANADOL']).statusFor('PANADOLX'), RxStatus.unknown);
    });

    test('unlisted brands stay unknown', () {
      expect(RxOverrides.empty.statusFor('WHATEVER 10'), RxStatus.unknown);
      expect(
        RxOverrides.fromLists(otc: const []).statusFor('AMOXIL 500'),
        RxStatus.unknown,
      );
    });

    test('a brand in both lists is treated as prescription-only', () {
      final overrides = RxOverrides.fromLists(
        otc: ['AUGMENTIN'],
        prescriptionOnly: ['AUGMENTIN'],
      );
      expect(overrides.statusFor('AUGMENTIN 1 GM'), RxStatus.prescriptionOnly);
    });

    test('normalises case and Arabic variants', () {
      final overrides = RxOverrides.fromLists(otc: ['Brufen']);
      expect(overrides.statusFor('BRUFEN'), RxStatus.otc);
      expect(overrides.statusFor('brufen 400'), RxStatus.otc);
    });
  });

  group('RxOverrides.parse', () {
    test('reads both lists and ignores junk', () {
      final overrides = RxOverrides.parse('''
      {
        "otc": ["PANADOL", "", 123],
        "prescription_only": ["ZITHROMAX"]
      }
      ''');
      expect(overrides.statusFor('PANADOL'), RxStatus.otc);
      expect(overrides.statusFor('ZITHROMAX'), RxStatus.prescriptionOnly);
      expect(overrides.statusFor('BRUFEN'), RxStatus.unknown);
    });

    test('returns empty on malformed JSON', () {
      expect(() => RxOverrides.parse('not json'), throwsFormatException);
    });
  });
}
