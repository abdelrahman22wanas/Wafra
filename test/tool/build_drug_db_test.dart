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
}
