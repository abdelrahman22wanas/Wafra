import 'package:flutter_test/flutter_test.dart';
import 'package:wafra/core/utils/medicine_parser.dart';
import 'package:wafra/shared/models/enums.dart';

void main() {
  group('MedicineParser.parseName — golden dataset rows', () {
    test('PANADOL EXTRA 48 F.C. TABS.', () {
      final parsed = MedicineParser.parseName(
        name: 'PANADOL EXTRA 48 F.C. TABS.',
        route: 'ORAL.SOLID',
      );
      expect(parsed.brand, 'PANADOL EXTRA');
      expect(parsed.form, MedicineForm.tablet);
      expect(parsed.strength, isNull);
      expect(parsed.packSize, 48);
    });

    test('BRUFEN 400 MG 30 TABS.', () {
      final parsed = MedicineParser.parseName(name: 'BRUFEN 400 MG 30 TABS.');
      expect(parsed.brand, 'BRUFEN');
      expect(parsed.form, MedicineForm.tablet);
      expect(parsed.strength, '400 mg');
      expect(parsed.packSize, 30);
    });

    test('AUGMENTIN 1 GM 14 F.C.TABS. normalises grams to mg', () {
      final parsed = MedicineParser.parseName(
        name: 'AUGMENTIN 1 GM 14 F.C.TABS.',
      );
      expect(parsed.brand, 'AUGMENTIN');
      expect(parsed.form, MedicineForm.tablet);
      expect(parsed.strength, '1000 mg');
      expect(parsed.packSize, 14);
    });

    test('CONGESTAL 20 TABS. has no strength', () {
      final parsed = MedicineParser.parseName(name: 'CONGESTAL 20 TABS.');
      expect(parsed.brand, 'CONGESTAL');
      expect(parsed.form, MedicineForm.tablet);
      expect(parsed.strength, isNull);
      expect(parsed.packSize, 20);
    });

    test('suspension keeps the concentration and the pack volume', () {
      final parsed = MedicineParser.parseName(
        name: 'AUGMENTIN 312 MG/5ML SUSP. 80 ML',
      );
      expect(parsed.brand, 'AUGMENTIN');
      expect(parsed.form, MedicineForm.syrup);
      expect(parsed.strength, '312 mg / 5 ml');
      expect(parsed.packSize, 80);
    });

    test('per-ml injection strength', () {
      final parsed = MedicineParser.parseName(
        name: 'ZYVOX 2MG/ML IV SOL. 300 ML',
      );
      expect(parsed.brand, 'ZYVOX');
      expect(parsed.form, MedicineForm.injection);
      expect(parsed.strength, '2 mg / ml');
      expect(parsed.packSize, 300);
    });

    test('sugar-coated tablets (glued C.TABS.)', () {
      final parsed = MedicineParser.parseName(
        name: 'CATAFLAM 50 MG 20 SUGAR C.TABS.',
      );
      expect(parsed.brand, 'CATAFLAM');
      expect(parsed.form, MedicineForm.tablet);
      expect(parsed.strength, '50 mg');
      expect(parsed.packSize, 20);
    });

    test('micrograms are preserved as mcg', () {
      final parsed = MedicineParser.parseName(name: 'EUTHYROX 100MCG 100 TAB.');
      expect(parsed.brand, 'EUTHYROX');
      expect(parsed.form, MedicineForm.tablet);
      expect(parsed.strength, '100 mcg');
      expect(parsed.packSize, 100);
    });

    test('European thousands separators on IU counts are not decimals', () {
      final parsed = MedicineParser.parseName(
        name: 'A-VITON 50.000 I.U. 20 CAPS.',
      );
      expect(parsed.brand, 'A-VITON');
      expect(parsed.form, MedicineForm.capsule);
      // 50.000 is 50,000 IU, never 50 IU.
      expect(parsed.strength, '50000 iu');
      expect(parsed.packSize, 20);
    });

    test('European thousands separators on MCG counts are not decimals', () {
      final parsed = MedicineParser.parseName(
        name: 'BION GOLD 10.000 MCG 30 TABS.',
      );
      expect(parsed.strength, '10000 mcg');
      expect(parsed.packSize, 30);
    });

    test('a real decimal in a gram strength stays a decimal', () {
      final parsed = MedicineParser.parseName(name: 'BRAND 1.102G 10 TABS.');
      expect(parsed.strength, '1102 mg');
      expect(parsed.packSize, 10);
    });

    test('a real decimal in a milligram strength stays a decimal', () {
      final parsed = MedicineParser.parseName(
        name: 'VEDOCARD 3.125MG 30 F.C. TABS.',
      );
      expect(parsed.strength, '3.125 mg');
      expect(parsed.packSize, 30);
    });

    test('a leading number in a hyphenated brand stays in the brand', () {
      final parsed = MedicineParser.parseName(
        name: '5-FLUOROURACIL-EBEWE 250MG/5ML I.V. VIAL',
      );
      expect(parsed.brand, '5-FLUOROURACIL-EBEWE');
      expect(parsed.form, MedicineForm.injection);
      expect(parsed.strength, '250 mg / 5 ml');
    });

    test('grams with a decimal are converted to milligrams', () {
      final parsed = MedicineParser.parseName(
        name: 'AUGMENTIN 1.2G VIAL FOR I.V. INJ./INF.',
      );
      expect(parsed.brand, 'AUGMENTIN');
      expect(parsed.strength, '1200 mg');
    });

    test('falls back to the route for the form when the name has none', () {
      final parsed = MedicineParser.parseName(
        name: 'SOMEBRAND 500 MG',
        route: 'INJECTION',
      );
      expect(parsed.form, MedicineForm.injection);
      expect(parsed.formViaRoute, isTrue);
    });
  });

  group('cleanDisplayName', () {
    test('title-cases the raw name and keeps dotted abbreviations', () {
      expect(
        MedicineParser.cleanDisplayName('AUGMENTIN 1 GM 14 F.C. TABS.'),
        'Augmentin 1 GM 14 F.C. Tabs.',
      );
    });

    test('keeps decimal concentrations and attached units', () {
      expect(
        MedicineParser.cleanDisplayName(
          'MOUNJARO 10MG/0.5ML S.C. 4 PRE-FILLED PENS',
        ),
        'Mounjaro 10MG/0.5ML S.C. 4 Pre-Filled Pens',
      );
    });

    test('handles slashes without losing the surrounding words', () {
      expect(
        MedicineParser.cleanDisplayName('CO-AMOXICLAV 500 MG / 125 MG TABS.'),
        'Co-Amoxiclav 500 MG / 125 MG Tabs.',
      );
    });

    test('keeps MIU and KG uppercase', () {
      expect(
        MedicineParser.cleanDisplayName(
          'ACCOFIL 30 MIU/0.5ML 5 PREFILLED SYRINGES',
        ),
        'Accofil 30 MIU/0.5ML 5 Prefilled Syringes',
      );
      expect(
        MedicineParser.cleanDisplayName(
          'GOLD STANDARD 100% WHEY PROTEIN 2.27 KG',
        ),
        'Gold Standard 100% Whey Protein 2.27 KG',
      );
    });

    test('title-cases hyphenated brand tokens sensibly', () {
      expect(
        MedicineParser.cleanDisplayName(
          'ABIVIT-A 50.000 I.U. 20 CAPS. (CANCELLED)',
        ),
        'Abivit-A 50.000 IU 20 Caps. (Cancelled)',
      );
      expect(
        MedicineParser.cleanDisplayName(
          'ACNETIN- A 0.025% TOPICAL GEL 30 GM',
        ),
        'Acnetin-A 0.025% Topical Gel 30 GM',
      );
      expect(
        MedicineParser.cleanDisplayName(
          '5-FLUOROURACIL-EBEWE 250MG/5ML I.V. VIAL',
        ),
        '5-Fluorouracil-Ebewe 250MG/5ML I.V. Vial',
      );
      expect(
        MedicineParser.cleanDisplayName('5-HT 200 MG 60 CAPS.'),
        '5-HT 200 MG 60 Caps.',
      );
    });

    test('keeps units and abbreviations next to punctuation', () {
      expect(
        MedicineParser.cleanDisplayName('AFRIN 0.05% NASAL SPRAY 20 ML(N/A)'),
        'Afrin 0.05% Nasal Spray 20 ML(N/A)',
      );
    });
  });

  group('parseIngredients', () {
    test('splits on plus and strips parenthetical synonyms', () {
      expect(
        MedicineParser.parseIngredients(
          'CHLORPHENIRAMINE+PARACETAMOL(ACETAMINOPHEN)',
        ),
        ['CHLORPHENIRAMINE', 'PARACETAMOL'],
      );
      expect(MedicineParser.parseIngredients('AMOXICILLIN+CLAVULANIC ACID'), [
        'AMOXICILLIN',
        'CLAVULANIC ACID',
      ]);
    });

    test('returns an empty list for empty compositions', () {
      expect(MedicineParser.parseIngredients('   '), isEmpty);
      expect(MedicineParser.parseIngredients('()'), isEmpty);
    });
  });
}
