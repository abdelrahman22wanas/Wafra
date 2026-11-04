import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wafra/shared/data/catalog_providers.dart';
import 'package:wafra/shared/data/catalog_repository.dart';
import 'package:wafra/shared/domain/ranking.dart';

import '../../support/unparsed_catalog.dart';

void main() {
  ProviderContainer containerWithMocks() => ProviderContainer(
        overrides: [
          catalogRepositoryProvider.overrideWithValue(MockCatalogRepository()),
        ],
      );

  group('searchResultsProvider', () {
    test('ingredientOnly matches active-ingredient names, not brand names', () async {
      final container = containerWithMocks();
      addTearDown(container.dispose);

      final byBrand = await container
          .read(searchResultsProvider(const SearchQuery(query: 'بانادول إكسترا')).future)
          .then((list) => list.map((r) => r.medicine.id).toSet());
      expect(byBrand, contains('med-panadol-extra'));

      final byIngredient = await container
          .read(searchResultsProvider(const SearchQuery(query: 'بانادول إكسترا', ingredientOnly: true)).future)
          .then((list) => list.map((r) => r.medicine.id).toSet());
      expect(byIngredient, isEmpty);

      final paracetamol = await container
          .read(searchResultsProvider(const SearchQuery(query: 'باراسيتامول', ingredientOnly: true)).future)
          .then((list) => list.map((r) => r.medicine.id).toSet());
      expect(paracetamol, containsAll({'med-panadol-extra', 'med-panadol'}));
      expect(paracetamol, isNot(contains('med-brufen')));
    });

    test('inStockOnly keeps only medicines with a fresh available report', () async {
      final container = containerWithMocks();
      addTearDown(container.dispose);

      final all = await container.read(searchResultsProvider(const SearchQuery(query: 'بانادول')).future);
      expect(all, isNotEmpty);

      final inStock = await container
          .read(searchResultsProvider(const SearchQuery(query: 'بانادول', inStockOnly: true)).future);
      expect(inStock, isNotEmpty);
      for (final result in inStock) {
        expect(result.availableCount, greaterThan(0),
            reason: '${result.medicine.name} should have stock');
      }
    });
  });

  group('equivalentOptionsProvider', () {
    test('returns exact equivalents only, never the medicine itself', () async {
      final container = containerWithMocks();
      addTearDown(container.dispose);

      final equivalents = await container
          .read(equivalentOptionsProvider('med-panadol').future)
          .then((list) => list.map((r) => r.medicine.id).toSet());

      expect(equivalents, isNot(contains('med-panadol')));
      expect(equivalents, contains('med-paracare'));
      expect(equivalents, isNot(contains('med-brufen')));
    });

    test('a combination product is never offered a single-ingredient product as an exact equivalent', () async {
      final container = containerWithMocks();
      addTearDown(container.dispose);

      final equivalents = await container
          .read(equivalentOptionsProvider('med-panadol-extra').future)
          .then((list) => list.map((r) => r.medicine.id).toSet());

      expect(equivalents, isNot(contains('med-panadol-extra')));
      expect(equivalents, isNot(contains('med-panadol')));
      expect(equivalents, isNot(contains('med-paracare')));
      expect(equivalents, isEmpty);
    });

    test('an in-stock related product is never counted as an equivalent', () async {
      final container = containerWithMocks();
      addTearDown(container.dispose);

      // The out-of-stock card counts exactly this expression.
      final inStockEquivalentCount = (await container
              .read(equivalentOptionsProvider('med-panadol-extra').future))
          .where((result) => result.availableCount > 0)
          .length;
      expect(inStockEquivalentCount, 0);

      final related = await container
          .read(relatedOptionsProvider('med-panadol-extra').future)
          .then((list) => list.map((m) => m.id).toSet());
      expect(related, contains('med-paracare'));

      // med-paracare really does have fresh stock, so the zero above proves the
      // related list is excluded from the count rather than empty by accident.
      final candidates = await container
          .read(stockCandidatesProvider('med-paracare').future);
      final fresh = candidates.where(
        (candidate) =>
            classifyCandidate(candidate, DateTime.now()) ==
            StockSignal.confirmedFresh,
      );
      expect(fresh, isNotEmpty);
    });
  });

  group('equivalentOptionsProvider never deals in unparsed products', () {
    ProviderContainer withExtras() => ProviderContainer(
          overrides: [
            catalogRepositoryProvider.overrideWithValue(
              CatalogWithExtraMedicines([
                unparsedStrengthMedicine,
                unparsedFormMedicine,
                parsedControlMedicine,
              ]),
            ),
          ],
        );

    Future<Set<String>> equivalentIds(ProviderContainer container, String id) =>
        container
            .read(equivalentOptionsProvider(id).future)
            .then((list) => list.map((r) => r.medicine.id).toSet());

    test('a product with an unparsed strength or form never appears as an alternative', () async {
      final container = withExtras();
      addTearDown(container.dispose);

      final equivalents = await equivalentIds(container, 'med-panadol');

      expect(equivalents, isNot(contains(unparsedStrengthMedicine.id)));
      expect(equivalents, isNot(contains(unparsedFormMedicine.id)));
      expect(equivalents, contains(parsedControlMedicine.id));
      expect(equivalents, contains('med-paracare'));
    });

    test('a product with an unparsed strength is never offered equivalents', () async {
      final container = withExtras();
      addTearDown(container.dispose);

      expect(await equivalentIds(container, unparsedStrengthMedicine.id), isEmpty);
    });

    test('a product with an unparsed form is never offered equivalents', () async {
      final container = withExtras();
      addTearDown(container.dispose);

      expect(await equivalentIds(container, unparsedFormMedicine.id), isEmpty);
    });
  });

  group('relatedOptionsProvider', () {
    test('lists same-ingredient products with a different strength or form, and never the exact ones', () async {
      final container = containerWithMocks();
      addTearDown(container.dispose);

      final related = await container
          .read(relatedOptionsProvider('med-panadol-extra').future)
          .then((list) => list.map((m) => m.id).toSet());

      expect(related, containsAll({'med-panadol', 'med-paracare'}));
      expect(related, isNot(contains('med-brufen')));

      final exactNotRelated = await container
          .read(relatedOptionsProvider('med-panadol').future)
          .then((list) => list.map((m) => m.id).toSet());

      expect(exactNotRelated, isNot(contains('med-paracare')));
      expect(exactNotRelated, contains('med-panadol-extra'));
    });
  });
}
