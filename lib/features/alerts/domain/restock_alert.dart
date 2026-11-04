import 'package:flutter/foundation.dart';

/// Radii a patient can pick for a stock alert, in kilometres.
const List<double> kAlertRadiusOptionsKm = [1, 3, 5];

/// Default radius when a patient first follows a medicine.
const double kDefaultAlertRadiusKm = 3;

/// A medicine a patient follows, with the radius they care about.
///
/// Persisted locally only (Phase 1 has no backend). The [medicineName] is kept
/// so the Alerts list can render without a catalog lookup.
@immutable
class RestockAlertSubscription {
  const RestockAlertSubscription({
    required this.medicineId,
    required this.medicineName,
    required this.radiusKm,
    required this.createdAt,
  });

  final String medicineId;
  final String medicineName;
  final double radiusKm;
  final DateTime createdAt;

  RestockAlertSubscription copyWith({double? radiusKm}) =>
      RestockAlertSubscription(
        medicineId: medicineId,
        medicineName: medicineName,
        radiusKm: radiusKm ?? this.radiusKm,
        createdAt: createdAt,
      );

  Map<String, Object?> toJson() => {
    'medicineId': medicineId,
    'medicineName': medicineName,
    'radiusKm': radiusKm,
    'createdAt': createdAt.toIso8601String(),
  };

  static RestockAlertSubscription? fromJson(Map<String, Object?> json) {
    final medicineId = json['medicineId'];
    final medicineName = json['medicineName'];
    final radiusKm = json['radiusKm'];
    final createdAt = json['createdAt'];
    if (medicineId is! String ||
        medicineName is! String ||
        radiusKm is! num ||
        createdAt is! String) {
      return null;
    }
    final parsed = DateTime.tryParse(createdAt);
    if (parsed == null) {
      return null;
    }
    return RestockAlertSubscription(
      medicineId: medicineId,
      medicineName: medicineName,
      radiusKm: radiusKm.toDouble(),
      createdAt: parsed,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RestockAlertSubscription && other.medicineId == medicineId;

  @override
  int get hashCode => medicineId.hashCode;
}

/// One fired alert: a followed medicine is confirmed available at a pharmacy
/// near the patient. [seen] flips to true once the patient opens the Alerts tab;
/// a seen alert is never shown again.
@immutable
class AlertEvent {
  const AlertEvent({
    required this.medicineId,
    required this.medicineName,
    required this.pharmacyId,
    required this.pharmacyName,
    required this.firedAt,
    this.seen = false,
  });

  final String medicineId;
  final String medicineName;
  final String pharmacyId;
  final String pharmacyName;
  final DateTime firedAt;
  final bool seen;

  AlertEvent copyWith({bool? seen}) => AlertEvent(
    medicineId: medicineId,
    medicineName: medicineName,
    pharmacyId: pharmacyId,
    pharmacyName: pharmacyName,
    firedAt: firedAt,
    seen: seen ?? this.seen,
  );

  Map<String, Object?> toJson() => {
    'medicineId': medicineId,
    'medicineName': medicineName,
    'pharmacyId': pharmacyId,
    'pharmacyName': pharmacyName,
    'firedAt': firedAt.toIso8601String(),
    'seen': seen,
  };

  static AlertEvent? fromJson(Map<String, Object?> json) {
    final medicineId = json['medicineId'];
    final medicineName = json['medicineName'];
    final pharmacyId = json['pharmacyId'];
    final pharmacyName = json['pharmacyName'];
    final firedAt = json['firedAt'];
    if (medicineId is! String ||
        medicineName is! String ||
        pharmacyId is! String ||
        pharmacyName is! String ||
        firedAt is! String) {
      return null;
    }
    final parsed = DateTime.tryParse(firedAt);
    if (parsed == null) {
      return null;
    }
    return AlertEvent(
      medicineId: medicineId,
      medicineName: medicineName,
      pharmacyId: pharmacyId,
      pharmacyName: pharmacyName,
      firedAt: parsed,
      seen: json['seen'] == true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AlertEvent &&
      other.medicineId == medicineId &&
      other.pharmacyId == pharmacyId &&
      other.firedAt == firedAt;

  @override
  int get hashCode => Object.hash(medicineId, pharmacyId, firedAt);
}
