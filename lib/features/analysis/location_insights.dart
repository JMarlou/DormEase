import 'package:dormease/core/data/pois.dart';
import 'package:dormease/core/models/dorm_model.dart';
import 'package:dormease/core/models/poi_model.dart';
import 'package:dormease/core/utils/geo.dart';

/// Walking pace, same as Dorm.walkMinutes (80 m/min ≈ 4.8 km/h).
const double kWalkMetersPerMinute = 80;

/// Streets aren't straight lines; real walks are ~30% longer.
const double kWalkDetourFactor = 1.3;

/// Estimated walking minutes for a straight-line distance.
int walkMinutesFor(double straightMeters) =>
    (straightMeters * kWalkDetourFactor / kWalkMetersPerMinute).ceil();

/// Nearest place of one category.
class PlaceAccess {
  const PlaceAccess(this.poi, this.meters);

  final Poi poi;

  /// Straight-line distance.
  final double meters;

  int get walkMinutes => walkMinutesFor(meters);
}

/// The nearest place of each POI category to one dorm.
class DormLocationInsights {
  const DormLocationInsights._(this.nearest);

  /// Categories with no POIs are absent.
  final Map<PoiCategory, PlaceAccess> nearest;

  /// Null when the dorm has no usable coordinates.
  static DormLocationInsights? forDorm(Dorm dorm, {List<Poi> pois = kPois}) {
    final lat = dorm.latitude, lon = dorm.longitude;
    if (!isValidCoordinate(lat, lon)) return null;
    return forPoint(lat!, lon!, pois: pois);
  }

  static DormLocationInsights forPoint(
    double lat,
    double lon, {
    List<Poi> pois = kPois,
  }) {
    final nearest = <PoiCategory, PlaceAccess>{};
    for (final poi in pois) {
      final m = haversineMeters(lat, lon, poi.latitude, poi.longitude);
      final best = nearest[poi.category];
      if (best == null || m < best.meters) {
        nearest[poi.category] = PlaceAccess(poi, m);
      }
    }
    return DormLocationInsights._(nearest);
  }
}

/// Insights for many dorms, computed once per dorm list.
class LocationIndex {
  LocationIndex._(this._byId);

  factory LocationIndex.build(List<Dorm> dorms, {List<Poi> pois = kPois}) =>
      LocationIndex._({
        for (final d in dorms)
          if (DormLocationInsights.forDorm(d, pois: pois) case final i?) d.id: i,
      });

  final Map<String, DormLocationInsights> _byId;

  DormLocationInsights? operator [](String dormId) => _byId[dormId];
}
