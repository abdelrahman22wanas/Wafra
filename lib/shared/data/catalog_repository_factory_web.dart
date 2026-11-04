import 'catalog_repository.dart';

/// Web implementation: the in-memory mock catalog (SQLite/`dart:ffi` is not
/// available in the browser).
CatalogRepository createCatalogRepository() => MockCatalogRepository();
