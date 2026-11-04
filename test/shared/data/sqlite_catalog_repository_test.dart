@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:wafra/shared/data/db/catalog_database.dart';
import 'package:wafra/shared/data/sqlite_catalog_repository.dart';
import 'package:wafra/shared/models/enums.dart';

/// Verifies the real repository applies the curated Rx overrides on top of the
/// bundled catalog. Tagged `golden` (see dart_test.yaml).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late CatalogDatabase db;
  late SqliteCatalogRepository repo;

  setUpAll(() {
    db = CatalogDatabase.openFile('assets/db/drugs_v1.db');
    repo = SqliteCatalogRepository(open: () async => db);
  });

  tearDownAll(() => db.dispose());

  test('marks curated OTC brands as OTC', () async {
    final results = await repo.searchMedicines('PANADOL');
    expect(results, isNotEmpty);
    for (final medicine in results) {
      if ((medicine.brand ?? '').toUpperCase().startsWith('PANADOL')) {
        expect(medicine.rxStatus, RxStatus.otc, reason: medicine.brand);
      }
    }
  });

  test('marks curated prescription brands as prescription-only', () async {
    final results = await repo.searchMedicines('ZITHROMAX');
    expect(results, isNotEmpty);
    expect(
      results.firstWhere((m) => (m.brand ?? '').startsWith('ZITHROMAX')).rxStatus,
      RxStatus.prescriptionOnly,
    );
  });

  test('leaves unlisted brands unknown (never OTC)', () async {
    final results = await repo.searchMedicines('AMOXIL');
    expect(results, isNotEmpty);
    for (final medicine in results) {
      expect(medicine.rxStatus, RxStatus.unknown, reason: medicine.brand);
    }
  });

  test('exposes the English brand alongside the display name', () async {
    final results = await repo.searchMedicines('BRUFEN');
    expect(results, isNotEmpty);
    expect(results.first.brand, isNotNull);
    expect(results.first.name, isNotEmpty);
  });
}
