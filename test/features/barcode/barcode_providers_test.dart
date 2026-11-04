import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wafra/features/barcode/application/barcode_providers.dart';
import 'package:wafra/shared/data/catalog_providers.dart';
import 'package:wafra/shared/data/catalog_repository.dart';
import 'package:wafra/shared/models/medicine.dart';

class _FakeCatalog extends MockCatalogRepository {
  _FakeCatalog(this._medicines);

  final List<Medicine> _medicines;

  @override
  Future<List<Medicine>> allMedicines() async => _medicines;

  @override
  Future<Medicine?> medicineById(String id) async {
    for (final medicine in _medicines) {
      if (medicine.id == id) return medicine;
    }
    return null;
  }

  @override
  Future<List<Medicine>> searchMedicines(String query) async {
    return _medicines.where((m) => m.name.contains(query)).toList();
  }
}

const _paracetamol = Medicine(
  id: 'med-1',
  name: 'Paracetamol 500',
  activeIngredients: [ActiveIngredient(id: 'ing-1', name: 'Paracetamol')],
);
const _ibuprofen = Medicine(
  id: 'med-2',
  name: 'Ibuprofen 400',
  activeIngredients: [ActiveIngredient(id: 'ing-2', name: 'Ibuprofen')],
);

ProviderContainer makeContainer() {
  final container = ProviderContainer(
    overrides: [
      catalogRepositoryProvider.overrideWithValue(
        _FakeCatalog(const [_paracetamol, _ibuprofen]),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('starts with no links', () async {
    final container = makeContainer();
    expect(await container.read(barcodeLinksProvider.future), isEmpty);
    expect(container.read(barcodeLinkProvider('12345678')), isNull);
  });

  test('linking stores the link and resolves the medicine', () async {
    final container = makeContainer();
    await container
        .read(barcodeLinksProvider.notifier)
        .link(barcode: '12345678', productId: 'med-1');

    final link = container.read(barcodeLinkProvider('12345678'));
    expect(link, isNotNull);
    expect(link!.productId, 'med-1');

    final medicine = await container.read(
      linkedMedicineProvider('12345678').future,
    );
    expect(medicine?.id, 'med-1');
  });

  test('unknown barcode never resolves to a guessed medicine', () async {
    final container = makeContainer();
    expect(
      await container.read(linkedMedicineProvider('00000000').future),
      isNull,
    );
  });

  test('unlinking removes the link', () async {
    final container = makeContainer();
    await container
        .read(barcodeLinksProvider.notifier)
        .link(barcode: '12345678', productId: 'med-1');
    await container.read(barcodeLinksProvider.notifier).unlink('12345678');

    expect(container.read(barcodeLinkProvider('12345678')), isNull);
    expect(await container.read(barcodeLinksProvider.future), isEmpty);
  });

  test('re-linking replaces the existing medicine for the barcode', () async {
    final container = makeContainer();
    final notifier = container.read(barcodeLinksProvider.notifier);
    await notifier.link(barcode: '12345678', productId: 'med-1');
    await notifier.link(barcode: '12345678', productId: 'med-2');

    final links = await container.read(barcodeLinksProvider.future);
    expect(links.length, 1);
    expect(links['12345678']!.productId, 'med-2');
  });

  test('links list resolves medicines, newest first, skipping unknown ids',
      () async {
    final container = makeContainer();
    final notifier = container.read(barcodeLinksProvider.notifier);
    await notifier.link(barcode: '11111111', productId: 'med-1');
    await notifier.link(barcode: '22222222', productId: 'med-2');
    await notifier.link(barcode: '33333333', productId: 'missing');

    final list = await container.read(barcodeLinksListProvider.future);
    expect(list.length, 2, reason: 'unknown product ids are skipped');
    expect(list.first.link.barcode, '22222222');
  });

  test('catalog search is empty for a blank query', () async {
    final container = makeContainer();
    expect(await container.read(barcodeLinkSearchProvider('  ').future), isEmpty);
  });
}
