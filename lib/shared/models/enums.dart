/// Stock availability as reported by a pharmacy.
///
/// Order matters for ranking: `inStock` and `low` are rankable; `out` is shown
/// below available entries but never above them.
enum StockStatus {
  inStock,
  low,
  out;

  bool get isAvailable => this != StockStatus.out;

  /// Numeric desirability used as a tie-breaker in ranking (higher is better).
  int get availabilityRank => switch (this) {
        StockStatus.inStock => 2,
        StockStatus.low => 1,
        StockStatus.out => 0,
      };
}

/// Pharmaceutical form. Alternatives must match on form as well as ingredient
/// and strength.
enum MedicineForm {
  tablet,
  capsule,
  syrup,
  injection,
  cream,
  drops,
  inhaler,
  ointment,
  suppository,
  sachet,
}

/// Account role. One role per account.
enum UserRole {
  patient,
  pharmacist;

  static UserRole fromWire(String value) => switch (value) {
        'pharmacist' => UserRole.pharmacist,
        _ => UserRole.patient,
      };

  String get wire => name;
}


/// Prescription status of a medicine.
///
/// The public drug dataset has no OTC / prescription flag, so the default is
/// [unknown]. The UI must never present an [unknown] medicine as OTC; it shows
/// "Ask your pharmacist" instead.
enum RxStatus { otc, prescriptionOnly, unknown }
