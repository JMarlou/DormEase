import 'package:dormease/core/models/dorm_model.dart';

/// One bar in the price distribution chart.
class PriceBucket {
  const PriceBucket({
    required this.label,
    required this.min,
    required this.max,
    required this.roomCount,
  });

  final String label;

  /// Inclusive lower bound, in pesos.
  final int min;

  /// Exclusive upper bound, in pesos. `null` means open-ended ("₱4,000+").
  final int? max;

  final int roomCount;
}

/// Rooms of one type (Single, Shared, Bedspace...) across all dorms.
class RoomTypeStat {
  const RoomTypeStat({
    required this.roomType,
    required this.roomCount,
    required this.averagePrice,
    required this.openSlots,
  });

  final String roomType;
  final int roomCount;

  /// Average of priced rooms only. 0 when none of them have a price.
  final int averagePrice;
  final int openSlots;
}

/// How many dorms offer a given amenity.
class AmenityStat {
  const AmenityStat({required this.amenity, required this.dormCount});

  final String amenity;
  final int dormCount;
}

/// A dorm worth looking at first, with the reason it was picked.
class ValuePick {
  const ValuePick({required this.dorm, required this.reason});

  final Dorm dorm;
  final String reason;
}

/// Immutable snapshot of the current search results, ready to display.
///
/// Built by [DormMarketAnalysis.from]; the UI never does math itself.
class DormMarketAnalysis {
  const DormMarketAnalysis({
    required this.dormCount,
    required this.pricedDormCount,
    required this.roomCount,
    required this.averageStartingPrice,
    required this.medianRoomPrice,
    required this.lowestPrice,
    required this.highestPrice,
    required this.openSlots,
    required this.totalCapacity,
    required this.availableDorms,
    required this.fullDorms,
    required this.averageRating,
    required this.ratedDormCount,
    required this.averageWalkMinutes,
    required this.priceBuckets,
    required this.roomTypes,
    required this.amenities,
    required this.valuePicks,
  });

  static const empty = DormMarketAnalysis(
    dormCount: 0,
    pricedDormCount: 0,
    roomCount: 0,
    averageStartingPrice: 0,
    medianRoomPrice: 0,
    lowestPrice: 0,
    highestPrice: 0,
    openSlots: 0,
    totalCapacity: 0,
    availableDorms: 0,
    fullDorms: 0,
    averageRating: 0,
    ratedDormCount: 0,
    averageWalkMinutes: null,
    priceBuckets: [],
    roomTypes: [],
    amenities: [],
    valuePicks: [],
  );

  final int dormCount;
  final int pricedDormCount;
  final int roomCount;

  /// Average of each dorm's cheapest priced room.
  final int averageStartingPrice;
  final int medianRoomPrice;
  final int lowestPrice;
  final int highestPrice;

  final int openSlots;
  final int totalCapacity;
  final int availableDorms;
  final int fullDorms;

  final double averageRating;
  final int ratedDormCount;

  /// `null` when distances are unknown (no campus location set).
  final int? averageWalkMinutes;

  final List<PriceBucket> priceBuckets;
  final List<RoomTypeStat> roomTypes;
  final List<AmenityStat> amenities;
  final List<ValuePick> valuePicks;

  bool get isEmpty => dormCount == 0;
  bool get hasPrices => pricedDormCount > 0;

  /// 0..1 share of beds that are still open.
  double get occupancyOpenShare {
    if (totalCapacity == 0) return 0;
    return (openSlots / totalCapacity).clamp(0.0, 1.0).toDouble();
  }

  /// Builds the snapshot. Pure and synchronous, so it is cheap to unit test.
  factory DormMarketAnalysis.from(List<Dorm> dorms) {
    if (dorms.isEmpty) return empty;

    // Sample data has no rooms, so fall back to the dorm-level price.
    final roomPrices = <int>[];
    for (final dorm in dorms) {
      if (dorm.rooms.isEmpty) {
        if (dorm.hasPrice) roomPrices.add(dorm.price);
      } else {
        roomPrices.addAll(
          dorm.rooms.where((r) => r.hasPrice).map((r) => r.monthlyPrice),
        );
      }
    }
    roomPrices.sort();

    final startingPrices = [
      for (final dorm in dorms)
        if (dorm.hasPrice) dorm.price,
    ];

    final rated = dorms.where((d) => d.reviewCount > 0).toList();
    final located = dorms.where((d) => d.distanceM > 0).toList();

    final roomCount = dorms.fold<int>(
      0,
      (sum, d) => sum + (d.rooms.isEmpty ? 1 : d.rooms.length),
    );
    final capacity = dorms.fold<int>(
      0,
      (sum, d) => sum + d.rooms.fold<int>(0, (s, r) => s + r.capacity),
    );
    final openSlots = dorms.fold<int>(0, (sum, d) => sum + _openSlots(d));
    final available = dorms.where((d) => _openSlots(d) > 0).length;

    return DormMarketAnalysis(
      dormCount: dorms.length,
      pricedDormCount: startingPrices.length,
      roomCount: roomCount,
      averageStartingPrice: _average(startingPrices),
      medianRoomPrice: _median(roomPrices),
      lowestPrice: roomPrices.isEmpty ? 0 : roomPrices.first,
      highestPrice: roomPrices.isEmpty ? 0 : roomPrices.last,
      openSlots: openSlots,
      totalCapacity: capacity,
      availableDorms: available,
      fullDorms: dorms.length - available,
      averageRating: rated.isEmpty
          ? 0
          : rated.fold<double>(0, (s, d) => s + d.rating) / rated.length,
      ratedDormCount: rated.length,
      averageWalkMinutes: located.isEmpty
          ? null
          : _average([for (final d in located) d.walkMinutes]),
      priceBuckets: _buckets(roomPrices),
      roomTypes: _roomTypes(dorms),
      amenities: _amenities(dorms),
      valuePicks: _valuePicks(dorms),
    );
  }

  // ------------------------------------------------------------
  // helpers
  // ------------------------------------------------------------

  /// Sample dorms have no rooms; use `roomsLeft`/status for them.
  static int _openSlots(Dorm dorm) {
    if (dorm.rooms.isNotEmpty) return dorm.totalAvailableSlots;
    if (dorm.status == DormStatus.fullyOccupied) return 0;
    return dorm.roomsLeft > 0 ? dorm.roomsLeft : 1;
  }

  static int _average(List<int> values) => values.isEmpty
      ? 0
      : (values.reduce((a, b) => a + b) / values.length).round();

  static int _median(List<int> sorted) {
    if (sorted.isEmpty) return 0;
    final mid = sorted.length ~/ 2;
    return sorted.length.isOdd
        ? sorted[mid]
        : ((sorted[mid - 1] + sorted[mid]) / 2).round();
  }

  /// Fixed ₱1,000 steps keep bars comparable as filters change.
  static List<PriceBucket> _buckets(List<int> prices) {
    if (prices.isEmpty) return const [];
    const edges = [0, 2000, 3000, 4000, 5000];

    final buckets = <PriceBucket>[];
    for (var i = 0; i < edges.length; i++) {
      final min = edges[i];
      final max = i + 1 < edges.length ? edges[i + 1] : null;
      final count = prices
          .where((p) => p >= min && (max == null || p < max))
          .length;
      buckets.add(
        PriceBucket(
          label: switch ((i, max)) {
            (0, final int m) => 'Under ${_peso(m)}',
            (_, null) => '${_peso(min)}+',
            (_, final int m) => '${_peso(min)}–${_peso(m)}',
          },
          min: min,
          max: max,
          roomCount: count,
        ),
      );
    }

    // Drop empty buckets at the top end so the chart doesn't trail off.
    while (buckets.length > 1 && buckets.last.roomCount == 0) {
      buckets.removeLast();
    }
    return buckets;
  }

  static List<RoomTypeStat> _roomTypes(List<Dorm> dorms) {
    final prices = <String, List<int>>{};
    final counts = <String, int>{};
    final slots = <String, int>{};

    void add(String type, int price, int open) {
      final key = type.trim().isEmpty ? 'Other' : type.trim();
      counts[key] = (counts[key] ?? 0) + 1;
      slots[key] = (slots[key] ?? 0) + open;
      if (price > 0) prices.putIfAbsent(key, () => []).add(price);
    }

    for (final dorm in dorms) {
      if (dorm.rooms.isEmpty) {
        add(dorm.roomType, dorm.price, _openSlots(dorm));
      } else {
        for (final room in dorm.rooms) {
          add(room.roomType, room.monthlyPrice, room.availableSlots);
        }
      }
    }

    return [
      for (final type in counts.keys)
        RoomTypeStat(
          roomType: type,
          roomCount: counts[type]!,
          averagePrice: _average(prices[type] ?? const []),
          openSlots: slots[type] ?? 0,
        ),
    ]..sort((a, b) => b.roomCount.compareTo(a.roomCount));
  }

  static List<AmenityStat> _amenities(List<Dorm> dorms) {
    final counts = <String, int>{};
    for (final dorm in dorms) {
      for (final amenity in dorm.amenities.map((a) => a.toLowerCase()).toSet()) {
        counts[amenity] = (counts[amenity] ?? 0) + 1;
      }
    }
    return [
      for (final e in counts.entries)
        AmenityStat(amenity: e.key, dormCount: e.value),
    ]..sort((a, b) => b.dormCount.compareTo(a.dormCount));
  }

  /// Up to three distinct picks: cheapest open, best rated, closest.
  static List<ValuePick> _valuePicks(List<Dorm> dorms) {
    final open = dorms.where((d) => _openSlots(d) > 0).toList();
    final picks = <ValuePick>[];
    final used = <String>{};

    void pick(Iterable<Dorm> ranked, String Function(Dorm) reason) {
      for (final dorm in ranked) {
        if (used.add(dorm.id)) {
          picks.add(ValuePick(dorm: dorm, reason: reason(dorm)));
          return;
        }
      }
    }

    pick(
      open.where((d) => d.hasPrice).toList()
        ..sort((a, b) => a.price.compareTo(b.price)),
      (d) => 'Cheapest with open slots · ${_peso(d.price)}/mo',
    );
    pick(
      open.where((d) => d.reviewCount > 0).toList()
        ..sort((a, b) => b.rating.compareTo(a.rating)),
      (d) => 'Top rated · ${d.rating.toStringAsFixed(1)}★ '
          '(${d.reviewCount} ${d.reviewCount == 1 ? 'review' : 'reviews'})',
    );
    pick(
      open.where((d) => d.distanceM > 0).toList()
        ..sort((a, b) => a.distanceM.compareTo(b.distanceM)),
      (d) => 'Closest to campus · ${d.walkMinutes} min walk',
    );
    return picks;
  }

  static String _peso(int value) => formatPeso(value);
}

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
