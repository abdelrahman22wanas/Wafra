import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wafra/features/barcode/data/barcode_repository.dart';
import 'package:wafra/features/barcode/domain/barcode_link.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  BarcodeLink link(String barcode, String productId, {DateTime? at}) {
    return BarcodeLink(
      barcode: barcode,
      productId: productId,
      source: BarcodeLinkSource.user,
      createdAt: at ?? DateTime(2024, 1, 1),
    );
  }

  test('starts empty', () async {
    final repo = LocalBarcodeRepository();
    expect(await repo.allLinks(), isEmpty);
    expect(await repo.linkOf('12345678'), isNull);
  });

  test('upsert stores a link that can be read back', () async {
    final repo = LocalBarcodeRepository();
    await repo.upsertLink(link('12345678', 'med-1'));
    final stored = await repo.linkOf('12345678');
    expect(stored, isNotNull);
    expect(stored!.productId, 'med-1');
  });

  test('upsert replaces the existing link for the same barcode', () async {
    final repo = LocalBarcodeRepository();
    await repo.upsertLink(link('12345678', 'med-1'));
    await repo.upsertLink(link('12345678', 'med-2'));

    final all = await repo.allLinks();
    expect(all.length, 1, reason: 'one barcode maps to one medicine');
    expect(all.single.productId, 'med-2');
  });

  test('remove deletes only the addressed link', () async {
    final repo = LocalBarcodeRepository();
    await repo.upsertLink(link('11111111', 'med-1'));
    await repo.upsertLink(link('22222222', 'med-2'));

    await repo.removeLink('11111111');

    final all = await repo.allLinks();
    expect(all.map((l) => l.barcode), ['22222222']);
  });

  test('skips corrupt stored entries', () async {
    SharedPreferences.setMockInitialValues({
      'barcode_links_v1': [
        'not json',
        link('12345678', 'med-1').toJsonString(),
      ],
    });

    final all = await LocalBarcodeRepository().allLinks();
    expect(all.length, 1);
    expect(all.single.barcode, '12345678');
  });

  group('BarcodeLink serialization', () {
    test('round-trips every field', () {
      final original = link('12345678', 'med-1', at: DateTime(2024, 5, 6, 7));
      final restored = BarcodeLink.fromJsonString(original.toJsonString());

      expect(restored, isNotNull);
      expect(restored!.barcode, '12345678');
      expect(restored.productId, 'med-1');
      expect(restored.source, BarcodeLinkSource.user);
      expect(restored.createdAt, DateTime(2024, 5, 6, 7));
    });

    test('returns null for malformed json', () {
      expect(BarcodeLink.fromJsonString('nope'), isNull);
      expect(BarcodeLink.fromJsonString('{"barcode":"1"}'), isNull);
    });

    test('returns null when required fields are missing', () {
      expect(BarcodeLink.fromJson(<String, dynamic>{}), isNull);
    });

    test('unknown source values fall back to user', () {
      final json = <String, dynamic>{
        'barcode': '12345678',
        'product_id': 'med-1',
        'source': 'mystery',
        'created_at': 0,
      };
      final restored = BarcodeLink.fromJson(json);
      expect(restored, isNotNull);
      expect(restored!.source, BarcodeLinkSource.user);
    });

    test('reads camelCase keys as well', () {
      final json = <String, dynamic>{
        'barcode': '12345678',
        'productId': 'med-1',
        'createdAt': 0,
      };
      expect(BarcodeLink.fromJson(json)!.productId, 'med-1');
    });
  });
}
