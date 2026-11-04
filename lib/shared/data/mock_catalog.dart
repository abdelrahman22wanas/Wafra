import '../../core/config/constants.dart';
import '../models/enums.dart';
import '../models/medicine.dart';
import '../models/stock_dispute.dart';
import '../models/stock_update.dart';

/// Seed data for Phase 1. Everything is anchored to a single fixed "now" so
/// freshness demos stay coherent for the lifetime of one app session.
class MockCatalog {
  MockCatalog({DateTime? now}) : now = now ?? DateTime.now() {
    _build();
  }

  final DateTime now;

  late final List<ActiveIngredient> ingredients;
  late final List<Medicine> medicines;
  late final List<Pharmacy> pharmacies;
  late final List<PharmacyStockUpdate> updates;

  /// Seed patient disputes (clearly mock) so the "Needs check" state is
  /// visible in the demo. A dispute never changes a status or a tier.
  late final List<PharmacyDispute> disputes;

  late final Map<String, ActiveIngredient> _ingredientsById;
  late final Map<String, Medicine> _medicinesById;
  late final Map<String, Pharmacy> _pharmaciesById;

  ActiveIngredient ing(String id) => _ingredientsById[id]!;
  Medicine medicine(String id) => _medicinesById[id]!;
  Pharmacy pharmacy(String id) => _pharmaciesById[id]!;

  void _build() {
    final paracetamol = const ActiveIngredient(
      id: 'ing-paracetamol',
      name: 'Paracetamol',
      arabicName: 'باراسيتامول',
    );
    final caffeine = const ActiveIngredient(
      id: 'ing-caffeine',
      name: 'Caffeine',
      arabicName: 'كافيين',
    );
    final ibuprofen = const ActiveIngredient(
      id: 'ing-ibuprofen',
      name: 'Ibuprofen',
      arabicName: 'ايبوبروفين',
    );
    final diclofenac = const ActiveIngredient(
      id: 'ing-diclofenac',
      name: 'Diclofenac',
      arabicName: 'ديكلوفيناك',
    );
    final amoxicillin = const ActiveIngredient(
      id: 'ing-amoxicillin',
      name: 'Amoxicillin',
      arabicName: 'أموكسيسيلين',
    );
    final clavulanic = const ActiveIngredient(
      id: 'ing-clavulanic',
      name: 'Clavulanic acid',
      arabicName: 'حمض الكلافولانيك',
    );
    final cetirizine = const ActiveIngredient(
      id: 'ing-cetirizine',
      name: 'Cetirizine',
      arabicName: 'سيتريزين',
    );

    ingredients = [
      paracetamol,
      caffeine,
      ibuprofen,
      diclofenac,
      amoxicillin,
      clavulanic,
      cetirizine,
    ];
    _ingredientsById = {for (final i in ingredients) i.id: i};

    medicines = [
      const Medicine(
        id: 'med-panadol-extra',
        name: 'Panadol Extra',
        arabicName: 'بانادول إكسترا',
        category: 'مسكن',
        activeIngredients: [
          ActiveIngredient(id: 'ing-paracetamol', name: 'Paracetamol', arabicName: 'باراسيتامول'),
          ActiveIngredient(id: 'ing-caffeine', name: 'Caffeine', arabicName: 'كافيين'),
        ],
        forms: [MedicineForm.tablet],
        strengths: ['500 mg / 65 mg'],
        packSize: 20,
        referencePriceEgp: 30,
      ),
      const Medicine(
        id: 'med-panadol',
        name: 'Panadol',
        arabicName: 'بانادول',
        category: 'مسكن',
        activeIngredients: [
          ActiveIngredient(id: 'ing-paracetamol', name: 'Paracetamol', arabicName: 'باراسيتامول'),
        ],
        forms: [MedicineForm.tablet],
        strengths: ['500 mg'],
        packSize: 20,
        referencePriceEgp: 22.5,
      ),
      const Medicine(
        id: 'med-paracare',
        name: 'Paracare',
        arabicName: 'باراكير',
        category: 'مسكن',
        activeIngredients: [
          ActiveIngredient(id: 'ing-paracetamol', name: 'Paracetamol', arabicName: 'باراسيتامول'),
        ],
        forms: [MedicineForm.tablet],
        strengths: ['500 mg'],
      ),
      const Medicine(
        id: 'med-brufen',
        name: 'Brufen',
        arabicName: 'بروفين',
        category: 'مسكن ومضاد للالتهاب',
        activeIngredients: [
          ActiveIngredient(id: 'ing-ibuprofen', name: 'Ibuprofen', arabicName: 'ايبوبروفين'),
        ],
        forms: [MedicineForm.tablet],
        strengths: ['400 mg'],
        packSize: 20,
        referencePriceEgp: 18,
      ),
      const Medicine(
        id: 'med-febrol',
        name: 'Febrol',
        arabicName: 'فبرول',
        category: 'مسكن ومضاد للالتهاب',
        activeIngredients: [
          ActiveIngredient(id: 'ing-ibuprofen', name: 'Ibuprofen', arabicName: 'ايبوبروفين'),
        ],
        forms: [MedicineForm.tablet],
        strengths: ['400 mg'],
      ),
      const Medicine(
        id: 'med-cataflam',
        name: 'Cataflam',
        arabicName: 'كاتافلام',
        category: 'مسكن ومضاد للالتهاب',
        activeIngredients: [
          ActiveIngredient(id: 'ing-diclofenac', name: 'Diclofenac', arabicName: 'ديكلوفيناك'),
        ],
        forms: [MedicineForm.tablet, MedicineForm.capsule],
        strengths: ['50 mg'],
      ),
      const Medicine(
        id: 'med-augmentin',
        name: 'Augmentin',
        arabicName: 'اوجمنتين',
        category: 'مضاد حيوي',
        activeIngredients: [
          ActiveIngredient(id: 'ing-amoxicillin', name: 'Amoxicillin', arabicName: 'أموكسيسيلين'),
          ActiveIngredient(id: 'ing-clavulanic', name: 'Clavulanic acid', arabicName: 'حمض الكلافولانيك'),
        ],
        forms: [MedicineForm.tablet],
        strengths: ['875 mg / 125 mg'],
        rxStatus: RxStatus.prescriptionOnly,
      ),
      const Medicine(
        id: 'med-amoxicillin',
        name: 'Amoxicillin',
        arabicName: 'اموكسيسيلين',
        category: 'مضاد حيوي',
        activeIngredients: [
          ActiveIngredient(id: 'ing-amoxicillin', name: 'Amoxicillin', arabicName: 'أموكسيسيلين'),
        ],
        forms: [MedicineForm.capsule],
        strengths: ['500 mg'],
        rxStatus: RxStatus.prescriptionOnly,
      ),
      const Medicine(
        id: 'med-zyrtec',
        name: 'Zyrtec',
        arabicName: 'زيرتيك',
        category: 'مضاد حساسية',
        activeIngredients: [
          ActiveIngredient(id: 'ing-cetirizine', name: 'Cetirizine', arabicName: 'سيتريزين'),
        ],
        forms: [MedicineForm.tablet],
        strengths: ['10 mg'],
        packSize: 20,
        referencePriceEgp: 45,
      ),
      const Medicine(
        id: 'med-zyrtec-syrup',
        name: 'Zyrtec Syrup',
        arabicName: 'زيرتيك شراب',
        category: 'مضاد حساسية',
        activeIngredients: [
          ActiveIngredient(id: 'ing-cetirizine', name: 'Cetirizine', arabicName: 'سيتريزين'),
        ],
        forms: [MedicineForm.syrup],
        strengths: ['1 mg / ml'],
      ),
    ];
    _medicinesById = {for (final m in medicines) m.id: m};

    pharmacies = [
      const Pharmacy(
        id: 'ph-alnour',
        name: 'صيدلية النور',
        address: 'شارع البحر الرئيسي، كفر الزيات',
        phone: '+20 100 123 4567',
        geo: GeoPoint(30.8285, 30.8105),
      ),
      const Pharmacy(
        id: 'ph-alshifa',
        name: 'صيدلية الشفاء',
        address: 'شارع الجلاء، كفر الزيات',
        phone: '+20 100 123 4568',
        geo: GeoPoint(30.8310, 30.8120),
      ),
      const Pharmacy(
        id: 'ph-alhakeem',
        name: 'صيدلية الحكيم',
        address: 'شارع سعد زغلول، كفر الزيات',
        phone: '+20 100 123 4569',
        geo: GeoPoint(30.8290, 30.8085),
        closesAtMinutes: 22 * 60,
      ),
      const Pharmacy(
        id: 'ph-alrasheed',
        name: 'صيدلية الرشيد',
        address: 'شارع المحطة، كفر الزيات',
        phone: '+20 100 123 4570',
        geo: GeoPoint(30.8325, 30.8090),
        isOpen24h: true,
      ),
      const Pharmacy(
        id: 'ph-almostaqbal',
        name: 'صيدلية المستقبل',
        address: 'شارع الجمهورية، كفر الزيات',
        phone: '+20 100 123 4571',
        geo: GeoPoint(30.8340, 30.8135),
        opensAtMinutes: 9 * 60,
      ),
      const Pharmacy(
        id: 'ph-alfarooq',
        name: 'صيدلية الفاروق',
        address: 'شارع بورسعيد، كفر الزيات',
        phone: '+20 100 123 4572',
        geo: GeoPoint(30.8270, 30.8150),
      ),
    ];
    _pharmaciesById = {for (final p in pharmacies) p.id: p};

    PharmacyStockUpdate u(
      String pharmacyId,
      String medicineId,
      StockStatus status, {
      required Duration age,
    }) {
      return PharmacyStockUpdate(
        pharmacyId: pharmacyId,
        medicineId: medicineId,
        status: status,
        reportedAt: now.subtract(age),
        confirmedByPharmacist: true,
      );
    }

    // Every report is pharmacist-confirmed; ages span fresh (<1 h), a few
    // hours and over 24 h so each freshness badge is exercised.
    updates = [
      // بانادول إكسترا
      u('ph-alnour', 'med-panadol-extra', StockStatus.inStock, age: const Duration(minutes: 20)),
      u('ph-alshifa', 'med-panadol-extra', StockStatus.out, age: const Duration(minutes: 30)),
      u('ph-alhakeem', 'med-panadol-extra', StockStatus.low, age: const Duration(minutes: 50)),
      u('ph-alrasheed', 'med-panadol-extra', StockStatus.inStock,
          age: const Duration(hours: 3)),
      u('ph-almostaqbal', 'med-panadol-extra', StockStatus.inStock,
          age: const Duration(hours: 26)),

      // بانادول
      u('ph-alnour', 'med-panadol', StockStatus.inStock, age: const Duration(minutes: 80)),
      u('ph-alhakeem', 'med-panadol', StockStatus.inStock, age: const Duration(hours: 2)),
      u('ph-alshifa', 'med-panadol', StockStatus.low, age: const Duration(hours: 4)),
      u('ph-alrasheed', 'med-panadol', StockStatus.out, age: const Duration(minutes: 40)),
      u('ph-almostaqbal', 'med-panadol', StockStatus.inStock,
          age: const Duration(hours: 20)),
      u('ph-alfarooq', 'med-panadol', StockStatus.inStock,
          age: const Duration(hours: 5)),

      // باراكير
      u('ph-alnour', 'med-paracare', StockStatus.inStock, age: const Duration(minutes: 10)),
      u('ph-alfarooq', 'med-paracare', StockStatus.low, age: const Duration(hours: 2)),
      u('ph-alrasheed', 'med-paracare', StockStatus.inStock, age: const Duration(minutes: 25)),

      // بروفين / فِبرول
      u('ph-alshifa', 'med-brufen', StockStatus.inStock, age: const Duration(minutes: 15)),
      u('ph-alnour', 'med-brufen', StockStatus.out, age: const Duration(hours: 1)),
      u('ph-alfarooq', 'med-febrol', StockStatus.inStock, age: const Duration(minutes: 45)),
      u('ph-almostaqbal', 'med-febrol', StockStatus.low, age: const Duration(minutes: 30)),

      // كاتافلام
      u('ph-alhakeem', 'med-cataflam', StockStatus.inStock, age: const Duration(minutes: 12)),
      u('ph-alrasheed', 'med-cataflam', StockStatus.low, age: const Duration(hours: 3)),

      // اوجمنتين / اموكسيسيلين
      u('ph-alnour', 'med-augmentin', StockStatus.inStock, age: const Duration(minutes: 35)),
      u('ph-alfarooq', 'med-amoxicillin', StockStatus.inStock, age: const Duration(minutes: 18)),
      u('ph-alhakeem', 'med-amoxicillin', StockStatus.out, age: const Duration(hours: 2)),

      // زيرتيك / زيرتيك شراب
      u('ph-alshifa', 'med-zyrtec', StockStatus.inStock, age: const Duration(minutes: 22)),
      u('ph-alnour', 'med-zyrtec', StockStatus.out, age: const Duration(minutes: 55)),
      u('ph-almostaqbal', 'med-zyrtec-syrup', StockStatus.inStock,
          age: const Duration(minutes: 40)),
    ];

    disputes = [
      PharmacyDispute(
        pharmacyId: 'ph-alnour',
        medicineId: 'med-panadol-extra',
        reason: StockDisputeReason.notThere,
        reportedAt: now.subtract(const Duration(hours: 4)),
        reporterId: 'mock-install',
      ),
      PharmacyDispute(
        pharmacyId: 'ph-almostaqbal',
        medicineId: 'med-panadol-extra',
        reason: StockDisputeReason.closed,
        reportedAt: now.subtract(const Duration(hours: 30)),
        reporterId: 'mock-install',
        note: 'كانت مغلقة وقت الزيارة.',
      ),
      PharmacyDispute(
        pharmacyId: 'ph-alfarooq',
        medicineId: 'med-panadol',
        reason: StockDisputeReason.wrongItem,
        reportedAt: now.subtract(const Duration(hours: 10)),
        reporterId: 'mock-install',
      ),
    ];
  }
}