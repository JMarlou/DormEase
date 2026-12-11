import 'dart:math' as math;

import 'package:dormease/core/data/jeepney_routes.dart';
import 'package:dormease/core/data/pois.dart';
import 'package:dormease/core/models/dorm_model.dart';
import 'package:dormease/core/models/poi_model.dart';
import 'package:dormease/core/utils/geo.dart';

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

/// Door-to-destination estimate by jeepney.
class CommuteEstimate {
  const CommuteEstimate({
    required this.destination,
    required this.boardAt,
    required this.walkMinutes,
    required this.rideMinutes,
  });

  final TransitDestination destination;
  final TransitStop boardAt;
  final int walkMinutes;
  final int rideMinutes;

  int get totalMinutes => walkMinutes + rideMinutes;
}

/// Where a dorm stands relative to POIs and the jeepney route.
class DormLocationInsights {
  DormLocationInsights._({
    required this.nearest,
    required this.boardingIndex,
    required this.metersToStop,
  });

  /// Nearest POI per category (categories with no POIs are absent).
  final Map<PoiCategory, PlaceAccess> nearest;

  /// Closest stop on [kMainRoute] and its straight-line distance.
  final int boardingIndex;
  final double metersToStop;

  TransitStop get boardingStop => kMainRoute.stops[boardingIndex];
  int get walkMinutesToStop => walkMinutesFor(metersToStop);

  /// Null when the dorm has no usable coordinates.
  static DormLocationInsights? forDorm(
    Dorm dorm, {
    List<Poi> pois = kPois,
  }) {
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

    var board = 0;
    var boardM = double.infinity;
    for (var i = 0; i < kMainRoute.stops.length; i++) {
      final s = kMainRoute.stops[i];
      final m = haversineMeters(lat, lon, s.latitude, s.longitude);
      if (m < boardM) {
        boardM = m;
        board = i;
      }
    }

    return DormLocationInsights._(
      nearest: nearest,
      boardingIndex: board,
      metersToStop: boardM,
    );
  }

  CommuteEstimate commuteTo(TransitDestination d) {
    var rideMeters = _alongRoute(boardingIndex, d.stopIndex);
    var extra = 0.0;
    final t = d.transferTo;
    if (t != null) {
      final from = kMainRoute.stops[d.stopIndex];
      rideMeters +=
          haversineMeters(from.latitude, from.longitude, t.latitude, t.longitude) *
          kRideDetourFactor;
      extra = kTransferWaitMinutes;
    }
    final rideMinutes = rideMeters / (kJeepneyKmh * 1000 / 60) + extra;
    return CommuteEstimate(
      destination: d,
      boardAt: boardingStop,
      walkMinutes: walkMinutesToStop,
      rideMinutes: rideMinutes.ceil(),
    );
  }

  static final List<double> _cumulative = () {
    final out = <double>[0];
    final stops = kMainRoute.stops;
    for (var i = 1; i < stops.length; i++) {
      final a = stops[i - 1], b = stops[i];
      out.add(
        out.last +
            haversineMeters(a.latitude, a.longitude, b.latitude, b.longitude) *
                kRideDetourFactor,
      );
    }
    return out;
  }();

  static double _alongRoute(int from, int to) =>
      (_cumulative[math.max(from, to)] - _cumulative[math.min(from, to)]);
}

/// Insights for many dorms, computed once per dorm list.
class LocationIndex {
  LocationIndex._(this._byId);

  factory LocationIndex.build(List<Dorm> dorms, {List<Poi> pois = kPois}) => LocationIndex._({
    for (final d in dorms)
      if (DormLocationInsights.forDorm(d, pois: pois) case final i?) d.id: i,
  });

  final Map<String, DormLocationInsights> _byId;

  DormLocationInsights? operator [](String dormId) => _byId[dormId];
}
