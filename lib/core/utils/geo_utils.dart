import 'dart:math' as math;

import '../config/constants.dart';

/// Great-circle distance between two points, in kilometres.
double distanceKm(GeoPoint a, GeoPoint b) {
  const earthRadiusKm = 6371.0;
  final dLat = _toRadians(b.latitude - a.latitude);
  final dLon = _toRadians(b.longitude - a.longitude);
  final lat1 = _toRadians(a.latitude);
  final lat2 = _toRadians(b.latitude);

  final h = math.pow(math.sin(dLat / 2), 2) +
      math.cos(lat1) * math.cos(lat2) * math.pow(math.sin(dLon / 2), 2);
  return earthRadiusKm * 2 * math.asin(math.min(1.0, math.sqrt(h.toDouble())));
}

double _toRadians(double degrees) => degrees * math.pi / 180.0;

/// Formats a distance for display, e.g. `1.2 km` / `800 m`.
String formatDistance(double km) {
  if (km < 1) {
    return '${(km * 1000).round()} m';
  }
  return '${km.toStringAsFixed(km < 10 ? 1 : 0)} km';
}
