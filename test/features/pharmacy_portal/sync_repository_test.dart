import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wafra/features/pharmacy_portal/data/sync_repository.dart';
import 'package:wafra/shared/models/enums.dart';
import 'package:wafra/shared/models/stock_update.dart';

const _key = 'pharmacy_pending_updates_v1';

PharmacyStockUpdate _update(String medicineId, StockStatus status) =>
    PharmacyStockUpdate(
      pharmacyId: 'ph-alnour',
      medicineId: medicineId,
      status: status,
      reportedAt: DateTime(2026, 10, 9, 12),
      confirmedByPharmacist: true,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('LocalSyncRepository', () {
    test('starts empty', () async {
      expect(await LocalSyncRepository().pending(), isEmpty);
    });

    test('enqueue replaces any queued update for the same pair', () async {
      final repo = LocalSyncRepository();
      await repo.enqueue(_update('med-a', StockStatus.out));
      await repo.enqueue(_update('med-b', StockStatus.low));
      await repo.enqueue(_update('med-a', StockStatus.inStock));

      final pending = await repo.pending();
      expect(pending.length, 2);
      final a = pending.singleWhere((u) => u.medicineId == 'med-a');
      expect(a.status, StockStatus.inStock);
    });

    test('remove deletes the queued update for a pair', () async {
      final repo = LocalSyncRepository();
      await repo.enqueue(_update('med-a', StockStatus.out));
      await repo.enqueue(_update('med-b', StockStatus.low));

      await repo.remove('ph-alnour', 'med-a');

      final pending = await repo.pending();
      expect(pending.map((u) => u.medicineId), ['med-b']);
    });

    test('clear empties the queue', () async {
      final repo = LocalSyncRepository();
      await repo.enqueue(_update('med-a', StockStatus.out));
      await repo.clear();
      expect(await repo.pending(), isEmpty);
    });

    test('survives a malformed stored payload', () async {
      await LocalSyncRepository().enqueue(_update('med-a', StockStatus.out));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, '{not json');

      expect(await LocalSyncRepository().pending(), isEmpty);
    });

    test('round-trips through json', () async {
      final repo = LocalSyncRepository();
      await repo.enqueue(_update('med-a', StockStatus.low));
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      expect(raw, isNotNull);
      expect(jsonDecode(raw!), isA<List<dynamic>>());

      final restored = await LocalSyncRepository().pending();
      expect(restored.single.status, StockStatus.low);
      expect(restored.single.reportedAt, DateTime(2026, 10, 9, 12));
    });
  });
}
