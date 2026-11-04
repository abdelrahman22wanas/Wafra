import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/services.dart' show rootBundle;
import 'package:meta/meta.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../../core/utils/medicine_parser.dart';
import '../../../core/utils/search_normalizer.dart';
import '../../models/enums.dart';
import '../../models/medicine.dart';

/// Asset path of the pre-built catalog database produced by
/// `tool/build_drug_db.dart` (the Egyptian drug dataset, CC0).
const String kCatalogAssetPath = 'assets/db/drugs_v1.db';

/// File name of the writable copy placed in the app support directory.
const String kCatalogDbFileName = 'drugs_v1.db';

/// Bump when the bundled database changes so installed apps re-copy it.
const int kCatalogDataVersion = 3;

/// Maximum number of search hits returned to the UI.
const int kCatalogSearchLimit = 30;

/// Read access to the bundled, pre-built SQLite catalog.
///
/// The asset is copied to the app support directory on first use (or after
/// [kCatalogDataVersion] changes) inside a background isolate, then opened with
/// the `sqlite3` native assets build. Search prefers FTS5 and falls back to the
/// indexed normalised columns when the bundled SQLite lacks the module.
class CatalogDatabase {
  CatalogDatabase._(this._db) : usesFts = _probeFts(_db);

  final Database _db;

  /// True when the bundled SQLite exposes the FTS5 module (verified for the
  /// precompiled `sqlite3` build; re-checked here at runtime).
  final bool usesFts;

  /// Opens the bundled catalog, materialising it into [directory] when given
  /// (defaults to the platform application support directory).
  static Future<CatalogDatabase> open({Directory? directory}) async {
    final Directory dir = directory ?? await getApplicationSupportDirectory();
    final File dbFile = File(
      '${dir.path}${Platform.pathSeparator}$kCatalogDbFileName',
    );
    final File versionFile = File('${dbFile.path}.version');

    final bool upToDate =
        dbFile.existsSync() &&
        versionFile.existsSync() &&
        versionFile.readAsStringSync().trim() == '$kCatalogDataVersion';

    if (!upToDate) {
      final bytes = (await rootBundle.load(kCatalogAssetPath)).buffer
          .asUint8List();
      final dbPath = dbFile.path;
      final versionPath = versionFile.path;
      await Isolate.run(() {
        final file = File(dbPath);
        file.parent.createSync(recursive: true);
        file.writeAsBytesSync(bytes, flush: true);
        File(versionPath).writeAsStringSync('$kCatalogDataVersion');
      });
    }

    return CatalogDatabase._(sqlite3.open(dbFile.path));
  }

  /// Opens an already-materialised database file. Used by tests and tools.
  factory CatalogDatabase.openFile(String path) =>
      CatalogDatabase._(sqlite3.open(path, mode: OpenMode.readOnly));

  /// Opens a database from raw bytes by materialising a temporary file.
  /// Used by tests that build a small fixture database.
  @visibleForTesting
  factory CatalogDatabase.fromBytes(List<int> bytes) {
    final temp = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}'
      'wafra_${DateTime.now().microsecondsSinceEpoch}.db',
    )..writeAsBytesSync(bytes, flush: true);
    return CatalogDatabase._(sqlite3.open(temp.path));
  }

  static bool _probeFts(Database db) {
    try {
      final rows = db.select(
        "SELECT sqlite_compileoption_used('ENABLE_FTS5') AS v",
      );
      if (rows.isEmpty || rows.first['v'] == 0) {
        return false;
      }
      db.select('SELECT rowid FROM drugs_fts LIMIT 1');
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Total number of catalog rows.
  int count() {
    final rows = _db.select('SELECT COUNT(*) AS c FROM drugs');
    return (rows.first['c'] as int?) ?? 0;
  }

  Future<Medicine?> byId(String id) async {
    final rows = _db.select('SELECT * FROM drugs WHERE id = ? LIMIT 1', [id]);
    return rows.isEmpty ? null : _toMedicine(rows.first);
  }

  /// Every catalog row, ordered by brand. Loaded once and cached by the
  /// repository; used only for ingredient/equivalence scans, never for the
  /// primary search path.
  Future<List<Medicine>> all() async {
    final rows = _db.select('SELECT * FROM drugs ORDER BY brand_norm');
    return [for (final row in rows) _toMedicine(row)];
  }

  Future<List<Medicine>> search(String rawQuery) async {
    final String norm = normalizeSearch(rawQuery);
    if (norm.isEmpty) {
      return const [];
    }
    final List<String> tokens = searchTokens(rawQuery);
    final String prefix = '$norm%';
    final String contains = '%$norm%';

    final seenIds = <String>{};
    final rows = <Row>[];
    void addRows(Iterable<Row> found) {
      for (final row in found) {
        final id = row['id'] as String;
        if (seenIds.add(id)) {
          rows.add(row);
        }
        if (rows.length >= kCatalogSearchLimit) {
          return;
        }
      }
    }

    if (usesFts) {
      final match = _matchExpression(rawQuery);
      if (match != null) {
        try {
          addRows(
            _db.select(
              'SELECT d.* FROM drugs_fts f JOIN drugs d ON d.id = f.id '
              'WHERE drugs_fts MATCH ? '
              'ORDER BY $_rankSql, length(d.brand_norm), d.brand_norm '
              'LIMIT ?',
              [
                match,
                norm,
                prefix,
                contains,
                contains,
                contains,
                contains,
                contains,
                kCatalogSearchLimit,
              ],
            ),
          );
        } catch (_) {
          // Fall through to the indexed LIKE query below.
        }
      }
    }

    if (rows.length < kCatalogSearchLimit) {
      final where = StringBuffer(
        '(d.brand_norm LIKE ? OR d.name_norm LIKE ? OR d.display_norm LIKE ? '
        'OR d.scientific_norm LIKE ? OR d.name_ar_norm LIKE ?)',
      );
      final params = <Object>[contains, contains, contains, contains, contains];
      if (tokens.isNotEmpty) {
        where.write(' OR (');
        for (var i = 0; i < tokens.length; i++) {
          if (i > 0) {
            where.write(' AND ');
          }
          where.write('d.search_index LIKE ?');
          params.add('%${tokens[i]}%');
        }
        where.write(')');
      }
      params.addAll([
        norm,
        prefix,
        contains,
        contains,
        contains,
        contains,
        contains,
        kCatalogSearchLimit,
      ]);
      addRows(
        _db.select(
          'SELECT d.* FROM drugs d WHERE $where '
          'ORDER BY $_rankSql, length(d.brand_norm), d.brand_norm '
          'LIMIT ?',
          params,
        ),
      );
    }

    return [for (final row in rows) _toMedicine(row)];
  }

  /// Match precedence: exact brand, brand prefix, brand/name/display contains,
  /// ingredient, Arabic alias, then a token-only match.
  static const String _rankSql =
      'CASE '
      'WHEN d.brand_norm = ? THEN 0 '
      'WHEN d.brand_norm LIKE ? THEN 1 '
      'WHEN d.brand_norm LIKE ? OR d.name_norm LIKE ? '
      '  OR d.display_norm LIKE ? THEN 2 '
      'WHEN d.scientific_norm LIKE ? THEN 3 '
      'WHEN d.name_ar_norm LIKE ? THEN 4 '
      'ELSE 5 END';

  /// Medicines whose active ingredients contain [rawQuery] (brand names are
  /// ignored). Powers "search by active ingredient".
  Future<List<Medicine>> byIngredient(
    String rawQuery, {
    int limit = kCatalogSearchLimit,
  }) async {
    final String norm = normalizeSearch(rawQuery);
    if (norm.isEmpty) {
      return const [];
    }
    final rows = _db.select(
      'SELECT * FROM drugs WHERE scientific_norm LIKE ? '
      'ORDER BY length(brand_norm), brand_norm LIMIT ?',
      ['%$norm%', limit],
    );
    return [for (final row in rows) _toMedicine(row)];
  }

  /// Candidate medicines sharing at least one active ingredient with [source].
  /// Used by equivalence matching; the caller still applies the exact rules.
  Future<List<Medicine>> candidatesSharingIngredients(
    Medicine source, {
    int limit = 400,
  }) {
    final tokens = <String>[
      for (final ingredient in source.activeIngredients)
        if (normalizeSearch(ingredient.name).isNotEmpty)
          normalizeSearch(ingredient.name),
    ];
    if (tokens.isEmpty) {
      return Future.value(const []);
    }
    final where = List.filled(
      tokens.length,
      'scientific_norm LIKE ?',
    ).join(' OR ');
    final rows = _db.select(
      'SELECT * FROM drugs WHERE id != ? AND ($where) LIMIT ?',
      [source.id, for (final t in tokens) '%$t%', limit],
    );
    return Future.value(rows.map(_toMedicine).toList());
  }

  String? _matchExpression(String rawQuery) {
    final tokens = searchTokens(rawQuery)
        .map((t) => t.replaceAll(RegExp(r'[^a-z0-9\u0600-\u06FF]'), ''))
        .where((t) => t.isNotEmpty)
        .toList();
    if (tokens.isEmpty) {
      return null;
    }
    return tokens.map((t) => '"$t"*').join(' ');
  }

  Medicine _toMedicine(Row row) {
    final ingredients = _decodeIngredients(row['ingredients'] as String?);
    final formName = row['form'] as String?;
    MedicineForm? form;
    if (formName != null) {
      for (final value in MedicineForm.values) {
        if (value.name == formName) {
          form = value;
          break;
        }
      }
    }
    final strength = row['strength'] as String?;
    final packSize = row['pack_size'];
    final price = row['price_egp'];

    final brandEn = row['brand'] as String;
    final nameAr = row['name_ar'] as String?;
    final display = (row['display_name'] as String?)?.trim();
    final name = (display == null || display.isEmpty)
        ? MedicineParser.cleanDisplayName(brandEn)
        : display;
    return Medicine(
      id: row['id'] as String,
      name: name,
      brand: brandEn,
      arabicName: (nameAr == null || nameAr.trim().isEmpty)
          ? null
          : nameAr.trim(),
      activeIngredients: ingredients,
      category: _cleanCategory(row['drug_class'] as String?),
      forms: form == null ? const [] : [form],
      strengths: strength == null ? const [] : [strength],
      packSize: packSize is int ? packSize : null,
      referencePriceEgp: price is num ? price.toDouble() : null,
    );
  }

  static List<ActiveIngredient> _decodeIngredients(String? json) {
    if (json == null || json.isEmpty) {
      return const [];
    }
    try {
      final decoded = jsonDecode(json);
      if (decoded is! List) {
        return const [];
      }
      return [
        for (final item in decoded)
          if (item is Map && item['id'] is String && item['name'] is String)
            ActiveIngredient(
              id: item['id'] as String,
              name: item['name'] as String,
            ),
      ];
    } catch (_) {
      return const [];
    }
  }

  /// Cleaned Arabic brand when available (the dataset often appends " /"),
  /// otherwise the English brand.
  static String displayName(String brand, String? nameAr) {
    // One casing rule for every display name: title case. Arabic [nameAr] is
    // retained only for search/normalisation, not for display.
    final trimmed = brand.trim();
    return trimmed.isEmpty ? brand : MedicineParser.cleanDisplayName(trimmed);
  }

  static String? _cleanCategory(String? drugClass) {
    if (drugClass == null || drugClass.isEmpty) {
      return null;
    }
    return drugClass.split('.').first.trim();
  }

  void dispose() => _db.close();
}
