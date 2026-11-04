import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wafra/shared/data/catalog_providers.dart';
import 'package:wafra/shared/data/catalog_repository.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  ProviderContainer container() => ProviderContainer(
        overrides: [
          catalogRepositoryProvider.overrideWithValue(MockCatalogRepository()),
        ],
      );

  test('migrates v1 Arabic entries to the English display name', () async {
    SharedPreferences.setMockInitialValues({
      'recent_searches_v1': ['بانادول إكسترا', 'غير موجود'],
    });
    final c = container();
    addTearDown(c.dispose);

    final recent = await c.read(recentSearchesProvider.future);

    expect(recent, contains('Panadol Extra'));
    expect(recent, contains('غير موجود'));
    expect(recent, isNot(contains('بانادول إكسترا')));

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('recent_searches_v1'), isNull);
    expect(prefs.getStringList('recent_searches_v2'), recent);
  });

  test('keeps v2 entries untouched', () async {
    SharedPreferences.setMockInitialValues({
      'recent_searches_v2': ['Panadol Extra'],
      'recent_searches_v1': ['بانادول'],
    });
    final c = container();
    addTearDown(c.dispose);

    final recent = await c.read(recentSearchesProvider.future);

    expect(recent, ['Panadol Extra']);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('recent_searches_v1'), isNull);
  });
}
