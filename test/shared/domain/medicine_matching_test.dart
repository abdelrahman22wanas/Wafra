import 'package:flutter_test/flutter_test.dart';
import 'package:wafra/shared/domain/medicine_matching.dart';
import 'package:wafra/shared/models/enums.dart';
import 'package:wafra/shared/models/medicine.dart';

void main() {
  const paracetamol = ActiveIngredient(id: 'p', name: 'باراسيتامول');
  const caffeine = ActiveIngredient(id: 'c', name: 'كافيين');
  const ibuprofen = ActiveIngredient(id: 'i', name: 'ايبوبروفين');
  const amoxicillin = ActiveIngredient(id: 'a', name: 'أموكسيسيلين');
  const clavulanic = ActiveIngredient(id: 'k', name: 'حمض الكلافولانيك');
  const cetirizine = ActiveIngredient(id: 'z', name: 'سيتريزين');

  const panadolExtra = Medicine(
    id: '1',
    name: 'بانادول إكسترا',
    activeIngredients: [paracetamol, caffeine],
    forms: [MedicineForm.tablet],
    strengths: ['500 mg / 65 mg'],
  );
  const panadol = Medicine(
    id: '2',
    name: 'بانادول',
    activeIngredients: [paracetamol],
    forms: [MedicineForm.tablet],
    strengths: ['500 mg'],
  );
  const paracare = Medicine(
    id: '3',
    name: 'باراكير',
    activeIngredients: [paracetamol],
    forms: [MedicineForm.tablet],
    strengths: ['500 mg'],
  );
  const brufen = Medicine(
    id: '4',
    name: 'بروفين',
    activeIngredients: [ibuprofen],
    forms: [MedicineForm.tablet],
    strengths: ['400 mg'],
  );
  const zyrtecTab = Medicine(
    id: '5',
    name: 'زيرتيك',
    activeIngredients: [cetirizine],
    forms: [MedicineForm.tablet],
    strengths: ['10 mg'],
  );
  const zyrtecSyrup = Medicine(
    id: '6',
    name: 'زيرتيك شراب',
    activeIngredients: [cetirizine],
    forms: [MedicineForm.syrup],
    strengths: ['1 mg / ml'],
  );
  const augmentin = Medicine(
    id: '7',
    name: 'اوجمنتين',
    activeIngredients: [amoxicillin, clavulanic],
    forms: [MedicineForm.tablet],
    strengths: ['875 mg / 125 mg'],
  );
  const amoxicillinCapsule = Medicine(
    id: '8',
    name: 'اموكسيسيلين',
    activeIngredients: [amoxicillin],
    forms: [MedicineForm.capsule],
    strengths: ['500 mg'],
  );

  final catalog = [
    panadolExtra,
    panadol,
    paracare,
    brufen,
    zyrtecTab,
    zyrtecSyrup,
    augmentin,
    amoxicillinCapsule,
  ];

  group('MedicineMatching.exactAlternatives', () {
    test('does not include the medicine itself', () {
      expect(MedicineMatching.exactAlternatives(panadol, catalog), isNot(contains(panadol)));
    });

    test('finds same ingredient + form + strength regardless of brand', () {
      final result = MedicineMatching.exactAlternatives(panadol, catalog);
      expect(result, containsAll([paracare]));
      expect(result, isNot(contains(panadolExtra)));
    });

    test('extra-strength variant is not an exact alternative', () {
      expect(MedicineMatching.exactAlternatives(panadol, catalog), isNot(contains(panadolExtra)));
    });

    test('synup vs tablet same ingredient is not exact', () {
      expect(MedicineMatching.exactAlternatives(zyrtecTab, catalog), isEmpty);
    });
  });

  group('MedicineMatching.relatedAlternatives', () {
    test('same ingredient but different form or strength', () {
      expect(MedicineMatching.relatedAlternatives(zyrtecTab, catalog), containsAll([zyrtecSyrup]));
      expect(MedicineMatching.relatedAlternatives(panadol, catalog), containsAll([panadolExtra]));
      expect(MedicineMatching.relatedAlternatives(panadol, catalog), isNot(contains(paracare)));
    });

    test('shares only one of several ingredients counts as related', () {
      expect(MedicineMatching.relatedAlternatives(augmentin, catalog), containsAll([amoxicillinCapsule]));
    });
  });

  group('MedicineMatching safety rules', () {
    const codeine = ActiveIngredient(id: 'cod', name: 'كوديين');
    const paracetamolCodeine = Medicine(
      id: '9',
      name: 'باراسيتامول + كوديين',
      activeIngredients: [paracetamol, codeine],
      forms: [MedicineForm.tablet],
      // Same strength text as panadolExtra on purpose.
      strengths: ['500 mg / 65 mg'],
    );
    const paracetamolNoSpace = Medicine(
      id: '10',
      name: 'باراسيتامول بدون مسافة',
      activeIngredients: [paracetamol],
      forms: [MedicineForm.tablet],
      strengths: ['500mg'],
    );
    final withCombo = [...catalog, paracetamolCodeine, paracetamolNoSpace];

    test('combination with a different second ingredient is never exact', () {
      final exact = MedicineMatching.exactAlternatives(panadolExtra, withCombo);
      expect(exact, isNot(contains(paracetamolCodeine)));
      expect(
        MedicineMatching.relatedAlternatives(panadolExtra, withCombo),
        contains(paracetamolCodeine),
      );
    });

    test('single-ingredient product is not exact for a combination', () {
      expect(
        MedicineMatching.exactAlternatives(panadolExtra, withCombo),
        isNot(contains(panadol)),
      );
    });

    test('"500mg" matches "500 mg"', () {
      expect(
        MedicineMatching.exactAlternatives(panadol, withCombo),
        contains(paracetamolNoSpace),
      );
    });

    test('"1 g" matches "1000 mg"', () {
      const oneGram = Medicine(
        id: '15',
        name: 'جرام',
        activeIngredients: [paracetamol],
        forms: [MedicineForm.tablet],
        strengths: ['1 g'],
      );
      const thousandMg = Medicine(
        id: '16',
        name: 'ألف مليجرام',
        activeIngredients: [paracetamol],
        forms: [MedicineForm.tablet],
        strengths: ['1000 mg'],
      );
      expect(
        MedicineMatching.exactAlternatives(oneGram, [oneGram, thousandMg]),
        contains(thousandMg),
      );
      expect(
        MedicineMatching.exactAlternatives(thousandMg, [oneGram, thousandMg]),
        contains(oneGram),
      );
    });

    test('normalizeStrength converts units and spacing', () {
      expect(MedicineMatching.normalizeStrength('1 g'), '1000mg');
      expect(MedicineMatching.normalizeStrength('1000 MG'), '1000mg');
      expect(MedicineMatching.normalizeStrength('500 mcg'), '0.5mg');
      expect(
        MedicineMatching.normalizeStrength('875 mg / 125 mg'),
        '875mg/125mg',
      );
      expect(MedicineMatching.normalizeStrength('1 mg / ml'), '1mg/ml');
    });

    test('medicine without strengths never matches exactly', () {
      const noStrength = Medicine(
        id: '11',
        name: 'بدون تركيز',
        activeIngredients: [paracetamol],
        forms: [MedicineForm.tablet],
      );
      expect(MedicineMatching.exactAlternatives(noStrength, withCombo), isEmpty);
    });

    test('a combination needs one parsed strength per ingredient', () {
      const singleComponentCombo = Medicine(
        id: '12',
        name: 'مركّب بتركيز واحد',
        activeIngredients: [paracetamol, caffeine],
        forms: [MedicineForm.tablet],
        // Only one component for two ingredients: strength was not parsed.
        strengths: ['500 mg'],
      );
      expect(MedicineMatching.isComparable(singleComponentCombo), isFalse);
      expect(
        MedicineMatching.exactAlternatives(singleComponentCombo, withCombo),
        isEmpty,
      );
      expect(
        MedicineMatching.relatedAlternatives(singleComponentCombo, withCombo),
        isEmpty,
      );
    });

    test('two combos sharing the first strength but differing in the second '
        'are not exact equivalents', () {
      const amoxClav = Medicine(
        id: '13',
        name: 'أموكسيسيلين + كلافولانيك',
        activeIngredients: [amoxicillin, clavulanic],
        forms: [MedicineForm.tablet],
        strengths: ['875 mg / 125 mg'],
      );
      const amoxClavOther = Medicine(
        id: '14',
        name: 'أموكسيسيلين + كلافولانيك (تركيز مختلف)',
        activeIngredients: [amoxicillin, clavulanic],
        forms: [MedicineForm.tablet],
        strengths: ['500 mg / 125 mg'],
      );
      final combos = [amoxClav, amoxClavOther, augmentin];
      expect(
        MedicineMatching.exactAlternatives(amoxClav, combos),
        isNot(contains(amoxClavOther)),
      );
      expect(
        MedicineMatching.exactAlternatives(amoxClavOther, combos),
        isNot(contains(amoxClav)),
      );
      expect(
        MedicineMatching.exactAlternatives(amoxClav, combos),
        contains(augmentin),
      );
      expect(
        MedicineMatching.relatedAlternatives(amoxClav, combos),
        contains(amoxClavOther),
      );
    });
  });

  group('MedicineMatching equivalents rule (unparsed products)', () {
    const unparsedStrength = Medicine(
      id: 'u1',
      name: 'منتج بلا تركيز',
      activeIngredients: [paracetamol],
      forms: [MedicineForm.tablet],
    );
    const unparsedForm = Medicine(
      id: 'u2',
      name: 'منتج بلا شكل',
      activeIngredients: [paracetamol],
      strengths: ['500 mg'],
    );
    const unparsedIngredient = Medicine(
      id: 'u3',
      name: 'منتج بلا مادة فعّالة',
      activeIngredients: [],
      forms: [MedicineForm.tablet],
      strengths: ['500 mg'],
    );
    final withUnparsed = [...catalog, unparsedStrength, unparsedForm];

    test('isComparable only when ingredient, strength and form are known', () {
      expect(MedicineMatching.isComparable(panadol), isTrue);
      expect(MedicineMatching.isComparable(unparsedStrength), isFalse);
      expect(MedicineMatching.isComparable(unparsedForm), isFalse);
      expect(MedicineMatching.isComparable(unparsedIngredient), isFalse);
    });

    test('direction 1 — an unparsed product is never an equivalent of a parsed one', () {
      expect(
        MedicineMatching.isEquivalentCandidate(panadol, unparsedStrength),
        isFalse,
      );
      expect(
        MedicineMatching.isEquivalentCandidate(panadol, unparsedForm),
        isFalse,
      );
      // Parsed products sharing an ingredient still qualify, so the rule is a
      // gate on missing data, not a blanket rejection.
      expect(MedicineMatching.isEquivalentCandidate(panadol, paracare), isTrue);
    });

    test('direction 2 — an unparsed product is never offered equivalents', () {
      expect(
        MedicineMatching.isEquivalentCandidate(unparsedStrength, panadol),
        isFalse,
      );
      expect(
        MedicineMatching.isEquivalentCandidate(unparsedForm, panadol),
        isFalse,
      );
      expect(
        MedicineMatching.isEquivalentCandidate(unparsedStrength, paracare),
        isFalse,
      );
    });

    test('exact and related lists skip unparsed products too', () {
      expect(
        MedicineMatching.exactAlternatives(panadol, withUnparsed),
        isNot(contains(unparsedStrength)),
      );
      expect(
        MedicineMatching.relatedAlternatives(panadol, withUnparsed),
        isNot(contains(unparsedStrength)),
      );
      expect(MedicineMatching.exactAlternatives(unparsedStrength, withUnparsed), isEmpty);
      expect(MedicineMatching.relatedAlternatives(unparsedStrength, withUnparsed), isEmpty);
      expect(MedicineMatching.relatedAlternatives(unparsedForm, withUnparsed), isEmpty);
    });
  });
}
