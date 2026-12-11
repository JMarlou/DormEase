import 'dart:math' as math;

/// Ordinary least-squares linear regression, y ≈ b0 + b1·x1 + … + bp·xp.
///
/// Knows nothing about dorms or rent: numbers in, numbers out. Fit with
/// [LinearRegression.fit], evaluate with [evaluate] or [crossValidate].
class LinearRegression {
  const LinearRegression._({
    required this.intercept,
    required this.coefficients,
    required this.featureNames,
  });

  final double intercept;
  final List<double> coefficients;
  final List<String> featureNames;

  /// Fits on rows [x] (each a list of p features) and targets [y].
  ///
  /// Solves the normal equations (XᵀX + λI)β = Xᵀy with a tiny [ridge] on
  /// the non-intercept terms for numerical stability. Returns null when the
  /// data can't be fit (empty, mismatched, or perfectly collinear).
  static LinearRegression? fit(
    List<List<double>> x,
    List<double> y, {
    List<String>? featureNames,
    double ridge = 1e-6,
  }) {
    final n = y.length;
    if (n == 0 || x.length != n) return null;
    final p = x.first.length;
    final k = p + 1; // + intercept

    final xtx = List.generate(k, (_) => List.filled(k, 0.0));
    final xty = List.filled(k, 0.0);
    for (var r = 0; r < n; r++) {
      final row = [1.0, ...x[r]];
      for (var i = 0; i < k; i++) {
        xty[i] += row[i] * y[r];
        for (var j = 0; j < k; j++) {
          xtx[i][j] += row[i] * row[j];
        }
      }
    }
    for (var i = 1; i < k; i++) {
      xtx[i][i] += ridge;
    }

    final beta = _solve(xtx, xty);
    if (beta == null) return null;
    return LinearRegression._(
      intercept: beta[0],
      coefficients: beta.sublist(1),
      featureNames: featureNames ?? [for (var i = 0; i < p; i++) 'x$i'],
    );
  }

  double predict(List<double> row) {
    var y = intercept;
    for (var i = 0; i < coefficients.length; i++) {
      y += coefficients[i] * row[i];
    }
    return y;
  }

  /// In-sample metrics on ([x], [y]).
  RegressionMetrics evaluate(List<List<double>> x, List<double> y) =>
      RegressionMetrics.of([for (final row in x) predict(row)], y);

  /// k-fold cross-validation: fit on k-1 folds, score on the held-out fold,
  /// and pool the out-of-fold predictions. Rows are shuffled with [seed] so
  /// results are repeatable. Null if there are too few rows.
  static RegressionMetrics? crossValidate(
    List<List<double>> x,
    List<double> y, {
    int folds = 5,
    int seed = 42,
    double ridge = 1e-6,
  }) {
    final n = y.length;
    if (n < folds * 2) return null;
    final order = List.generate(n, (i) => i)..shuffle(math.Random(seed));

    final predicted = List<double?>.filled(n, null);
    for (var f = 0; f < folds; f++) {
      final trainX = <List<double>>[], trainY = <double>[];
      final testIdx = <int>[];
      for (var i = 0; i < n; i++) {
        final idx = order[i];
        if (i % folds == f) {
          testIdx.add(idx);
        } else {
          trainX.add(x[idx]);
          trainY.add(y[idx]);
        }
      }
      final model = fit(trainX, trainY, ridge: ridge);
      if (model == null) return null;
      for (final idx in testIdx) {
        predicted[idx] = model.predict(x[idx]);
      }
    }
    return RegressionMetrics.of([for (final p in predicted) p!], y);
  }

  /// Gaussian elimination with partial pivoting. Null if singular.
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
        for (var c = col; c <= n; c++) {
          m[row][c] -= factor * m[col][c];
        }
      }
    }
    return [for (var i = 0; i < n; i++) m[i][n] / m[i][i]];
  }
}

/// How far predictions are from the truth.
class RegressionMetrics {
  const RegressionMetrics({
    required this.mae,
    required this.rmse,
    required this.rSquared,
    required this.n,
  });

  /// Mean absolute error, in the target's units (pesos for rent).
  final double mae;
  final double rmse;

  /// Share of variance explained (can be negative for a bad model).
  final double rSquared;
  final int n;

  factory RegressionMetrics.of(List<double> predicted, List<double> actual) {
    final n = actual.length;
    if (n == 0) {
      return const RegressionMetrics(mae: 0, rmse: 0, rSquared: 0, n: 0);
    }
    final mean = actual.reduce((a, b) => a + b) / n;
    var abs = 0.0, sq = 0.0, tot = 0.0;
    for (var i = 0; i < n; i++) {
      final e = actual[i] - predicted[i];
      abs += e.abs();
      sq += e * e;
      tot += (actual[i] - mean) * (actual[i] - mean);
    }
    return RegressionMetrics(
      mae: abs / n,
      rmse: math.sqrt(sq / n),
      rSquared: tot == 0 ? 0 : 1 - sq / tot,
      n: n,
    );
  }
}
