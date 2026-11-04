import '../models/medicine.dart';
import '../models/stock_dispute.dart';
import '../models/stock_update.dart';

/// One (pharmacy, medicine) row: the latest confirmed stock report (null when
/// the pharmacy has never reported) and any active patient dispute.
typedef StockCandidate = ({
  Pharmacy pharmacy,
  PharmacyStockUpdate? update,
  PharmacyDispute? dispute,
});

/// One medicine with the latest report a specific pharmacy holds for it.
typedef PharmacyMedicine = ({
  Medicine medicine,
  PharmacyStockUpdate? update,
  PharmacyDispute? dispute,
});

/// A pharmacy's stock listing for the detail page: confirmed in-stock items and
/// a separate "Needs check" group of disputed records.
class PharmacyStockListing {
  const PharmacyStockListing({required this.inStock, required this.needsCheck});

  /// Confirmed available items, most recently confirmed first.
  final List<PharmacyMedicine> inStock;

  /// Records with an active patient dispute, listed separately.
  final List<PharmacyMedicine> needsCheck;

  bool get isEmpty => inStock.isEmpty && needsCheck.isEmpty;
}
