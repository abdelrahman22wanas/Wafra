import 'package:flutter_test/flutter_test.dart';
import 'package:wafra/shared/data/curation/equivalence_overrides.dart';

void main() {
  group('EquivalenceOverrides.isExcluded', () {
    final overrides = EquivalenceOverrides.parse('''
    {
      "excluded": ["NAN MILK", "IBUPROFEN"],
      "preferred": []
    }
    ''');

    test('matches a brand on a whole-word boundary', () {
      expect(
        overrides.isExcluded(name: 'NAN MILK 2', ingredientNames: const []),
        isTrue,
      );
      expect(
        overrides.isExcluded(name: 'NAN MILKY', ingredientNames: const []),
        isFalse,
      );
      expect(
        overrides.isExcluded(name: 'SOME NAN MILK', ingredientNames: const []),
        isTrue,
      );
    });

    test('matches a standalone active ingredient', () {
      expect(
        overrides.isExcluded(name: 'BRUFEN', ingredientNames: const ['IBUPROFEN']),
        isTrue,
      );
      expect(
        overrides.isExcluded(
          name: 'BRUFEN',
          ingredientNames: const ['IBUPROFEN', 'PARACETAMOL'],
        ),
        isTrue,
      );
    });

    test('leaves unrelated medicines alone', () {
      expect(
        overrides.isExcluded(name: 'PANADOL', ingredientNames: const ['PARACETAMOL']),
        isFalse,
      );
    });
  });

  group('EquivalenceOverrides.groupFor', () {
    final overrides = EquivalenceOverrides.parse('''
    {
      "excluded": [],
      "preferred": [
        { "ingredients": ["AMOXICILLIN", "CLAVULANIC ACID"], "brand": "AUGMENTIN" },
        { "ingredients": ["IBUPROFEN"], "brand": "BRUFEN" }
      ]
    }
    ''');

    test('matches an ingredient set irrespective of order or case', () {
      final group = overrides.groupFor(const ['CLAVULANIC ACID', 'amoxicillin']);
      expect(group, isNotNull);
      expect(group!.preferredBrand, 'AUGMENTIN');
    });

    test('returns null for an unlisted set', () {
      expect(overrides.groupFor(const ['PARACETAMOL']), isNull);
    });
  });

  test('returns empty on malformed JSON', () {
    expect(() => EquivalenceOverrides.parse('nope'), throwsFormatException);
  });
}
