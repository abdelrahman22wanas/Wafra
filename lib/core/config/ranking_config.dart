/// Ranking weights and helpers for ordering pharmacy stock results.
///
/// Only `in` / `low` entries are ranked. `out` entries are never shown above an
/// available entry. Entries older than [kStockFreshnessThreshold] are treated
/// as "Unconfirmed": ranked below fresh entries but never hidden. There is no
/// paid-placement term anywhere in this formula.
///
/// The weights sum to 1.0 and are unit-tested.
class RankingConfig {
  const RankingConfig._();

  static const double freshnessWeight = 0.35;
  static const double distanceWeight = 0.30;
  static const double openNowWeight = 0.15;
  static const double reliabilityWeight = 0.20;

  /// Reliability assigned to a pharmacy with no history yet (neutral 0.5).
  static const double neutralReliability = 0.5;

  /// Reliability used when a record has an active patient dispute. Lower than
  /// [neutralReliability] so a disputed record ranks below a clean confirmed
  /// one, but it never changes the record's tier (tiers stay status-only).
  ///
  /// With a backend, "Needs check" should only be raised once at least two
  /// distinct reporters agree; the UI shows the label with a single report for
  /// now. This is an input value, not a ranking weight.
  static const double disputedReliability = 0.25;

  /// A patient dispute stops affecting confidence/display after this long.
  static const Duration disputeExpiry = Duration(hours: 48);

  /// Distance beyond which the distance score has decayed to zero.
  static const double maxRelevantKm = 10.0;

  static const double weightSum =
      freshnessWeight + distanceWeight + openNowWeight + reliabilityWeight;
}
