import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../shared/models/stock_update.dart';

/// A local outbox of stock updates recorded while offline, waiting to sync.
///
/// Phase 1 has no backend, so "sync" simply finalises the queue against the
/// local catalog: the latest write per (pharmacy, medicine) pair wins. The
/// queue is stored on this device only.
abstract interface class SyncRepository {
  Future<List<PharmacyStockUpdate>> pending();

  /// Adds [update], replacing any queued update for the same pair.
  Future<void> enqueue(PharmacyStockUpdate update);

  Future<void> remove(String pharmacyId, String medicineId);

  Future<void> clear();
}

/// [SyncRepository] backed by one SharedPreferences string of JSON.
class LocalSyncRepository implements SyncRepository {
  static const String _key = 'pharmacy_pending_updates_v1';

  @override
  Future<List<PharmacyStockUpdate>> pending() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) {
        return const [];
      }
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return const [];
      }
      final updates = <PharmacyStockUpdate>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          final update = PharmacyStockUpdate.fromJson(item);
          if (update != null) {
            updates.add(update);
          }
        } else if (item is Map) {
          final update = PharmacyStockUpdate.fromJson(
            item.map((key, value) => MapEntry('$key', value)),
          );
          if (update != null) {
            updates.add(update);
          }
        }
      }
      return updates;
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> enqueue(PharmacyStockUpdate update) async {
    final updates = [...await pending()]
      ..removeWhere(
        (existing) =>
            existing.pharmacyId == update.pharmacyId &&
            existing.medicineId == update.medicineId,
      )
      ..add(update);
    await _save(updates);
  }

  @override
  Future<void> remove(String pharmacyId, String medicineId) async {
    final updates = [...await pending()]
      ..removeWhere(
        (existing) =>
            existing.pharmacyId == pharmacyId &&
            existing.medicineId == medicineId,
      );
    await _save(updates);
  }

  @override
  Future<void> clear() => _save(const []);

  Future<void> _save(List<PharmacyStockUpdate> updates) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (updates.isEmpty) {
        await prefs.remove(_key);
        return;
      }
      await prefs.setString(
        _key,
        jsonEncode([for (final update in updates) update.toJson()]),
      );
    } catch (_) {
      // Best-effort persistence; the in-memory state still drives the UI.
    }
  }
}
