import 'dart:math' as math;

import 'package:dormease/features/analysis/ml/linear_regression.dart';

/// What the rent model needs to know about one room listing.
class RentModelInput {
  const RentModelInput({
    required this.roomType,
    required this.amenityCount,
    required this.campusMeters,
    required this.price,
  });

  final String roomType;
  final int amenityCount;

  /// Straight-line distance to campus; null when unknown.
  final double? campusMeters;

  /// Listed monthly rent (the target). Only used when fitting.
  final int price;
}

/// One learned effect, in plain words.
class RentEffect {
  const RentEffect(this.label, this.pesos);

  /// e.g. "Single (vs Bedspace)", "Each extra amenity".
  final String label;

  /// Change in predicted monthly rent for that feature.
  final double pesos;
}

/// "What should a room like this cost?" — expected monthly rent from room
/// type, amenity count and distance to campus.
///
/// Uses [LinearRegression]; with too few rooms to fit reliably it falls back
/// to the median rent of the room type (the baseline it's compared against).
class RentModel {
  const RentModel._({
    required List<String> dummyTypes,
    required String baselineType,
    required LinearRegression? regression,
    required Map<String, int> typeMedian,
    required double meanCampusKm,
    this.fitMetrics,
    this.cvMetrics,
    this.baselineCvMetrics,
  }) : _dummyTypes = dummyTypes,
       _baselineType = baselineType,
       _regression = regression,
       _typeMedian = typeMedian,
       _meanCampusKm = meanCampusKm;

  final List<String> _dummyTypes;
  final String _baselineType;
  final LinearRegression? _regression;
  final Map<String, int> _typeMedian;
  final double _meanCampusKm;

  /// In-sample fit (how well it describes the rooms it saw).
  final RegressionMetrics? fitMetrics;

  /// 5-fold cross-validated (how well it predicts rooms it hasn't seen).
  final RegressionMetrics? cvMetrics;

  /// Same folds, predicting each room as its type's median rent. If the
  /// regression can't beat this, the extra features aren't helping.
  final RegressionMetrics? baselineCvMetrics;

  /// Below this many rooms per model term, use the room-type median instead.
  static const int minRoomsPerTerm = 3;

  bool get usesRegression => _regression != null;
  String get baselineType => _baselineType;

  factory RentModel.fit(List<RentModelInput> rooms) {
    final byType = <String, List<int>>{};
    for (final r in rooms) {
      byType.putIfAbsent(r.roomType, () => []).add(r.price);
    }
    final typeMedian = {
      for (final e in byType.entries) e.key: _median(e.value),
    };
    // Baseline = most common type; the others become 0/1 columns.
    final types = byType.keys.toList()
      ..sort((a, b) => byType[b]!.length.compareTo(byType[a]!.length));
    final baseline = types.isEmpty ? '' : types.first;
    final dummies = types.skip(1).toList();

    final known = [
      for (final r in rooms)
        if (r.campusMeters != null) r.campusMeters!,
    ];
    final meanKm = known.isEmpty
        ? 0.0
        : known.reduce((a, b) => a + b) / known.length / 1000;

    final draft = RentModel._(
      dummyTypes: dummies,
      baselineType: baseline,
      regression: null,
      typeMedian: typeMedian,
      meanCampusKm: meanKm,
    );
    final x = [for (final r in rooms) draft._features(r)];
    final y = [for (final r in rooms) r.price.toDouble()];
    final terms = draft.featureNames.length + 1;

    LinearRegression? regression;
    RegressionMetrics? cv;
    if (rooms.length >= terms * minRoomsPerTerm) {
      regression = LinearRegression.fit(x, y, featureNames: draft.featureNames);
      cv = LinearRegression.crossValidate(x, y);
    }

    final fitted = RentModel._(
      dummyTypes: dummies,
      baselineType: baseline,
      regression: regression,
      typeMedian: typeMedian,
      meanCampusKm: meanKm,
    );
    return RentModel._(
      dummyTypes: dummies,
      baselineType: baseline,
      regression: regression,
      typeMedian: typeMedian,
      meanCampusKm: meanKm,
      fitMetrics: rooms.length < 3
          ? null
          : RegressionMetrics.of(
              [for (final r in rooms) fitted.predict(r).toDouble()],
              y,
            ),
      cvMetrics: cv,
      baselineCvMetrics: _baselineCv(rooms),
    );
  }

  List<String> get featureNames => [
    for (final t in _dummyTypes) 'type=$t',
    'amenities',
    'campus_km',
  ];

  List<double> _features(RentModelInput r) => [
    for (final t in _dummyTypes) r.roomType == t ? 1.0 : 0.0,
    r.amenityCount.toDouble(),
    r.campusMeters == null ? _meanCampusKm : r.campusMeters! / 1000,
  ];

  /// Expected monthly rent in pesos (never negative).
  int predict(RentModelInput r) {
    final reg = _regression;
    if (reg == null) return _typeMedian[r.roomType] ?? r.price;
    final y = reg.predict(_features(r)).round();
    return y < 0 ? 0 : y;
  }

  /// The learned effects in student-readable units, biggest first.
  List<RentEffect> get effects {
    final reg = _regression;
    if (reg == null) return const [];
    final c = reg.coefficients;
    final n = _dummyTypes.length;
    final out = <RentEffect>[
      for (var i = 0; i < n; i++)
        RentEffect('${_dummyTypes[i]} (vs $_baselineType)', c[i]),
      RentEffect('Each extra amenity', c[n]),
      RentEffect('Every 100 m farther from campus', c[n + 1] / 10),
    ];
    out.sort((a, b) => b.pesos.abs().compareTo(a.pesos.abs()));
    return out;
  }

  /// Room-type median, scored out-of-fold with the same shuffle and folds as
  /// [LinearRegression.crossValidate] so the two are directly comparable.
  static RegressionMetrics? _baselineCv(
    List<RentModelInput> rooms, {
    int folds = 5,
    int seed = 42,
  }) {
    final n = rooms.length;
    if (n < folds * 2) return null;
    final order = List.generate(n, (i) => i)..shuffle(math.Random(seed));
    final predicted = List<double>.filled(n, 0);
    for (var f = 0; f < folds; f++) {
      final train = <String, List<int>>{};
      final all = <int>[];
      final test = <int>[];
      for (var i = 0; i < n; i++) {
        final idx = order[i];
        if (i % folds == f) {
          test.add(idx);
        } else {
          train.putIfAbsent(rooms[idx].roomType, () => []).add(rooms[idx].price);
          all.add(rooms[idx].price);
        }
      }
      final overall = _median(all);
      for (final idx in test) {
        final prices = train[rooms[idx].roomType];
        predicted[idx] = (prices == null ? overall : _median(prices)).toDouble();
      }
    }
    return RegressionMetrics.of(
      predicted,
      [for (final r in rooms) r.price.toDouble()],
    );
  }

  static int _median(List<int> values) {
    if (values.isEmpty) return 0;
    final s = [...values]..sort();
    final mid = s.length ~/ 2;
    return s.length.isOdd ? s[mid] : ((s[mid - 1] + s[mid]) / 2).round();
  }
}
