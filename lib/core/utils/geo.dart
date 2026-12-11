import 'dart:math' as math;

/// Straight-line (great-circle) distance in metres between two coordinates.
double haversineMeters(double lat1, double lon1, double lat2, double lon2) {
  const earthRadius = 6371000.0;
  double rad(double degrees) => degrees * math.pi / 180;

  final dLat = rad(lat2 - lat1);
  final dLon = rad(lon2 - lon1);
  final sinLat = math.sin(dLat / 2);
  final sinLon = math.sin(dLon / 2);
  final a =
      sinLat * sinLat +
      math.cos(rad(lat1)) * math.cos(rad(lat2)) * sinLon * sinLon;
  return 2 * earthRadius * math.asin(math.sqrt(a));
}

/// True for a usable lat/lng pair (not null, in range, not the 0,0 default).
bool isValidCoordinate(double? lat, double? lon) =>
    lat != null &&
    lon != null &&
    lat.abs() <= 90 &&
    lon.abs() <= 180 &&
    (lat != 0 || lon != 0);
