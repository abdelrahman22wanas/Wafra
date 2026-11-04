import '../../../core/config/constants.dart';
import '../../../shared/domain/ranking.dart';
import '../../../shared/domain/stock_types.dart';
import 'restock_alert.dart';

/// The same (medicine, pharmacy) pair is not alerted twice inside this window.
const Duration kAlertRepeatWindow = Duration(hours: 24);

/// Whether a pharmacy's record for a followed medicine can raise an alert.
///
/// Reuses the shared [classifyCandidate] rule, so an alert fires only for a
/// **confirmed fresh and available** record (never disputed, unconfirmed, stale
/// or out of stock) that sits within the patient's chosen radius. Ranking
/// weights and tiers are not touched.
bool isAlertWorthyCandidate(
  StockCandidate candidate, {
  required GeoPoint anchor,
  required double radiusKm,
  required DateTime now,
}) {
  return classifyCandidate(candidate, now) == StockSignal.confirmedFresh &&
      candidate.pharmacy.kmFrom(anchor) <= radiusKm;
}

/// Why a candidate was (or was not) turned into a new alert.
enum AlertSuppression {
  /// No suppression: a fresh alert may be emitted.
  none,

  /// An earlier alert for this pair has already been seen by the patient.
  seenAlready,

  /// An alert for this pair fired within [kAlertRepeatWindow].
  withinRepeatWindow,
}

/// Applies the de-duplication rules for one (medicine, pharmacy) pair.
AlertSuppression alertSuppressionFor({
  required List<AlertEvent> existing,
  required String medicineId,
  required String pharmacyId,
  required DateTime now,
}) {
  var withinWindow = false;
  for (final event in existing) {
    if (event.medicineId != medicineId || event.pharmacyId != pharmacyId) {
      continue;
    }
    if (event.seen) {
      return AlertSuppression.seenAlready;
    }
    final age = now.difference(event.firedAt);
    if (age >= Duration.zero && age <= kAlertRepeatWindow) {
      withinWindow = true;
    }
  }
  return withinWindow ? AlertSuppression.withinRepeatWindow : AlertSuppression.none;
}
