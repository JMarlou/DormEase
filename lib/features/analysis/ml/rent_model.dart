import 'package:dormease/features/analysis/ml/linear_regression.dart';

/// What the rent model needs to know about one room listing.
class RentModelInput {
  const RentModelInput({
    required this.roomType,
    required this.amenityCount,
    required this.campusMeters,
    required this.jeepStopMeters,
    required this.price,
  });

  final String roomType;
  final int amenityCount;

  /// Straight-line distance to campus; null when unknown.
  final double? campusMeters;

  /// Straight-line distance to the nearest stop on the jeepney route.
  final double? jeepStopMeters;

  /// Listed monthly rent (the target). Only used when fitting.
  final int price;
}

/// One learned effect, in plain words.
class RentEffect {
  const RentEffect(this.label, this.pesos);

  /// e.g. "Single room (vs Bedspace)", "Each extra amenity".
  final String label;

  /// Change in predicted monthly rent for that feature.
  final double pesos;
}

/// "What should a room like this cost?" — expected monthly rent from
/// room type, amenity count, distance to campus and walk to the jeepney.
///
/// Uses [LinearRegression]; with too few rooms to fit reliably it falls
/// back to the median rent of the room type.
class RentModel {
  RentModel._({
    required List<String> dummyTypes,
    required String baselineType,
    required LinearRegression? regression,
    required Map<String, int> typeMedian,
    required double meanCampusKm,
    required double meanStopKm,
    required this.fitMetrics,
    required this.cvMetrics,
  }) : _dummyTypes = dummyTypes,
       _baselineType = baselineType,
       _regression = regression,
       _typeMedian = typeMedian,
       _meanCampusKm = meanCampusKm,
       _meanStopKm = meanStopKm;

  final List<String> _dummyTypes;
  final String _baselineType;
  final LinearRegression? _regression;
  final Map<String, int> _typeMedian;
  final double _meanCampusKm;
  final double _meanStopKm;

  /// In-sample fit (how well it describes the data it saw).
  final RegressionMetrics? fitMetrics;

  /// 5-fold cross-validated (how well it predicts rooms it hasn't seen).
  final RegressionMetrics? cvMetrics;

  /// Below this many rooms per feature, use the room-type median instead.
  static const int minRoomsPerFeature = 3;

  bool get usesRegression => _regression != null;

  factory RentModel.fit(List<RentModelInput> rooms) {
    final byType = <String, List<int>>{};
    for (final r in rooms) {
      byType.putIfAbsent(r.roomType, () => []).add(r.price);
    }
    final typeMedian = {
      for (final e in byType.entries) e.key: _median(e.value),
    };
    // Baseline = most common type; others become 0/1 columns.
    final types = byType.keys.toList()
      ..sort((a, b) => byType[b]!.length.compareTo(byType[a]!.length));
    final baseline = types.isEmpty ? '' : types.first;
    final dummies = types.skip(1).toList();

    double meanKm(Iterable<double?> metres) {
      final known = [for (final m in metres) if (m != null) m];
      return known.isEmpty ? 0 : known.reduce((a, b) => a + b) / known.length / 1000;
    }

    final draft = RentModel._(
      dummyTypes: dummies,
      baselineType: baseline,
      regression: null,
      typeMedian: typeMedian,
      meanCampusKm: meanKm(rooms.map((r) => r.campusMeters)),
      meanStopKm: meanKm(rooms.map((r) => r.jeepStopMeters)),
      fitMetrics: null,
      cvMetrics: null,
    );

    final x = [for (final r in rooms) draft._features(r)];
    final y = [for (final r in rooms) r.price.toDouble()];
    final p = draft.featureNames.length + 1;

    LinearRegression? regression;
    RegressionMetrics? cv;
    if (rooms.length >= p * minRoomsPerFeature) {
      regression = LinearRegression.fit(x, y, featureNames: draft.featureNames);
      cv = LinearRegression.crossValidate(x, y);
    }

    final model = RentModel._(
      dummyTypes: dummies,
      baselineType: baseline,
      regression: regression,
      typeMedian: typeMedian,
      meanCampusKm: draft._meanCampusKm,
      meanStopKm: draft._meanStopKm,
      fitMetrics: null,
      cvMetrics: cv,
    );
    final fit = rooms.length < 3
        ? null
        : RegressionMetrics.of(
            [for (final r in rooms) model.predict(r).toDouble()],
            y,
          );
    return RentModel._(
      dummyTypes: dummies,
      baselineType: baseline,
      regression: regression,
      typeMedian: typeMedian,
      meanCampusKm: draft._meanCampusKm,
      meanStopKm: draft._meanStopKm,
      fitMetrics: fit,
      cvMetrics: cv,
    );
  }

  List<String> get featureNames => [
    for (final t in _dummyTypes) 'type=$t',
    'amenities',
    'campus_km',
    'jeep_stop_km',
  ];

  List<double> _features(RentModelInput r) => [
    for (final t in _dummyTypes) r.roomType == t ? 1.0 : 0.0,
    r.amenityCount.toDouble(),
    r.campusMeters == null ? _meanCampusKm : r.campusMeters! / 1000,
    r.jeepStopMeters == null ? _meanStopKm : r.jeepStopMeters! / 1000,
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
    final out = <RentEffect>[
      for (var i = 0; i < _dummyTypes.length; i++)
        RentEffect('${_dummyTypes[i]} (vs $_baselineType)', c[i]),
      RentEffect('Each extra amenity', c[_dummyTypes.length]),
      RentEffect('Every 100 m farther from campus', c[_dummyTypes.length + 1] / 10),
      RentEffect('Every 100 m farther from the jeepney', c[_dummyTypes.length + 2] / 10),
    ];
    out.sort((a, b) => b.pesos.abs().compareTo(a.pesos.abs()));
    return out;
  }

  static int _median(List<int> values) {
    if (values.isEmpty) return 0;
    final s = [...values]..sort();
    final mid = s.length ~/ 2;
    return s.length.isOdd ? s[mid] : ((s[mid - 1] + s[mid]) / 2).round();
  }
}
