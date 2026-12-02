import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../tool/build_drug_db.dart';

/// Exercises the offline build tool against a 200-row fixture so parser or
/// schema regressions are caught without the full dataset.
void main() {
  test('builds a healthy database from the 200-row fixture', () async {
    final tmp = Directory.systemTemp.createTempSync('wafra_build_');
    final dbPath = '${tmp.path}${Platform.pathSeparator}fixture.db';
    addTearDown(() => tmp.deleteSync(recursive: true));

    final stats = await buildDrugDatabase(
      csvPath: 'test/fixtures/egyptian-drugs-200.csv',
      dbPath: dbPath,
    );

    expect(stats.sourceRows, 200);
    expect(stats.keptRows, 200 - stats.duplicateRows);
    expect(stats.keptRows, greaterThan(150));
    expect(stats.priceNull, 0);
    expect(stats.pricePresent + stats.priceNull, stats.keptRows);
    expect(stats.rowsWithoutScientific, lessThanOrEqualTo(stats.keptRows));
    expect(stats.strengthUnparsed, lessThanOrEqualTo(stats.keptRows));
    expect(stats.formUnparsedAfterRoute, lessThanOrEqualTo(stats.keptRows));
    expect(stats.formViaRoute, lessThanOrEqualTo(stats.keptRows));

    final db = sqlite3.open(dbPath);
    try {
      final count = db.select('SELECT COUNT(*) AS c FROM drugs').first['c'];
      expect(count, stats.keptRows);

      final fts = db.select('SELECT COUNT(*) AS c FROM drugs_fts').first['c'];
      expect(fts, stats.keptRows);

      final integrity =
          db.select('PRAGMA integrity_check').first['integrity_check'];
      expect(integrity, 'ok');

      final empty = db.select(
        'SELECT COUNT(*) AS c FROM drugs '
        'WHERE length(id) = 0 OR length(brand) = 0',
      ).first['c'];
      expect(empty, 0);

      final userVersion = db.select('PRAGMA user_version').first['user_version'];
      expect(userVersion, 2);

      final display = db.select(
        'SELECT display_name, search_text FROM drugs WHERE '
        'name_en LIKE \'1 2 3 (ONE TWO THREE) 20%\' LIMIT 1',
      );
      expect(display, isNotEmpty);
      expect(display.first['display_name'], isNotNull);
      expect((display.first['search_text'] as String), isNotEmpty);
      expect((display.first['search_text'] as String), contains('one two three'));

      final row = db.select(
        'SELECT form, pack_size FROM drugs WHERE '
        'name_en LIKE \'1 2 3 (ONE TWO THREE) 20%\' LIMIT 1',
      );
      expect(row, isNotEmpty);
      expect(row.first['form'], 'tablet');
      expect(row.first['pack_size'], 20);
    } finally {
      db.close();
    }
  });

  test('counts quality metrics only for kept rows', () async {
    final tmp = Directory.systemTemp.createTempSync('wafra_stats_');
    addTearDown(() => tmp.deleteSync(recursive: true));

    final csv = File('${tmp.path}${Platform.pathSeparator}dupes.csv')
      ..writeAsStringSync(
        'commercial_name_en,commercial_name_ar,scientific_name,manufacturer,'
        'drug_class,route,price_egp\n'
        'DUPE 500 MG TABLET,دوب,PARACETAMOL,ACME,analgesic,ORAL,10.0\n'
        'DUPE 500 MG TABLET,دوب,PARACETAMOL,ACME,analgesic,ORAL,10.0\n'
        'UNIQUE 250 MG TABLET,يونيك,PARACETAMOL,ACME,analgesic,ORAL,20.0\n',
      );
    final dbPath = '${tmp.path}${Platform.pathSeparator}dupes.db';

    final stats = await buildDrugDatabase(csvPath: csv.path, dbPath: dbPath);

    expect(stats.sourceRows, 3);
    expect(stats.duplicateRows, 1);
    expect(stats.keptRows, 2);
    expect(stats.pricePresent, 2);
    expect(stats.priceNull, 0);
    expect(stats.pricePresent + stats.priceNull, stats.keptRows);
  });
}
