import 'package:dormease/core/models/dorm_model.dart';
import 'package:dormease/features/analysis/dorm_market_analysis.dart';
import 'package:dormease/features/analysis/ml/linear_regression.dart';
import 'package:dormease/features/analysis/ml/rent_model.dart';

// The machine-learning part of the Analysis feature, kept apart from the
// descriptive market snapshot (DormMarketAnalysis). Fits [RentModel] on the
// current listings and judges every room's price against it.

enum PriceBadge { goodDeal, fair, pricey }

extension PriceBadgeLabel on PriceBadge {
  String get label => switch (this) {
    PriceBadge.goodDeal => 'Good deal',
    PriceBadge.fair => 'Fair price',
    PriceBadge.pricey => 'Pricey',
  };
}

/// A room's listed rent compared with what the model expects.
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
  double get delta =>
      expected == 0 ? 0 : (listing.price - expected) / expected;
}

class PriceModelAnalysis {
  const PriceModelAnalysis._({
    required this.model,
    required this.fairPrices,
  });

  static const double badgeBand = 0.10; // ±10%, as in the notebook

  final RentModel? model;
  final List<FairPrice> fairPrices;

  static const empty = PriceModelAnalysis._(model: null, fairPrices: []);

  factory PriceModelAnalysis.from(
    List<Dorm> dorms, {
    double campusLatitude = kCampusLatitude,
    double campusLongitude = kCampusLongitude,
  }) {
    final priced = DormMarketAnalysis.flattenRooms(
      dorms,
      campusLatitude,
      campusLongitude,
    ).where((r) => r.hasPrice).toList();
    if (priced.isEmpty) return empty;

    RentModelInput input(RoomListing r) => RentModelInput(
      roomType: r.roomType,
      amenityCount: r.amenities.length,
      campusMeters: r.distanceM,
      price: r.price,
    );

    final model = RentModel.fit([for (final r in priced) input(r)]);
    final fairPrices = [
      for (final r in priced) _judge(r, model.predict(input(r))),
    ];
    return PriceModelAnalysis._(model: model, fairPrices: fairPrices);
  }

  bool get isEmpty => fairPrices.isEmpty;
  bool get usesRegression => model?.usesRegression ?? false;

  RegressionMetrics? get fit => model?.fitMetrics;
  RegressionMetrics? get cv => model?.cvMetrics;
  RegressionMetrics? get baselineCv => model?.baselineCvMetrics;
  List<RentEffect> get effects => model?.effects ?? const [];

  /// Positive = the regression predicts unseen rooms better than just using
  /// the room-type median (pesos of average error saved).
  double? get improvementOverBaseline {
    final m = cv, b = baselineCv;
    if (m == null || b == null) return null;
    return b.mae - m.mae;
  }

  int badgeCount(PriceBadge badge) =>
      fairPrices.where((f) => f.badge == badge).length;

  int get goodDealsWithVacancy => fairPrices
      .where((f) => f.badge == PriceBadge.goodDeal && f.listing.isVacant)
      .length;

  /// Good deals that still have a slot, biggest discount first.
  List<FairPrice> topDeals({int limit = 5}) =>
      (fairPrices
              .where(
                (f) => f.badge == PriceBadge.goodDeal && f.listing.isVacant,
              )
              .toList()
            ..sort((a, b) => a.delta.compareTo(b.delta)))
          .take(limit)
          .toList();

  /// Best-priced room (lowest listed-vs-expected) for each dorm.
  Map<String, FairPrice> get bestDealByDorm {
    final out = <String, FairPrice>{};
    for (final f in fairPrices) {
      final id = f.listing.dorm.id;
      final cur = out[id];
      if (cur == null || f.delta < cur.delta) out[id] = f;
    }
    return out;
  }

  static FairPrice _judge(RoomListing r, int expected) {
    final delta = expected == 0 ? 0.0 : (r.price - expected) / expected;
    return FairPrice(
      listing: r,
      expected: expected,
      badge: delta < -badgeBand
          ? PriceBadge.goodDeal
          : delta > badgeBand
          ? PriceBadge.pricey
          : PriceBadge.fair,
    );
  }
}
