import '../../core/config/constants.dart';
import '../models/enums.dart';
import '../models/medicine.dart';
import '../models/stock_update.dart';

/// Twelve mock pharmacies clustered around [kMockCityCenter].
///
/// Phase 1 has no real pharmacy feed, so these are clearly-labelled mocks. They
/// are deliberately varied (24 h, early/late opening) so ranking and the
/// "open now" filter have something meaningful to show.
class MockPharmacies {
  const MockPharmacies._();

  static const List<Pharmacy> all = [
    Pharmacy(
      id: 'ph-alnour',
      name: 'صيدلية النور',
      address: 'شارع البحر الرئيسي، كفر الزيات',
      phone: '+20 100 123 4567',
      geo: GeoPoint(30.8285, 30.8105),
    ),
    Pharmacy(
      id: 'ph-alshifa',
      name: 'صيدلية الشفاء',
      address: 'شارع الجلاء، كفر الزيات',
      phone: '+20 100 123 4568',
      geo: GeoPoint(30.8310, 30.8120),
    ),
    Pharmacy(
      id: 'ph-alhakeem',
      name: 'صيدلية الحكيم',
      address: 'شارع سعد زغلول، كفر الزيات',
      phone: '+20 100 123 4569',
      geo: GeoPoint(30.8290, 30.8085),
      closesAtMinutes: 22 * 60,
    ),
    Pharmacy(
      id: 'ph-alrasheed',
      name: 'صيدلية الرشيد',
      address: 'شارع المحطة، كفر الزيات',
      phone: '+20 100 123 4570',
      geo: GeoPoint(30.8325, 30.8090),
      isOpen24h: true,
    ),
    Pharmacy(
      id: 'ph-almostaqbal',
      name: 'صيدلية المستقبل',
      address: 'شارع الجمهورية، كفر الزيات',
      phone: '+20 100 123 4571',
      geo: GeoPoint(30.8340, 30.8135),
      opensAtMinutes: 9 * 60,
    ),
    Pharmacy(
      id: 'ph-alfarooq',
      name: 'صيدلية الفاروق',
      address: 'شارع بورسعيد، كفر الزيات',
      phone: '+20 100 123 4572',
      geo: GeoPoint(30.8270, 30.8150),
    ),
    Pharmacy(
      id: 'ph-elnasr',
      name: 'صيدلية النصر',
      address: 'شارع عبد المنعم رياض، كفر الزيات',
      phone: '+20 100 123 4573',
      geo: GeoPoint(30.8262, 30.8092),
      opensAtMinutes: 8 * 60,
      closesAtMinutes: 23 * 60,
    ),
    Pharmacy(
      id: 'ph-alamal',
      name: 'صيدلية الأمل',
      address: 'شارع ترعة الشرقاوية، كفر الزيات',
      phone: '+20 100 123 4574',
      geo: GeoPoint(30.8352, 30.8068),
    ),
    Pharmacy(
      id: 'ph-elmahaba',
      name: 'صيدلية المحبة',
      address: 'ميدان الساعة، كفر الزيات',
      phone: '+20 100 123 4575',
      geo: GeoPoint(30.8298, 30.8142),
      isOpen24h: true,
    ),
    Pharmacy(
      id: 'ph-elrahman',
      name: 'صيدلية الرحمن',
      address: 'شارع المستشفى العام، كفر الزيات',
      phone: '+20 100 123 4576',
      geo: GeoPoint(30.8331, 30.8160),
    ),
    Pharmacy(
      id: 'ph-elamria',
      name: 'صيدلية العامرية',
      address: 'شارع السوق، كفر الزيات',
      phone: '+20 100 123 4577',
      geo: GeoPoint(30.8255, 30.8123),
      opensAtMinutes: 10 * 60,
    ),
    Pharmacy(
      id: 'ph-elbanafseg',
      name: 'صيدلية البنفسج',
      address: 'شارع كفر الزيات الزراعي، كفر الزيات',
      phone: '+20 100 123 4578',
      geo: GeoPoint(30.8370, 30.8110),
      closesAtMinutes: 23 * 60 + 30,
    ),
  ];

  static Pharmacy byId(String id) =>
      all.firstWhere((pharmacy) => pharmacy.id == id, orElse: () => all.first);
}

/// Deterministic mock stock reports for the real catalog.
///
/// For any (pharmacy, medicine) pair the result is stable within a build, so
/// the demo ranking, freshness badges and "out of stock nearby" flows all have
/// coherent data. A small share of pairs have no report at all.
class MockStockGenerator {
  const MockStockGenerator();

  PharmacyStockUpdate? generate({
    required String pharmacyId,
    required String medicineId,
    required DateTime now,
  }) {
    final hash = _hash('$pharmacyId|$medicineId');

    // ~1 in 11 pairs has never been reported.
    if (hash % 11 == 0) {
      return null;
    }

    final status = switch (hash % 5) {
      0 || 1 || 2 => StockStatus.inStock,
      3 => StockStatus.low,
      _ => StockStatus.out,
    };

    final ageMinutes = switch ((hash >> 3) % 4) {
      0 => 5 + (hash % 45),
      1 => 60 + (hash % 180),
      2 => 60 * 30 + (hash % (60 * 18)),
      _ => 20 + (hash % 100),
    };

    return PharmacyStockUpdate(
      pharmacyId: pharmacyId,
      medicineId: medicineId,
      status: status,
      reportedAt: now.subtract(Duration(minutes: ageMinutes)),
      confirmedByPharmacist: true,
    );
  }

  static int _hash(String value) {
    var hash = 0x811c9dc5;
    for (final unit in value.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash;
  }
}
