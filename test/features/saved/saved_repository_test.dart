import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wafra/features/saved/data/saved_repository.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('medicines and pharmacies start empty', () async {
    final repo = LocalSavedRepository();
    expect(await repo.savedMedicineIds(), isEmpty);
    expect(await repo.savedPharmacyIds(), isEmpty);
  });

  test('saving then unsaving a medicine round-trips', () async {
    final repo = LocalSavedRepository();
    await repo.setMedicineSaved('med-1', true);
    await repo.setMedicineSaved('med-2', true);
    expect(await repo.savedMedicineIds(), {'med-1', 'med-2'});

    await repo.setMedicineSaved('med-1', false);
    expect(await repo.savedMedicineIds(), {'med-2'});
  });

  test('saving then unsaving a pharmacy round-trips', () async {
    final repo = LocalSavedRepository();
    await repo.setPharmacySaved('ph-1', true);
    expect(await repo.savedPharmacyIds(), {'ph-1'});

    await repo.setPharmacySaved('ph-1', false);
    expect(await repo.savedPharmacyIds(), isEmpty);
  });
}
