import '../../core/config/constants.dart';
import '../../core/config/ranking_config.dart';
import '../models/enums.dart';
import '../models/medicine.dart';
import '../models/stock_dispute.dart';
import '../models/stock_update.dart';
import 'stock_types.dart';

/// Display tiers. Order matters: a pharmacy reporting `out` must never rank
/// above an `in`/`low` pharmacy, fresh beats stale ("Unconfirmed"), and a
/// pharmacy with no data always ranks last (never presented as a match).
///
/// Tiers are derived from the confirmed [StockStatus] only. A patient dispute
/// never moves a record between tiers; it only flags "Needs check" and lowers
/// the record's reliability input.
enum StockTier { availableFresh, availableStale, outOfStock, unknown }

/// A pharmacy ordered for one medicine search result.
class RankedPharmacy {
  const RankedPharmacy({
    required this.pharmacy,
    required this.update,
    required this.score,
    required this.tier,
    required this.unconfirmed,
    this.needsCheck = false,
  });

  final Pharmacy pharmacy;
  final PharmacyStockUpdate? update;
  final double score;
  final StockTier tier;
  final bool unconfirmed;

  /// Whether an active patient dispute flags this record "Needs check".
  final bool needsCheck;

  bool get hasAvailable =>
      update?.status == StockStatus.inStock || update?.status == StockStatus.low;
}

/// Whether [dispute] is still active (unexpired) at [now].
bool hasActiveDispute(PharmacyDispute? dispute, DateTime now) =>
    dispute != null && dispute.isActiveAt(now);

/// The single availability signal a [StockCandidate] carries at [now].
///
/// This is the shared building block behind both ranking tiers and stock
/// alerts, so the "confirmed + fresh + available" rule lives in one place.
enum StockSignal {
  /// Confirmed (trusted source), available and within the freshness window.
  confirmedFresh,

  /// Confirmed and available, but older than [kStockFreshnessThreshold].
  confirmedStale,

  /// An active patient dispute flags the record "Needs check".
  needsCheck,

  /// No usable report: missing, expired-only, or `out` of stock.
  none,
}

/// Classifies [candidate] at [now]. A dispute always wins over status, matching
/// the ranking rule that disputed records are never counted as confirmed stock.
StockSignal classifyCandidate(StockCandidate candidate, DateTime now) {
  if (hasActiveDispute(candidate.dispute, now)) {
    return StockSignal.needsCheck;
  }
  final update = candidate.update;
  if (update == null || !update.status.isAvailable) {
    return StockSignal.none;
  }
  return update.isFreshAt(now)
      ? StockSignal.confirmedFresh
      : StockSignal.confirmedStale;
}

/// Orders [entries] for one medicine search result.
///
/// Weights, tier order and the reliability formula's shape are fixed (see
/// [RankingConfig]); a patient dispute only swaps the reliability input for
/// [RankingConfig.disputedReliability]. It can never promote a tier.
List<RankedPharmacy> rankStockEntries({
  required List<StockCandidate> entries,
  required GeoPoint anchor,
  required DateTime now,
}) {
  final ranked = entries.map((entry) {
    final update = entry.update;
    final status = update?.status;

    final StockTier tier;
    if (status == StockStatus.inStock || status == StockStatus.low) {
      tier = update!.isStaleAt(now)
          ? StockTier.availableStale
          : StockTier.availableFresh;
    } else if (status == StockStatus.out) {
      tier = StockTier.outOfStock;
    } else {
      tier = StockTier.unknown;
    }

    final unconfirmed = update != null && update.isStaleAt(now);
    final needsCheck = hasActiveDispute(entry.dispute, now);

    final freshness = _freshnessScore(update, now);
    final distance = _distanceScore(entry.pharmacy.kmFrom(anchor));
    final openNow = entry.pharmacy.isOpenAt(now) ? 1.0 : 0.4;
    final reliability = needsCheck
        ? RankingConfig.disputedReliability
        : _reliabilityScore(update, unconfirmed);

    final score = (freshness * RankingConfig.freshnessWeight) +
        (distance * RankingConfig.distanceWeight) +
        (openNow * RankingConfig.openNowWeight) +
        (reliability * RankingConfig.reliabilityWeight);

    return RankedPharmacy(
      pharmacy: entry.pharmacy,
      update: update,
      score: score,
      tier: tier,
      unconfirmed: unconfirmed,
      needsCheck: needsCheck,
    );
  }).toList();

  ranked.sort((a, b) {
    final tierCmp = a.tier.index.compareTo(b.tier.index);
    if (tierCmp != 0) {
      return tierCmp;
    }
    return b.score.compareTo(a.score);
  });

  return ranked;
}

double _freshnessScore(PharmacyStockUpdate? update, DateTime now) {
  if (update == null) {
    return 0.4; // neutral until there is a report
  }
  if (update.reportedAt.isAfter(now)) {
    return 1.0;
  }
  final elapsed = now.difference(update.reportedAt);
  if (elapsed <= kStockFreshMinutesWindow) {
    return 1.0;
  }
  if (elapsed >= kStockFreshnessThreshold) {
    return 0.0;
  }
  final total = kStockFreshnessThreshold.inMinutes;
  return 1.0 - (elapsed.inMinutes / total);
}

double _distanceScore(double km) {
  if (km <= 1.0) {
    return 1.0;
  }
  final decay = (km - 1.0) / (RankingConfig.maxRelevantKm - 1.0);
  return (1.0 - decay).clamp(0.0, 1.0);
}

double _reliabilityScore(PharmacyStockUpdate? update, bool unconfirmed) {
  if (unconfirmed) {
    return 0.0; // stale reports cannot contribute reliability
  }
  if (update == null) {
    return RankingConfig.neutralReliability;
  }
  return update.confirmedByPharmacist ? 1.0 : RankingConfig.neutralReliability;
}
