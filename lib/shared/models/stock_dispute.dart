import 'package:flutter/foundation.dart';

import '../../core/config/ranking_config.dart';

/// Why a patient thinks the reported stock for a (pharmacy, medicine) pair is
/// wrong. Replaces the old "in stock / low / out of stock" choices: a patient
/// never sets a status, only reports a problem.
enum StockDisputeReason { notThere, wrongItem, closed }

/// A patient report that the stock record for one (pharmacy, medicine) pair is
/// wrong.
///
/// A dispute never sets or refreshes [StockStatus] and never moves a pharmacy
/// between tiers. It may only (a) mark the record "Needs check" in the UI and
/// (b) lower that record's confidence / the pharmacy's reliability input.
///
/// Only a confirmed update (pharmacist, or later a POS sync) sets or refreshes
/// status, and a confirmed update clears any dispute for the pair.
@immutable
class PharmacyDispute {
  const PharmacyDispute({
    required this.pharmacyId,
    required this.medicineId,
    required this.reason,
    required this.reportedAt,
    required this.reporterId,
    this.note,
  });

  final String pharmacyId;
  final String medicineId;
  final StockDisputeReason reason;
  final DateTime reportedAt;

  /// Anonymous per-install id (never a phone number). Used only to enforce the
  /// one-report-per-record-per-day limit.
  final String reporterId;

  /// Free-text note (max 200 chars). Shown to pharmacies only, never to other
  /// patients.
  final String? note;

  /// Whether this dispute still affects display/confidence at [now]. Disputes
  /// expire after [RankingConfig.disputeExpiry] so a stale complaint cannot
  /// suppress a record forever.
  bool isActiveAt(DateTime now) =>
      now.difference(reportedAt) < RankingConfig.disputeExpiry;

  @override
  bool operator ==(Object other) =>
      other is PharmacyDispute &&
      other.pharmacyId == pharmacyId &&
      other.medicineId == medicineId &&
      other.reason == reason &&
      other.reportedAt == reportedAt &&
      other.reporterId == reporterId &&
      other.note == note;

  @override
  int get hashCode =>
      Object.hash(pharmacyId, medicineId, reason, reportedAt, reporterId, note);
}
