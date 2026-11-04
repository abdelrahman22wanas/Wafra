import 'package:flutter_test/flutter_test.dart';
import 'package:wafra/core/utils/search_normalizer.dart';

void main() {
  group('normalizeSearch', () {
    test('folds the Arabic alef forms', () {
      expect(normalizeSearch('أحمد'), normalizeSearch('احمد'));
      expect(normalizeSearch('إبراهيم'), normalizeSearch('ابراهيم'));
      expect(normalizeSearch('آدم'), normalizeSearch('ادم'));
    });

    test('folds ta marbuta to heh and alef maqsura to yeh', () {
      expect(normalizeSearch('صيدلية'), 'صيدليه');
      expect(normalizeSearch('مصطفى'), normalizeSearch('مصطفي'));
    });

    test('strips tashkeel and tatweel', () {
      expect(normalizeSearch('فِبرول'), 'فبرول');
      expect(normalizeSearch('مـسـتـشـفـى'), normalizeSearch('مستشفى'));
    });

    test('folds Arabic-Indic digits to ASCII', () {
      expect(normalizeSearch('٢٠٠ ملجم'), '200ملجم');
      expect(normalizeSearch('۵۰۰'), '500');
    });

    test('collapses whitespace, or removes it when keepSpaces is false', () {
      expect(normalizeSearch('  PANADOL   EXTRA  '), 'panadolextra');
      expect(normalizeSearch('  PANADOL   EXTRA  ', keepSpaces: true), 'panadol extra');
    });

    test('lowercases Latin text', () {
      expect(normalizeSearch('Brufen'), 'brufen');
    });
  });
}
