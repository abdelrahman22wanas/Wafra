import 'package:shared_preferences/shared_preferences.dart';

/// Local persistence for saved medicines and pharmacies.
abstract interface class SavedRepository {
  Future<Set<String>> savedMedicineIds();

  Future<Set<String>> savedPharmacyIds();

  Future<void> setMedicineSaved(String medicineId, bool saved);

  Future<void> setPharmacySaved(String pharmacyId, bool saved);
}

/// [SavedRepository] backed by two SharedPreferences string lists.
class LocalSavedRepository implements SavedRepository {
  static const String _medicinesKey = 'saved_medicines_v1';
  static const String _pharmaciesKey = 'saved_pharmacies_v1';

  @override
  Future<Set<String>> savedMedicineIds() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_medicinesKey) ?? const []).toSet();
  }

  @override
  Future<Set<String>> savedPharmacyIds() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_pharmaciesKey) ?? const []).toSet();
  }

  @override
  Future<void> setMedicineSaved(String medicineId, bool saved) =>
      _toggle(_medicinesKey, medicineId, saved);

  @override
  Future<void> setPharmacySaved(String pharmacyId, bool saved) =>
      _toggle(_pharmaciesKey, pharmacyId, saved);

  Future<void> _toggle(String key, String id, bool saved) async {
    final prefs = await SharedPreferences.getInstance();
    final next = (prefs.getStringList(key) ?? const []).toSet();
    if (saved) {
      next.add(id);
    } else {
      next.remove(id);
    }
    await prefs.setStringList(key, next.toList());
  }
}
