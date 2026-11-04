import 'catalog_repository.dart';
import 'sqlite_catalog_repository.dart';

/// Native implementation: the bundled SQLite drug catalog.
CatalogRepository createCatalogRepository() => SqliteCatalogRepository();
