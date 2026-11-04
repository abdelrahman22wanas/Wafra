import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/data/catalog_providers.dart';
import '../../../shared/models/medicine.dart';
import '../data/saved_repository.dart';
import '../domain/saved_items.dart';

final savedRepositoryProvider = Provider<SavedRepository>(
  (ref) => LocalSavedRepository(),
);

/// Locally saved medicine + pharmacy ids.
class SavedNotifier extends AsyncNotifier<SavedIds> {
  @override
  Future<SavedIds> build() async {
    final repo = ref.watch(savedRepositoryProvider);
    return SavedIds(
      medicines: await repo.savedMedicineIds(),
      pharmacies: await repo.savedPharmacyIds(),
    );
  }

  Future<void> toggleMedicine(String medicineId) async {
    final current = state.value ?? const SavedIds();
    final saved = !current.medicines.contains(medicineId);
    await ref.read(savedRepositoryProvider).setMedicineSaved(medicineId, saved);
    final next = {...current.medicines};
    saved ? next.add(medicineId) : next.remove(medicineId);
    state = AsyncData(current.copyWith(medicines: next));
  }

  Future<void> togglePharmacy(String pharmacyId) async {
    final current = state.value ?? const SavedIds();
    final saved = !current.pharmacies.contains(pharmacyId);
    await ref
        .read(savedRepositoryProvider)
        .setPharmacySaved(pharmacyId, saved);
    final next = {...current.pharmacies};
    saved ? next.add(pharmacyId) : next.remove(pharmacyId);
    state = AsyncData(current.copyWith(pharmacies: next));
  }
}

final savedProvider = AsyncNotifierProvider<SavedNotifier, SavedIds>(
  SavedNotifier.new,
);

final isMedicineSavedProvider = Provider.family<bool, String>((
  ref,
  medicineId,
) {
  final saved = ref.watch(savedProvider).value;
  return saved?.medicines.contains(medicineId) ?? false;
});

final isPharmacySavedProvider = Provider.family<bool, String>((
  ref,
  pharmacyId,
) {
  final saved = ref.watch(savedProvider).value;
  return saved?.pharmacies.contains(pharmacyId) ?? false;
});

/// Saved medicines resolved from the catalog, name-sorted.
final savedMedicinesProvider = FutureProvider<List<Medicine>>((ref) async {
  final ids = ref.watch(savedProvider).value?.medicines ?? const <String>{};
  final repo = ref.watch(catalogRepositoryProvider);
  final result = <Medicine>[];
  for (final id in ids) {
    final medicine = await repo.medicineById(id);
    if (medicine != null) {
      result.add(medicine);
    }
  }
  result.sort((a, b) => a.name.compareTo(b.name));
  return result;
});

/// Saved pharmacies resolved from the catalog, name-sorted.
final savedPharmaciesProvider = FutureProvider<List<Pharmacy>>((ref) async {
  final ids = ref.watch(savedProvider).value?.pharmacies ?? const <String>{};
  final repo = ref.watch(catalogRepositoryProvider);
  final result = <Pharmacy>[];
  for (final id in ids) {
    final pharmacy = await repo.pharmacyById(id);
    if (pharmacy != null) {
      result.add(pharmacy);
    }
  }
  result.sort((a, b) => a.name.compareTo(b.name));
  return result;
});
