import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/medicine.dart';
import '../models/opening_hours.dart';

/// Local, per-device store of pharmacist-edited opening hours.
///
/// Phase 1 has no backend, so hours are persisted on the device only under
/// [key]. Both catalog repositories compose one of these and overlay the stored
/// hours onto the pharmacies they return, so the patient side and ranking see
/// the same schedule the pharmacist saved.
class PharmacyHoursStore {
  PharmacyHoursStore({String? key}) : _key = key ?? 'pharmacy_hours_v1';

  final String _key;
  bool _loaded = false;
  final Map<String, OpeningHours> _cache = {};

  /// Loads from disk once. Best-effort: failures leave the cache empty.
  Future<void> ensureLoaded() async {
    if (_loaded) {
      return;
    }
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) {
        return;
      }
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return;
      }
      decoded.forEach((dynamic id, dynamic value) {
        if (id is! String) {
          return;
        }
        final hours = OpeningHours.fromJson(value);
        if (hours != null) {
          _cache[id] = hours;
        }
      });
    } catch (_) {
      // Best-effort persistence; in-memory edits still drive the UI.
    }
  }

  OpeningHours? hoursFor(String pharmacyId) => _cache[pharmacyId];

  Future<void> setHours(String pharmacyId, OpeningHours hours) async {
    await ensureLoaded();
    _cache[pharmacyId] = hours;
    await _persist();
  }

  Future<void> clear(String pharmacyId) async {
    await ensureLoaded();
    _cache.remove(pharmacyId);
    await _persist();
  }

  /// Returns [pharmacy] with its stored hours applied, or the same instance
  /// when there are none (so equality by identity is preserved for untouched
  /// pharmacies).
  Pharmacy overlay(Pharmacy pharmacy) {
    final hours = _cache[pharmacy.id];
    return hours == null ? pharmacy : pharmacy.withHours(hours);
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode({
          for (final entry in _cache.entries) entry.key: entry.value.toJson(),
        }),
      );
    } catch (_) {
      // Best-effort.
    }
  }
}
