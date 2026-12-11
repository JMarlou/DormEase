import 'dart:math' as math;

import 'package:dormease/core/models/dorm_model.dart';

// Port of the "DormEase Analytics Tab" notebook (Fundamentals of Data
// Science, CS-3202) to Dart, so the app computes the same numbers live from
// whatever the Rent tab is showing.
//
// Unit of analysis is the ROOM listing, as in the notebook (a dorm can appear
// more than once). Everything here is pure and synchronous: no Flutter, no
// network, easy to unit test.

/// BatStateU Alangilan campus (OpenStreetMap), same point the notebook uses.
const double kCampusLatitude = 13.78421;
const double kCampusLongitude = 121.07428;

// ============================================================
// INPUT ROWS
// ============================================================

/// One room listing, flattened from [Dorm] / [DormRoom].
class RoomListing {
  const RoomListing({
    required this.dorm,
    required this.roomType,
    required this.price,
    required this.vacantSlots,
    required this.amenities,
    required this.distanceM,
  });

  final Dorm dorm;
  final String roomType;

  /// Monthly rent in pesos; 0 when unpriced (excluded from price stats).
  final int price;
  final int vacantSlots;
  final Set<String> amenities;

  /// Straight-line distance to campus; null when the dorm has no coordinates.
  final double? distanceM;

  bool get hasPrice => price > 0;
  bool get isVacant => vacantSlots > 0;
}

// ============================================================
// OUTPUT PIECES
// ============================================================

class CountStat {
  const CountStat(this.label, this.count);
  final String label;
  final int count;
}

class HistogramBin {
  const HistogramBin({required this.min, required this.max, required this.count});
  final int min;
  final int max; // exclusive
  final int count;
}

/// A point on the rent-vs-distance scatter.
class ScatterPoint {
  const ScatterPoint(this.distanceM, this.rent, this.roomType);
  final double distanceM;
  final int rent;
  final String roomType;
}

/// Rent spread for one room type ("What drives price?").
class TypePriceStat {
  const TypePriceStat({
    required this.roomType,
    required this.median,
    required this.min,
    required this.max,
    required this.count,
  });
  final String roomType;
  final int median;
  final int min;
  final int max;
  final int count;
}

enum PriceBadge { goodDeal, fair, pricey }

extension PriceBadgeLabel on PriceBadge {
  String get label => switch (this) {
    PriceBadge.goodDeal => 'Good deal',
    PriceBadge.fair => 'Fair price',
    PriceBadge.pricey => 'Pricey',
  };
}

/// A room's listed rent compared with what its features predict.
class FairPrice {
  const FairPrice({
    required this.listing,
    required this.expected,
    required this.badge,
  });

  final RoomListing listing;
  final int expected;
  final PriceBadge badge;

  /// -0.25 means listed 25% below expected.
  double get delta => expected == 0 ? 0 : (listing.price - expected) / expected;
}

// ============================================================
// SNAPSHOT
// ============================================================

class DormMarketAnalysis {
  const DormMarketAnalysis({
    required this.dormCount,
    required this.dormsWithVacancy,
    required this.roomCount,
    required this.pricedRoomCount,
    required this.vacantBeds,
    required this.medianRent,
    required this.minRent,
    required this.maxRent,
    required this.averageDistanceM,
    required this.vacantBedsByType,
    required this.rentHistogram,
    required this.scatter,
    required this.distanceRentCorrelation,
    required this.amenityCounts,
    required this.typePrices,
    required this.medianRentByAmenityCount,
    required this.fairPrices,
    required this.modelRSquared,
    required this.topDeals,
    required this.findings,
  });

  static const empty = DormMarketAnalysis(
    dormCount: 0,
    dormsWithVacancy: 0,
    roomCount: 0,
    pricedRoomCount: 0,
    vacantBeds: 0,
    medianRent: 0,
    minRent: 0,
    maxRent: 0,
    averageDistanceM: null,
    vacantBedsByType: [],
    rentHistogram: [],
    scatter: [],
    distanceRentCorrelation: null,
    amenityCounts: [],
    typePrices: [],
    medianRentByAmenityCount: {},
    fairPrices: [],
    modelRSquared: null,
    topDeals: [],
    findings: [],
  );

  // 3.1 Market snapshot
  final int dormCount;
  final int dormsWithVacancy;
  final int roomCount;
  final int pricedRoomCount;
  final int vacantBeds;
  final int medianRent;
  final int minRent;
  final int maxRent;
  final double? averageDistanceM;

  // 3.2 Dashboard
  final List<CountStat> vacantBedsByType; // chart 1
  final List<HistogramBin> rentHistogram; // chart 2
  final List<ScatterPoint> scatter; // chart 3
  final double? distanceRentCorrelation; // chart 3 (Pearson r)
  final List<CountStat> amenityCounts; // chart 4 (rooms per amenity)

  // 3.3 Price drivers
  final List<TypePriceStat> typePrices;
  final Map<int, int> medianRentByAmenityCount;

  // 3.4 Fair price
  final List<FairPrice> fairPrices;
  final double? modelRSquared;
  final List<FairPrice> topDeals;

  // 3.5 Summary
  final List<String> findings;

  bool get isEmpty => dormCount == 0;
  bool get hasPrices => pricedRoomCount > 0;
  int get fullDorms => dormCount - dormsWithVacancy;
  double get vacancyShare => dormCount == 0 ? 0 : dormsWithVacancy / dormCount;

  int badgeCount(PriceBadge badge) =>
      fairPrices.where((f) => f.badge == badge).length;

  int get goodDealsWithVacancy => fairPrices
      .where((f) => f.badge == PriceBadge.goodDeal && f.listing.isVacant)
      .length;

  /// Price badge for one room of a dorm (for future room cards, rec. #1).
  PriceBadge? badgeFor(String dormId, String roomType, int price) {
    for (final f in fairPrices) {
      if (f.listing.dorm.id == dormId &&
          f.listing.roomType == roomType &&
          f.listing.price == price) {
        return f.badge;
      }
    }
    return null;
  }

  factory DormMarketAnalysis.from(
    List<Dorm> dorms, {
    double campusLatitude = kCampusLatitude,
    double campusLongitude = kCampusLongitude,
  }) {
    if (dorms.isEmpty) return empty;

    final rooms = flattenRooms(dorms, campusLatitude, campusLongitude);
    final priced = rooms.where((r) => r.hasPrice).toList();
    final prices = priced.map((r) => r.price).toList()..sort();

    // ---- 3.1 snapshot (dorm level) ----
    final vacantDormIds = {
      for (final r in rooms)
        if (r.isVacant) r.dorm.id,
    };
    final dormDistances = <double>[
      for (final d in dorms)
        if (_distance(d, campusLatitude, campusLongitude) case final double m)
          m,
    ];

    // ---- chart 1: vacant beds by type ----
    final bedsByType = <String, int>{};
    for (final r in rooms) {
      bedsByType[r.roomType] = (bedsByType[r.roomType] ?? 0) + r.vacantSlots;
    }

    // ---- chart 3: rent vs distance ----
    final scatter = [
      for (final r in priced)
        if (r.distanceM != null) ScatterPoint(r.distanceM!, r.price, r.roomType),
    ];

    // ---- chart 4: amenities (rooms that list each) ----
    final amenityRooms = <String, int>{};
    for (final r in rooms) {
      for (final a in r.amenities) {
        amenityRooms[a] = (amenityRooms[a] ?? 0) + 1;
      }
    }

    // ---- 3.3 price drivers ----
    final pricesByType = <String, List<int>>{};
    final pricesByAmenityCount = <int, List<int>>{};
    for (final r in priced) {
      pricesByType.putIfAbsent(r.roomType, () => []).add(r.price);
      pricesByAmenityCount
          .putIfAbsent(r.amenities.length, () => [])
          .add(r.price);
    }
    final typePrices = [
      for (final e in pricesByType.entries)
        TypePriceStat(
          roomType: e.key,
          median: _median(e.value),
          min: e.value.reduce(math.min),
          max: e.value.reduce(math.max),
          count: e.value.length,
        ),
    ]..sort((a, b) => a.median.compareTo(b.median));

    // ---- 3.4 fair price ----
    final model = _FairPriceModel.fit(priced);
    final fairPrices = [
      for (final r in priced) _badge(r, model.predict(r)),
    ];
    final topDeals =
        fairPrices
            .where((f) => f.badge == PriceBadge.goodDeal && f.listing.isVacant)
            .toList()
          ..sort((a, b) => a.delta.compareTo(b.delta));

    final snapshot = DormMarketAnalysis(
      dormCount: dorms.length,
      dormsWithVacancy: vacantDormIds.length,
      roomCount: rooms.length,
      pricedRoomCount: priced.length,
      vacantBeds: rooms.fold(0, (s, r) => s + r.vacantSlots),
      medianRent: _median(prices),
      minRent: prices.isEmpty ? 0 : prices.first,
      maxRent: prices.isEmpty ? 0 : prices.last,
      averageDistanceM: dormDistances.isEmpty
          ? null
          : dormDistances.reduce((a, b) => a + b) / dormDistances.length,
      vacantBedsByType: _sortedCounts(bedsByType),
      rentHistogram: _histogram(prices),
      scatter: scatter,
      distanceRentCorrelation: _pearson(
        [for (final p in scatter) p.distanceM],
        [for (final p in scatter) p.rent.toDouble()],
      ),
      amenityCounts: _sortedCounts(amenityRooms),
      typePrices: typePrices,
      medianRentByAmenityCount: {
        for (final e in pricesByAmenityCount.entries) e.key: _median(e.value),
      },
      fairPrices: fairPrices,
      modelRSquared: model.rSquared,
      topDeals: topDeals.take(5).toList(),
      findings: const [],
    );
    return snapshot._withFindings();
  }

  // ============================================================
  // 3.5 KEY FINDINGS (plain-language, generated from the numbers)
  // ============================================================

  DormMarketAnalysis _withFindings() {
    final out = <String>[];

    if (typePrices.length >= 2) {
      final cheap = typePrices.first;
      final dear = typePrices.last;
      out.add(
        'Room type drives price: median ${formatPeso(cheap.median)} for '
        '${cheap.roomType} vs ${formatPeso(dear.median)} for ${dear.roomType}.',
      );
    }

    final r = distanceRentCorrelation;
    if (r != null) {
      final rText = 'r ≈ ${r.toStringAsFixed(2)}';
      out.add(
        r.abs() < 0.2
            ? 'Distance barely affects rent ($rText). Living close to campus '
                  "doesn't cost extra."
            : r < 0
            ? 'Closer dorms tend to cost more ($rText).'
            : 'Farther dorms tend to cost more ($rText).',
      );
    }

    if (vacantBedsByType.isNotEmpty && vacantBeds > 0) {
      final top = vacantBedsByType.first;
      out.add(
        'Most open beds are ${top.label} (${top.count} of $vacantBeds, '
        '${(top.count * 100 / vacantBeds).round()}%).',
      );
    }

    final deals = badgeCount(PriceBadge.goodDeal);
    if (deals > 0) {
      out.add(
        '$deals ${deals == 1 ? 'room is' : 'rooms are'} priced more than 10% '
        'below what their features suggest; $goodDealsWithVacancy still '
        '${goodDealsWithVacancy == 1 ? 'has' : 'have'} vacancies.',
      );
    }

    if (fullDorms > 0) {
      out.add(
        '$fullDorms ${fullDorms == 1 ? 'dorm is' : 'dorms are'} fully booked.',
      );
    }

    return DormMarketAnalysis(
      dormCount: dormCount,
      dormsWithVacancy: dormsWithVacancy,
      roomCount: roomCount,
      pricedRoomCount: pricedRoomCount,
      vacantBeds: vacantBeds,
      medianRent: medianRent,
      minRent: minRent,
      maxRent: maxRent,
      averageDistanceM: averageDistanceM,
      vacantBedsByType: vacantBedsByType,
      rentHistogram: rentHistogram,
      scatter: scatter,
      distanceRentCorrelation: distanceRentCorrelation,
      amenityCounts: amenityCounts,
      typePrices: typePrices,
      medianRentByAmenityCount: medianRentByAmenityCount,
      fairPrices: fairPrices,
      modelRSquared: modelRSquared,
      topDeals: topDeals,
      findings: out,
    );
  }

  // ============================================================
  // HELPERS
  // ============================================================

  /// Dorm -> room rows. Sample dorms (no rooms) become one row each.
  static List<RoomListing> flattenRooms(
    List<Dorm> dorms,
    double campusLat,
    double campusLon,
  ) {
    final rows = <RoomListing>[];
    for (final dorm in dorms) {
      final distance = _distance(dorm, campusLat, campusLon);
      if (dorm.rooms.isEmpty) {
        rows.add(
          RoomListing(
            dorm: dorm,
            roomType: _cleanType(dorm.roomType),
            price: dorm.price,
            vacantSlots: dorm.status == DormStatus.fullyOccupied
                ? 0
                : (dorm.roomsLeft > 0 ? dorm.roomsLeft : 1),
            amenities: _cleanAmenities(dorm.amenities),
            distanceM: distance,
          ),
        );
        continue;
      }
      for (final room in dorm.rooms) {
        rows.add(
          RoomListing(
            dorm: dorm,
            roomType: _cleanType(room.roomType),
            price: room.monthlyPrice,
            vacantSlots: room.availableSlots,
            amenities: _cleanAmenities(room.amenities),
            distanceM: distance,
          ),
        );
      }
    }
    return rows;
  }

  static String _cleanType(String type) {
    final t = type.trim();
    if (t.isEmpty || t == 'Not specified') return 'Other';
    return t[0].toUpperCase() + t.substring(1);
  }

  static Set<String> _cleanAmenities(List<String> amenities) => {
    for (final a in amenities)
      if (a.trim().isNotEmpty) a.trim().toLowerCase(),
  };

  /// Prefer real coordinates (haversine); fall back to the service's value.
  static double? _distance(Dorm dorm, double campusLat, double campusLon) {
    final lat = dorm.latitude;
    final lon = dorm.longitude;
    if (lat != null &&
        lon != null &&
        (lat != 0 || lon != 0) &&
        lat.abs() <= 90 &&
        lon.abs() <= 180) {
      return _haversine(campusLat, campusLon, lat, lon);
    }
    return dorm.distanceM > 0 ? dorm.distanceM.toDouble() : null;
  }

  static double _haversine(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371000.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(lat2 - lat1);
    final dLon = rad(lon2 - lon1);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(lat1)) *
            math.cos(rad(lat2)) *
            math.pow(math.sin(dLon / 2), 2);
    return 2 * r * math.asin(math.sqrt(a.toDouble()));
  }

  static int _median(List<int> values) {
    if (values.isEmpty) return 0;
    final s = [...values]..sort();
    final mid = s.length ~/ 2;
    return s.length.isOdd ? s[mid] : ((s[mid - 1] + s[mid]) / 2).round();
  }

  static List<CountStat> _sortedCounts(Map<String, int> counts) => [
    for (final e in counts.entries) CountStat(e.key, e.value),
  ]..sort((a, b) => b.count.compareTo(a.count));

  /// ₱500 bins for a narrow spread, ₱1,000 otherwise (max ~10 bars).
  static List<HistogramBin> _histogram(List<int> sorted) {
    if (sorted.isEmpty) return const [];
    final range = sorted.last - sorted.first;
    final width = range <= 4000 ? 500 : (range <= 9000 ? 1000 : 2000);
    final start = (sorted.first ~/ width) * width;
    final bins = <HistogramBin>[];
    for (var lo = start; lo <= sorted.last; lo += width) {
      final hi = lo + width;
      bins.add(
        HistogramBin(
          min: lo,
          max: hi,
          count: sorted.where((p) => p >= lo && p < hi).length,
        ),
      );
    }
    return bins;
  }

  static double? _pearson(List<double> x, List<double> y) {
    final n = x.length;
    if (n < 3) return null;
    final mx = x.reduce((a, b) => a + b) / n;
    final my = y.reduce((a, b) => a + b) / n;
    var sxy = 0.0, sxx = 0.0, syy = 0.0;
    for (var i = 0; i < n; i++) {
      sxy += (x[i] - mx) * (y[i] - my);
      sxx += (x[i] - mx) * (x[i] - mx);
      syy += (y[i] - my) * (y[i] - my);
    }
    if (sxx == 0 || syy == 0) return null;
    return sxy / math.sqrt(sxx * syy);
  }

  static FairPrice _badge(RoomListing r, int expected) {
    final delta = expected == 0 ? 0.0 : (r.price - expected) / expected;
    return FairPrice(
      listing: r,
      expected: expected,
      badge: delta < -0.10
          ? PriceBadge.goodDeal
          : delta > 0.10
          ? PriceBadge.pricey
          : PriceBadge.fair,
    );
  }
}

// ============================================================
// FAIR-PRICE MODEL (notebook 3.4)
// ============================================================

/// Linear estimate of rent from room type (one-hot), distance (km) and
/// amenity count, fit by least squares. Falls back to the median rent of the
/// room type when there are too few rooms to fit reliably.
class _FairPriceModel {
  const _FairPriceModel._({
    required List<String> types,
    required List<double>? coef,
    required Map<String, int> typeMedian,
    required double meanKm,
    this.rSquared,
  }) : _types = types,
       _coef = coef,
       _typeMedian = typeMedian,
       _meanKm = meanKm;

  final List<String> _types; // one-hot columns (baseline type excluded)
  final List<double>? _coef; // [intercept, ...types, distanceKm, amenities]
  final Map<String, int> _typeMedian;
  final double _meanKm; // stands in for unknown distances
  final double? rSquared;

  static const _minRoomsPerFeature = 3;

  factory _FairPriceModel.fit(List<RoomListing> rooms) {
    final byType = <String, List<int>>{};
    for (final r in rooms) {
      byType.putIfAbsent(r.roomType, () => []).add(r.price);
    }
    final typeMedian = {
      for (final e in byType.entries)
        e.key: DormMarketAnalysis._median(e.value),
    };

    // Baseline = most common type; the others become dummy columns.
    final types = byType.keys.toList()
      ..sort((a, b) => byType[b]!.length.compareTo(byType[a]!.length));
    final dummies = types.skip(1).toList();
    final p = 1 + dummies.length + 2;

    final known = [
      for (final r in rooms)
        if (r.distanceM != null) r.distanceM!,
    ];
    final meanKm = known.isEmpty
        ? 0.0
        : known.reduce((a, b) => a + b) / known.length / 1000;

    List<double>? coef;
    if (rooms.length >= p * _minRoomsPerFeature) {
      List<double> features(RoomListing r) => [
        1,
        for (final t in dummies) r.roomType == t ? 1 : 0,
        r.distanceM == null ? meanKm : r.distanceM! / 1000,
        r.amenities.length.toDouble(),
      ];

      // Normal equations (XᵀX + λI)β = Xᵀy, tiny ridge for stability.
      final xtx = List.generate(p, (_) => List.filled(p, 0.0));
      final xty = List.filled(p, 0.0);
      for (final r in rooms) {
        final f = features(r);
        for (var i = 0; i < p; i++) {
          xty[i] += f[i] * r.price;
          for (var j = 0; j < p; j++) {
            xtx[i][j] += f[i] * f[j];
          }
        }
      }
      for (var i = 1; i < p; i++) {
        xtx[i][i] += 1e-6;
      }
      coef = _solve(xtx, xty); // null if singular -> type-median fallback
    }

    final draft = _FairPriceModel._(
      types: dummies,
      coef: coef,
      typeMedian: typeMedian,
      meanKm: meanKm,
    );
    return _FairPriceModel._(
      types: dummies,
      coef: coef,
      typeMedian: typeMedian,
      meanKm: meanKm,
      rSquared: draft._rSquared(rooms),
    );
  }

  int predict(RoomListing r) {
    final c = _coef;
    if (c == null) return _typeMedian[r.roomType] ?? r.price;
    var y = c[0];
    for (var i = 0; i < _types.length; i++) {
      if (r.roomType == _types[i]) y += c[1 + i];
    }
    final km = r.distanceM == null ? _meanKm : r.distanceM! / 1000;
    y += c[1 + _types.length] * km;
    y += c[2 + _types.length] * r.amenities.length;
    return math.max(0, y.round());
  }

  /// Share of rent variation the model explains (notebook: ~78%).
  double? _rSquared(List<RoomListing> rooms) {
    if (rooms.length < 3) return null;
    final mean = rooms.fold<double>(0, (s, r) => s + r.price) / rooms.length;
    var ssRes = 0.0, ssTot = 0.0;
    for (final r in rooms) {
      final res = (r.price - predict(r)).toDouble();
      final dev = r.price - mean;
      ssRes += res * res;
      ssTot += dev * dev;
    }
    if (ssTot == 0) return null;
    return (1 - ssRes / ssTot).clamp(0.0, 1.0).toDouble();
  }

  /// Gaussian elimination with partial pivoting. Returns null if singular.
  static List<double>? _solve(List<List<double>> a, List<double> b) {
    final n = b.length;
    final m = [
      for (var i = 0; i < n; i++) [...a[i], b[i]],
    ];
    for (var col = 0; col < n; col++) {
      var pivot = col;
      for (var row = col + 1; row < n; row++) {
        if (m[row][col].abs() > m[pivot][col].abs()) pivot = row;
      }
      if (m[pivot][col].abs() < 1e-12) return null;
      final tmp = m[col];
      m[col] = m[pivot];
      m[pivot] = tmp;
      for (var row = 0; row < n; row++) {
        if (row == col) continue;
        final factor = m[row][col] / m[col][col];
        for (var k = col; k <= n; k++) {
          m[row][k] -= factor * m[col][k];
        }
      }
    }
    return [for (var i = 0; i < n; i++) m[i][n] / m[i][i]];
  }
}

// ============================================================
// FORMATTING
// ============================================================

/// ₱3500 -> "₱3,500".
String formatPeso(int value) {
  final digits = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return '${value < 0 ? '-' : ''}₱$buffer';
}

/// ₱3,000 -> "₱3k", ₱2,500 -> "₱2.5k".
String formatPesoShort(int value) {
  if (value.abs() < 1000) return formatPeso(value);
  final k = value / 1000;
  final text = k == k.roundToDouble()
      ? k.toStringAsFixed(0)
      : k.toStringAsFixed(1);
  return '₱${text}k';
}

/// 370 -> "370 m", 1240 -> "1.2 km".
String formatDistance(double meters) => meters < 1000
    ? '${meters.round()} m'
    : '${(meters / 1000).toStringAsFixed(1)} km';
