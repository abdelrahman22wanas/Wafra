import 'catalog_repository.dart';
import 'catalog_repository_factory_web.dart'
    if (dart.library.io) 'catalog_repository_factory_io.dart' as impl;

/// Builds the platform's catalog data source.
///
/// Native platforms (Android/iOS/desktop) use the bundled SQLite catalog;
/// web falls back to the in-memory mock catalog because `sqlite3` depends on
/// `dart:ffi`, which is unavailable in the browser.
CatalogRepository createCatalogRepository() => impl.createCatalogRepository();
