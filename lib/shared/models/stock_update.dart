import 'package:flutter/foundation.dart';

import '../../core/config/constants.dart';
import 'enums.dart';

/// Who produced a stock report.
///
/// Only a trusted source sets or refreshes [StockStatus]: a pharmacist update
/// or (later) a POS sync. Patient reports never become a status; they are
/// recorded as a [PharmacyDispute] instead. See `stock_dispute.dart`.
enum StockUpdateSource { pharmacist, pos }

/// A single stock report for one (pharmacy, medicine) pair.
///
/// Freshness and confirmation status drive display and ranking:
/// - reports older than [kStockFreshnessThreshold] render as "Unconfirmed".
/// - only confirmed (pharmacist / POS) reports count towards reliability.
@immutable
class PharmacyStockUpdate {
  const PharmacyStockUpdate({
    required this.pharmacyId,
    required this.medicineId,
    required this.status,
    required this.reportedAt,
    required this.confirmedByPharmacist,
    this.source = StockUpdateSource.pharmacist,
  });

  final String pharmacyId;
  final String medicineId;
  final StockStatus status;
  final DateTime reportedAt;
  final bool confirmedByPharmacist;
  final StockUpdateSource source;

  /// Whether the report is new enough to be considered fresh.
  bool isFreshAt(DateTime now) =>
      !reportedAt.isAfter(now) &&
      now.difference(reportedAt) <= kStockFreshnessThreshold;

  /// Whether the report has aged past the freshness window.
  bool isStaleAt(DateTime now) => !isFreshAt(now);

  Map<String, dynamic> toJson() => {
        'pharmacy_id': pharmacyId,
        'medicine_id': medicineId,
        'status': status.name,
        'reported_at': reportedAt.millisecondsSinceEpoch,
        'confirmed': confirmedByPharmacist,
        'source': source.name,
      };

  /// Decodes a report queued for sync. Returns null when the payload is
  /// malformed, so a single bad entry never breaks the queue.
  static PharmacyStockUpdate? fromJson(Map<String, dynamic> json) {
    final pharmacyId = json['pharmacy_id'];
    final medicineId = json['medicine_id'];
    final reportedAt = json['reported_at'];
    if (pharmacyId is! String ||
        medicineId is! String ||
        reportedAt is! int) {
      return null;
    }
    return PharmacyStockUpdate(
      pharmacyId: pharmacyId,
      medicineId: medicineId,
      status: StockStatus.values.firstWhere(
        (value) => value.name == json['status'],
        orElse: () => StockStatus.out,
      ),
      reportedAt: DateTime.fromMillisecondsSinceEpoch(reportedAt),
      confirmedByPharmacist: json['confirmed'] == true,
      source: StockUpdateSource.values.firstWhere(
        (value) => value.name == json['source'],
        orElse: () => StockUpdateSource.pharmacist,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PharmacyStockUpdate &&
      other.pharmacyId == pharmacyId &&
      other.medicineId == medicineId &&
      other.status == status &&
      other.reportedAt == reportedAt &&
      other.confirmedByPharmacist == confirmedByPharmacist &&
      other.source == source;

  @override
  int get hashCode => Object.hash(
    pharmacyId,
    medicineId,
    status,
    reportedAt,
    confirmedByPharmacist,
    source,
  );
}
