import 'package:wafra/shared/data/catalog_repository.dart';
import 'package:wafra/shared/models/enums.dart';
import 'package:wafra/shared/models/medicine.dart';

/// Paracetamol — the ingredient shared by the fixtures below and by the seed
/// catalog's Panadol products.
const paracetamolIngredient = ActiveIngredient(
  id: 'ing-paracetamol',
  name: 'باراسيتامول',
);

/// A product whose **strength** was never parsed (`strengths` stays empty) but
/// that would otherwise be a textbook equivalent of Panadol Extra: same
/// ingredient, known dosage form.
const unparsedStrengthMedicine = Medicine(
  id: 'med-unparsed-strength',
  name: 'منتج بلا تركيز',
  activeIngredients: [paracetamolIngredient],
  forms: [MedicineForm.tablet],
);

/// The mirror case: a parsed strength but **no** dosage form.
const unparsedFormMedicine = Medicine(
  id: 'med-unparsed-form',
  name: 'منتج بلا شكل',
  activeIngredients: [paracetamolIngredient],
  strengths: ['500 mg'],
);

/// Control fixture: identical to [unparsedStrengthMedicine] apart from the
/// parsed strength, so the missing field is the only reason the fixture above
/// is excluded.
const parsedControlMedicine = Medicine(
  id: 'med-parsed-control',
  name: 'منتج بتركيز معروف',
  activeIngredients: [paracetamolIngredient],
  forms: [MedicineForm.tablet],
  strengths: ['500 mg'],
);

/// [MockCatalogRepository] plus extra products, so fixtures with a deliberately
/// missing strength or form can be injected without touching the seed data.
class CatalogWithExtraMedicines extends MockCatalogRepository {
  CatalogWithExtraMedicines(List<Medicine> extra) : _extra = [...extra];

  final List<Medicine> _extra;

  @override
  Future<List<Medicine>> allMedicines() async =>
      [...await super.allMedicines(), ..._extra];

  @override
  Future<Medicine?> medicineById(String id) async {
    for (final medicine in _extra) {
      if (medicine.id == id) {
        return medicine;
      }
    }
    return super.medicineById(id);
  }
}
