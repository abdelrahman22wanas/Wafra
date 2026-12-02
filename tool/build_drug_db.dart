// Offline build tool: Egyptian drug dataset CSV -> bundled SQLite + manifest.
//
// Usage:
//   dart run tool/build_drug_db.dart \
//       --csv tool/data/raw/egyptian-drugs.csv \
//       --out assets/db/drugs_v1.db \
//       --manifest assets/db/drugs_manifest.json \
//       [--report tool/data/raw/db_build_stats.json] \
//       [--max <rows>]   # fixture mode for tests
//
// Pure Dart (no Flutter); imports only shared, pure-Dart parsing utilities.
// Produces a database with an FTS5 table plus indexed, normalised columns so
// the app can fall back to indexed search if FTS5 is unavailable at runtime.

import 'dart:convert';
import 'dart:io';

import 'package:sqlite3/sqlite3.dart';
import 'package:wafra/core/utils/medicine_parser.dart';
import 'package:wafra/core/utils/search_normalizer.dart';

/// Aggregated quality metrics used by DATA_QUALITY.md and the manifest.
class DbBuildStats {
  int sourceRows = 0;
  int duplicateRows = 0;
  int keptRows = 0;
  int rowsWithoutScientific = 0;
  int rowsWithoutBrand = 0;
  int pricePresent = 0;
  int priceNull = 0;
  int strengthUnparsed = 0;
  int formUnparsedAfterRoute = 0;
  int formViaRoute = 0;
  int formUnparsedEvenAfterRoute = 0;

  /// Pattern -> count for products whose strength or form could not be parsed
  /// (used for the "top 20 unparsed name patterns" section of DATA_QUALITY.md).
  final Map<String, int> unparsedPatterns = {};

  void recordUnparsed(String pattern) {
    unparsedPatterns[pattern] = (unparsedPatterns[pattern] ?? 0) + 1;
  }
}

class _DrugRow {
  _DrugRow({
    required this.id,
    required this.brand,
    required this.brandNorm,
    required this.nameEn,
    required this.nameNorm,
    required this.nameAr,
    required this.nameArNorm,
    required this.displayName,
    required this.displayNorm,
    required this.manufacturer,
    required this.drugClass,
    required this.route,
    required this.price,
    required this.form,
    required this.strength,
    required this.hasIngredients,
    required this.brandMissing,
    required this.formViaRoute,
    required this.packSize,
    required this.ingredientsJson,
    required this.scientific,
    required this.scientificNorm,
    required this.searchText,
    required this.searchIndex,
  });

  final String id;
  final String brand;
  final String brandNorm;
  final String nameEn;
  final String nameNorm;
  final String nameAr;
  final String nameArNorm;
  final String displayName;
  final String displayNorm;
  final String manufacturer;
  final String drugClass;
  final String route;
  final double? price;
  final String? form;
  final String? strength;
  final bool hasIngredients;
  final bool brandMissing;
  final bool formViaRoute;
  final int? packSize;
  final String ingredientsJson;
  final String scientific;
  final String scientificNorm;
  final String searchText;
  final String searchIndex;
}

String _slug(String value) {
  final slug = normalizeIdentity(value).replaceAll(RegExp(r'[^a-z0-9]+'), '-');
  return slug.replaceAll(RegExp(r'^-+|-+$'), '');
}

/// Deterministic product id from (normalised name, manufacturer, route). The
/// id never depends on CSV row order and must not change when search rules
/// evolve, so it uses [normalizeIdentity] rather than [normalizeSearch].
String _productId(String nameEn, String manufacturer, String route) {
  final key = [
    normalizeIdentity(nameEn),
    normalizeIdentity(manufacturer),
    normalizeIdentity(route),
  ].join('|');
  var hash = 0xcbf29ce484222325;
  for (final byte in utf8.encode(key)) {
    hash ^= byte;
    hash = (hash * 0x100000001b3) & 0xFFFFFFFFFFFFFFFF;
  }
  return 'med-${hash.toRadixString(16)}';
}

/// Quote-aware CSV parser (commas, quotes, embedded newlines).
List<List<String>> _parseCsv(String text) {
  final rows = <List<String>>[];
  final row = <String>[];
  var field = StringBuffer();
  var inQuotes = false;
  var i = 0;
  while (i < text.length) {
    final c = text[i];
    if (inQuotes) {
      if (c == '"') {
        if (i + 1 < text.length && text[i + 1] == '"') {
          field.write('"');
          i += 2;
          continue;
        }
        inQuotes = false;
        i++;
        continue;
      }
      field.write(c);
      i++;
      continue;
    }
    if (c == '"') {
      inQuotes = true;
      i++;
      continue;
    }
    if (c == ',') {
      row.add(field.toString());
      field = StringBuffer();
      i++;
      continue;
    }
    if (c == '\r') {
      i++;
      continue;
    }
    if (c == '\n') {
      row.add(field.toString());
      field = StringBuffer();
      rows.add(row.toList());
      row.clear();
      i++;
      continue;
    }
    field.write(c);
    i++;
  }
  if (field.isNotEmpty || row.isNotEmpty) {
    row.add(field.toString());
    rows.add(row);
  }
  return rows;
}

_DrugRow? _buildRow(List<String> columns) {
  if (columns.length < 7) {
    return null;
  }
  final nameEn = columns[0].trim();
  final nameAr = columns[1].trim();
  final scientific = columns[2].trim();
  final manufacturer = columns[3].trim();
  final drugClass = columns[4].trim();
  final route = columns[5].trim();
  final priceText = columns[6].trim();

  final parsed = MedicineParser.parseName(name: nameEn, route: route);
  final brand = parsed.brand.isEmpty ? nameEn : parsed.brand;

  final ingredients = MedicineParser.parseIngredients(scientific);
  final hasIngredients = ingredients.isNotEmpty;
  final brandMissing =
      brand.isEmpty || (brand == nameEn && _looksFullyUnparsed(nameEn));

  double? price;
  if (priceText.isNotEmpty) {
    price = double.tryParse(priceText);
  }

  final ingredientNames = ingredients
      .map((ingName) => ingName)
      .toList(growable: false);
  final ingredientsJson = jsonEncode([
    for (final ingName in ingredientNames)
      {'id': 'ing-${_slug(ingName)}', 'name': ingName},
  ]);

  // One casing rule for every display name: title case, keeping unit
  // abbreviations (MG/ML/GM/MCG/IU/UI) and dotted forms (F.C.) intact. Parsed
  // products use the parsed brand; unparsed products use the cleaned raw name
  // so the dose and pack stay visible.
  final displayName = (parsed.strength == null || parsed.form == null)
      ? MedicineParser.cleanDisplayName(nameEn)
      : MedicineParser.cleanDisplayName(brand);
  final resolvedDisplayName = displayName.isEmpty
      ? MedicineParser.cleanDisplayName(nameEn)
      : displayName;

  final searchParts = <String>[
    normalizeSearch(resolvedDisplayName, keepSpaces: true),
    normalizeSearch(brand, keepSpaces: true),
    normalizeSearch(nameEn, keepSpaces: true),
    normalizeSearch(nameAr, keepSpaces: true),
    for (final ingName in ingredientNames)
      normalizeSearch(ingName, keepSpaces: true),
  ];
  final searchText = searchParts.where((p) => p.isNotEmpty).join(' ');

  return _DrugRow(
    id: _productId(nameEn, manufacturer, route),
    brand: brand,
    brandNorm: normalizeSearch(brand),
    nameEn: nameEn,
    nameNorm: normalizeSearch(nameEn),
    nameAr: nameAr,
    nameArNorm: normalizeSearch(nameAr),
    displayName: resolvedDisplayName,
    displayNorm: normalizeSearch(resolvedDisplayName),
    manufacturer: manufacturer,
    drugClass: drugClass,
    route: route,
    price: price,
    form: parsed.form?.name,
    strength: parsed.strength,
    hasIngredients: hasIngredients,
    brandMissing: brandMissing,
    formViaRoute: parsed.formViaRoute,
    packSize: parsed.packSize,
    ingredientsJson: ingredientsJson,
    scientific: scientific,
    scientificNorm: normalizeSearch(scientific),
    searchText: searchText,
    searchIndex: searchText.replaceAll(' ', ''),
  );
}

bool _looksFullyUnparsed(String nameEn) {
  return normalizeSearch(nameEn).isEmpty;
}

String _patternOf(String nameEn, String brand) {
  if (brand.isEmpty || brand == nameEn) {
    final tokens = nameEn
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .take(4)
        .join(' ');
    return tokens.isEmpty ? '(empty name)' : tokens;
  }
  return brand;
}

const _schema = '''
CREATE TABLE IF NOT EXISTS drugs (
  id TEXT PRIMARY KEY NOT NULL,
  brand TEXT NOT NULL,
  brand_norm TEXT NOT NULL,
  name_en TEXT NOT NULL,
  name_norm TEXT NOT NULL,
  name_ar TEXT,
  name_ar_norm TEXT NOT NULL,
  display_name TEXT NOT NULL,
  display_norm TEXT NOT NULL,
  manufacturer TEXT,
  drug_class TEXT,
  route TEXT,
  price_egp REAL,
  form TEXT,
  strength TEXT,
  pack_size INTEGER,
  ingredients TEXT NOT NULL,
  scientific TEXT NOT NULL,
  scientific_norm TEXT NOT NULL,
  search_text TEXT NOT NULL,
  search_index TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_drugs_brand_norm ON drugs(brand_norm);
CREATE INDEX IF NOT EXISTS idx_drugs_name_norm ON drugs(name_norm);
CREATE INDEX IF NOT EXISTS idx_drugs_display_norm ON drugs(display_norm);
CREATE INDEX IF NOT EXISTS idx_drugs_scientific_norm ON drugs(scientific_norm);
CREATE INDEX IF NOT EXISTS idx_drugs_name_ar_norm ON drugs(name_ar_norm);
CREATE INDEX IF NOT EXISTS idx_drugs_form ON drugs(form);

CREATE VIRTUAL TABLE IF NOT EXISTS drugs_fts USING fts5(
  id UNINDEXED,
  search_text
);

CREATE TABLE IF NOT EXISTS recent_searches (
  query TEXT PRIMARY KEY NOT NULL,
  created_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS favourites (
  medicine_id TEXT PRIMARY KEY NOT NULL,
  created_at INTEGER NOT NULL
);
''';

const _insertSql = '''
INSERT INTO drugs (
  id, brand, brand_norm, name_en, name_norm, name_ar, name_ar_norm,
  display_name, display_norm, manufacturer, drug_class, route, price_egp,
  form, strength, pack_size, ingredients, scientific, scientific_norm,
  search_text, search_index
) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
''';

/// Builds [dbPath] from the CSV at [csvPath]. Returns aggregated stats.
Future<DbBuildStats> buildDrugDatabase({
  required String csvPath,
  required String dbPath,
}) async {
  final stats = DbBuildStats();
  final text = await File(csvPath).readAsString();
  final rows = _parseCsv(text);
  final header = rows.isNotEmpty ? rows.first : const <String>[];
  if (header.isEmpty || header.first != 'commercial_name_en') {
    throw StateError('Unexpected header: ${header.join(',')}');
  }

  final seen = <String>{};
  final drugRows = <_DrugRow>[];
  for (final columns in rows.skip(1)) {
    stats.sourceRows++;
    final row = _buildRow(columns);
    if (row == null) {
      continue;
    }
    if (!seen.add(row.id)) {
      stats.duplicateRows++;
      continue;
    }
    drugRows.add(row);
  }
  stats.keptRows = drugRows.length;

  // Kept-row quality metrics are accumulated only after duplicates are
  // dropped, so every count is relative to the rows actually shipped.
  for (final row in drugRows) {
    if (!row.hasIngredients) {
      stats.rowsWithoutScientific++;
      stats.recordUnparsed(_patternOf(row.nameEn, row.brand));
    }
    if (row.strength == null) {
      stats.strengthUnparsed++;
      stats.recordUnparsed(_patternOf(row.nameEn, row.brand));
    }
    if (row.form == null) {
      stats.formUnparsedAfterRoute++;
      stats.formUnparsedEvenAfterRoute++;
      stats.recordUnparsed(_patternOf(row.nameEn, row.brand));
    } else if (row.formViaRoute) {
      stats.formViaRoute++;
    }
    if (row.brandMissing) {
      stats.rowsWithoutBrand++;
    }
    if (row.price == null) {
      stats.priceNull++;
    } else {
      stats.pricePresent++;
    }
  }

  if (File(dbPath).existsSync()) {
    File(dbPath).deleteSync();
  }
  final db = sqlite3.open(dbPath);
  try {
    db.execute(_schema);
    db.execute('BEGIN');
    final stmt = db.prepare(_insertSql);
    try {
      for (final row in drugRows) {
        stmt.execute([
          row.id,
          row.brand,
          row.brandNorm,
          row.nameEn,
          row.nameNorm,
          row.nameAr.isEmpty ? null : row.nameAr,
          row.nameArNorm,
          row.displayName,
          row.displayNorm,
          row.manufacturer,
          row.drugClass,
          row.route,
          row.price,
          row.form,
          row.strength,
          row.packSize,
          row.ingredientsJson,
          row.scientific,
          row.scientificNorm,
          row.searchText,
          row.searchIndex,
        ]);
      }
    } finally {
      stmt.close();
    }
    db.execute('COMMIT');

    db.execute(
      'INSERT INTO drugs_fts (id, search_text) SELECT id, search_text FROM drugs',
    );
    db.execute('PRAGMA user_version = 2');

    final integrity = db.select('PRAGMA integrity_check');
    final ok =
        integrity.isNotEmpty && integrity.first['integrity_check'] == 'ok';
    if (!ok) {
      throw StateError('Integrity check failed: $integrity');
    }
  } finally {
    db.close();
  }

  return stats;
}

Map<String, Object> _manifestFor(DbBuildStats stats) {
  return {
    'schemaVersion': 2,
    'buildDate': DateTime.now().toUtc().toIso8601String(),
    'dataset': {
      'name': 'Egyptian drug database',
      'source': 'https://github.com/karem505/egyptian-drug-database',
      'csv': 'https://raw.githubusercontent.com/karem505/egyptian-drug-database/main/data/egyptian-drugs.csv',
      'license': 'CC0-1.0',
      'updated': 'June 2026',
    },
    'counts': {
      'sourceRows': stats.sourceRows,
      'duplicateRows': stats.duplicateRows,
      'keptRows': stats.keptRows,
      'rowsWithoutScientific': stats.rowsWithoutScientific,
      'pricePresent': stats.pricePresent,
      'priceNull': stats.priceNull,
      'strengthUnparsed': stats.strengthUnparsed,
      'formUnparsedEvenAfterRoute': stats.formUnparsedEvenAfterRoute,
      'formViaRoute': stats.formViaRoute,
    },
    'search': {
      'strategy': 'fts5',
      'fallback':
          'indexed normalised columns (brand_norm, name_norm, display_norm, '
          'scientific_norm, name_ar_norm, search_index)',
      'note':
          'FTS5 used when the bundled sqlite exposes ENABLE_FTS5 (verified for '
          'the sqlite3 package precompiled build); the app re-checks at runtime.',
    },
  };
}

Future<void> main(List<String> args) async {
  String argValue(String name) {
    final i = args.indexOf('--$name');
    if (i < 0 || i + 1 >= args.length) {
      throw ArgumentError('Missing --$name');
    }
    return args[i + 1];
  }

  final csvPath = argValue('csv');
  final dbPath = argValue('out');
  final manifestPath = argValue('manifest');
  final reportPath = args.contains('--report') ? argValue('report') : null;

  final stats = await buildDrugDatabase(csvPath: csvPath, dbPath: dbPath);

  final manifest = _manifestFor(stats);
  final dbSize = File(dbPath).lengthSync();
  _writeJson(manifestPath, manifest);
  if (reportPath != null) {
    final topPatterns = stats.unparsedPatterns.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    _writeJson(reportPath, {
      'build': manifest,
      'unparsedTopPatterns': [
        for (final e in topPatterns.take(20))
          {'pattern': e.key, 'count': e.value},
      ],
    });
  }

  String pct(double p, double total) =>
      total == 0 ? '0.0%' : '${(p * 100 / total).toStringAsFixed(1)}%';
  stdout.writeln('rows:            ${stats.sourceRows}');
  stdout.writeln('duplicates:      ${stats.duplicateRows}');
  stdout.writeln('kept:            ${stats.keptRows}');
  stdout.writeln('no scientific:   ${stats.rowsWithoutScientific}');
  stdout.writeln(
    'price null:      ${stats.priceNull}'
    ' (${pct(stats.priceNull.toDouble(), stats.keptRows.toDouble())})',
  );
  stdout.writeln(
    'strength unparsed: ${stats.strengthUnparsed}'
    ' (${pct(stats.strengthUnparsed.toDouble(), stats.keptRows.toDouble())})',
  );
  stdout.writeln(
    'form unparsed (after route): ${stats.formUnparsedAfterRoute}'
    ' (${pct(stats.formUnparsedAfterRoute.toDouble(), stats.keptRows.toDouble())})',
  );
  stdout.writeln('form via route:  ${stats.formViaRoute}');
  stdout.writeln('db size:         $dbSize bytes');
  stdout.writeln('db path:         $dbPath');
  stdout.writeln('manifest:        $manifestPath');
  stdout.writeln('unparsed top-5 patterns:');
  final top = stats.unparsedPatterns.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  for (final e in top.take(5)) {
    stdout.writeln('  ${e.key}  x${e.value}');
  }
}

void _writeJson(String path, Object value) {
  final file = File(path);
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(JsonEncoder.withIndent('  ').convert(value));
}
