/// App-wide constants that are not design tokens.
///
/// Ranking weights live in `ranking_config.dart`; visual tokens live in
/// `core/theme`. Everything here is a single source of truth for behaviour.
library;

/// Geographic centre used while there is no real pharmacy dataset.
///
/// Phase 1 fakes everything around one city so distances and the map
/// "Open in Google Maps" link are believable.
class GeoPoint {
  const GeoPoint(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  @override
  bool operator ==(Object other) =>
      other is GeoPoint &&
      other.latitude == latitude &&
      other.longitude == longitude;

  @override
  int get hashCode => Object.hash(latitude, longitude);

  @override
  String toString() => 'GeoPoint($latitude, $longitude)';
}

/// Mock city: Kafr Az-Zayyat, Gharbia, Egypt.
const String kMockCityNameAr = 'كفر الزيات';
const String kMockCityNameEn = 'Kafr Az-Zayyat';
const String kMockGovernorateAr = 'الغربية';
const String kMockGovernorateEn = 'Gharbia';
const GeoPoint kMockCityCenter = GeoPoint(30.8300, 30.8100);

/// Default search radius in kilometres.
const double kDefaultSearchRadiusKm = 10.0;

/// Dataset provenance shown on the About screen.
const String kDatasetSourceUrl =
    'https://github.com/karem505/egyptian-drug-database';
const String kDatasetUpdated = 'June 2026';

/// Stock entries older than this are shown as "Unconfirmed" and ranked below
/// fresh entries — but are never hidden.
const Duration kStockFreshnessThreshold = Duration(hours: 24);

/// A stock report is considered "fresh" (full freshness score) up to this age.
const Duration kStockFreshMinutesWindow = Duration(hours: 1);

/// Recent searches are stored locally only (drift); never sent with identity.
const int kRecentSearchesLimit = 10;

/// Egyptian mobile numbers: 11 local digits starting 010 / 011 / 012 / 015.
const String kEgyptCountryCode = '+20';
const String kEgyptMobileRegExp = r'^01[0125][0-9]{8}$';

/// Deep-link scheme for the app (Phase 1: `wafra://` only).
const String kDeepLinkScheme = 'wafra';
