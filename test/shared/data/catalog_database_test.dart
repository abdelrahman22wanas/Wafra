@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wafra/shared/data/db/catalog_database.dart';
import 'package:wafra/shared/models/enums.dart';

/// Golden tests against the bundled, pre-built catalog database. They assert
/// the shipped asset is healthy and searchable; regenerate it with
/// `dart run tool/build_drug_db.dart …` when the dataset changes.
void main() {
  late CatalogDatabase db;

  setUpAll(() {
    db = CatalogDatabase.openFile('assets/db/drugs_v1.db');
  });

  tearDownAll(() => db.dispose());

  test('ships the expected number of rows', () {
    expect(db.count(), 25066);
  });

  test('the bundled SQLite exposes FTS5 and the FTS table is populated', () {
    expect(db.usesFts, isTrue);
  });

  test('searches by English brand', () async {
    final results = await db.search('PANADOL EXTRA');
    expect(results, isNotEmpty);
    expect(
      results.any((m) => m.activeIngredients.any((i) => i.name == 'CAFFEINE')),
      isTrue,
    );
  });

  test('searches by Arabic brand', () async {
    final results = await db.search('أوجمينتين');
    expect(results, isNotEmpty);
  });

  test('searches by active ingredient', () async {
    final results = await db.search('AMOXICILLIN');
    expect(results, isNotEmpty);
  });

  test('normalises English units, case and punctuation', () async {
    final compact = await db.search('augmentin 1g');
    final spaced = await db.search('augmentin 1 gm');
    final raw = await db.search('AUGMENTIN 1 GM 14 F.C. TABS.');

    expect(compact, isNotEmpty);
    expect(spaced.map((m) => m.id).toSet(), compact.map((m) => m.id).toSet());
    expect(raw, isNotEmpty);
    expect(
      raw
          .map((m) => m.id)
          .toSet()
          .intersection(compact.map((m) => m.id).toSet()),
      isNotEmpty,
    );
  });

  test('treats F.C. and FC as the same token', () async {
    final dotted = await db.search('AUGMENTIN F.C.');
    final plain = await db.search('AUGMENTIN FC');
    expect(dotted, isNotEmpty);
    expect(plain.map((m) => m.id).toSet(), dotted.map((m) => m.id).toSet());
  });

  test('matches mixed Arabic and digits', () async {
    final results = await db.search('بانادول 500');
    expect(results, isNotEmpty);
    expect(results.first.name.toUpperCase(), contains('PANADOL'));
  });

  test('rows without a scientific name have no ingredient line', () async {
    final all = await db.all();
    final without = all.where((m) => m.activeIngredients.isEmpty);
    expect(without, isNotEmpty);

    final belt = await db.search('ABDOMINAL BELT');
    expect(belt, isNotEmpty);
    expect(belt.first.activeIngredients, isEmpty);
  });

  test('unparsed strength/form products show the cleaned raw name', () async {
    final results = await db.search('PANADOL ACUTE HEAD COLD 20 F.C.TABS.');
    expect(results, isNotEmpty);
    final match = results.firstWhere(
      (m) => m.name.contains('Panadol Acute Head Cold'),
      orElse: () => results.first,
    );
    expect(match.name, contains('20'));
    expect(match.name, contains('F.C.'));
    expect(match.name, isNot(equals('PANADOL')));
  });

  test('parses form, strength and pack (AUGMENTIN suspension)', () async {
    final results = await db.search('AUGMENTIN');
    final suspension = results.where(
      (m) => m.strengths.contains('312 mg / 5 ml'),
    );
    expect(suspension, isNotEmpty);
    expect(suspension.first.forms, contains(MedicineForm.syrup));
    expect(suspension.first.packSize, 80);
  });

  test('byId round-trips a search hit', () async {
    final first = (await db.search('BRUFEN')).first;
    final same = await db.byId(first.id);
    expect(same?.id, first.id);
  });

  test('displayName applies one casing rule (title case) everywhere', () {
    expect(CatalogDatabase.displayName('PANADOL', 'بانادول /'), 'Panadol');
    expect(CatalogDatabase.displayName('PANADOL', null), 'Panadol');
    expect(CatalogDatabase.displayName('PANADOL', ''), 'Panadol');
    expect(CatalogDatabase.displayName('PANADOL', '1 2 3'), 'Panadol');
    // Dotted forms and unit abbreviations survive the casing pass.
    expect(
      CatalogDatabase.displayName('AUGMENTIN 1 GM 14 F.C. TABS.', null),
      'Augmentin 1 GM 14 F.C. Tabs.',
    );
  });

  test(
    'parsed products are title-cased and keep pack variants distinct',
    () async {
      final results = await db.search('PANADOL ADVANCE');
      final advance = results
          .where((m) => (m.brand ?? '').toUpperCase() == 'PANADOL ADVANCE')
          .toList();

      expect(advance, isNotEmpty);
      // One casing rule: every parsed display name is the title-cased brand.
      expect(advance.every((m) => m.name == 'Panadol Advance'), isTrue);
      // Same display name, but the pack size tells the two packs apart.
      expect(
        advance.map((m) => m.packSize).toSet(),
        containsAll(<int>[24, 48]),
      );
      final pack24 = advance.firstWhere((m) => m.packSize == 24);
      final pack48 = advance.firstWhere((m) => m.packSize == 48);
      expect(pack24.name, pack48.name);
      expect(pack24.packSize, isNot(pack48.packSize));
    },
  );

  test('the asset file is present', () {
    expect(File('assets/db/drugs_v1.db').existsSync(), isTrue);
  });
}
