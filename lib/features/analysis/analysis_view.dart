import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:dormease/core/constants/app_colors.dart';
import 'package:dormease/core/constants/app_text.dart';
import 'package:dormease/core/models/dorm_model.dart';
import 'package:dormease/features/analysis/analysis_widgets.dart';
import 'package:dormease/features/analysis/dorm_market_analysis.dart';

/// Analysis tab of the Rent screen, following the "DormEase Analytics Tab"
/// notebook: market snapshot -> statistics dashboard -> price drivers ->
/// key findings. Descriptive only; the regression (fair-price check) lives in
/// the separate Price model view.
///
/// A plain (non-scrolling) column so it sits inside the Rent tab's ListView
/// under the same search box and category chips. All numbers come from
/// [DormMarketAnalysis]; this file only lays them out.
class AnalysisView extends StatelessWidget {
  const AnalysisView({
    super.key,
    required this.dorms,
    required this.isLoading,
    required this.errorMessage,
    required this.onRetry,
    required this.onOpenDorm,
    this.filterLabel,
    this.campusLatitude = kCampusLatitude,
    this.campusLongitude = kCampusLongitude,
  });

  final List<Dorm> dorms;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onRetry;
  final ValueChanged<Dorm> onOpenDorm;
  final String? filterLabel;
  final double campusLatitude;
  final double campusLongitude;

  static const double _maxContentWidth = 760;
  static const double _wideBreakpoint = 600;

  @override
  Widget build(BuildContext context) {
    if (isLoading && dorms.isEmpty) return const AnalysisStateMessage.loading();
    if (errorMessage != null && dorms.isEmpty) {
      return AnalysisStateMessage(
        icon: Icons.cloud_off_rounded,
        title: 'Unable to load dorms',
        body: 'The analysis needs listings to work with.',
        actionLabel: 'Try again',
        onAction: onRetry,
      );
    }

    final a = DormMarketAnalysis.from(
      dorms,
      campusLatitude: campusLatitude,
      campusLongitude: campusLongitude,
    );
    if (a.isEmpty) {
      return const AnalysisStateMessage(
        icon: Icons.insights_rounded,
        title: 'Nothing to analyse',
        body: 'No dorms match your search. Try another search or category.',
      );
    }
    final types = [for (final t in a.typePrices) t.roomType];

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxContentWidth),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= _wideBreakpoint;
              Widget pair(Widget left, Widget right) => wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: left),
                        const SizedBox(width: kAnalysisGap),
                        Expanded(child: right),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [left, const SizedBox(height: kAnalysisGap), right],
                    );

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 3.1 Market snapshot
                  AnalysisHeading(
                    title: 'Market snapshot',
                    subtitle:
                        '${a.dormCount} ${pluralize(a.dormCount, 'dorm')} · '
                        '${a.roomCount} room '
                        '${a.roomCount == 1 ? 'listing' : 'listings'}'
                        '${filterLabel == null ? '' : ' · $filterLabel'}',
                  ),
                  _KpiGrid(analysis: a, columns: wide ? 4 : 2),

                  // 3.2 Statistics dashboard
                  const AnalysisHeading(
                    title: 'Statistics dashboard',
                    subtitle: 'Supply, rent, distance and amenities',
                  ),
                  pair(
                    _VacantBedsCard(analysis: a),
                    _RentHistogramCard(analysis: a),
                  ),
                  const SizedBox(height: kAnalysisGap),
                  pair(
                    _RentDistanceCard(analysis: a, types: types),
                    _AmenitiesCard(analysis: a),
                  ),

                  // 3.3 What drives price?
                  if (a.typePrices.isNotEmpty) ...[
                    const AnalysisHeading(
                      title: 'What drives price?',
                      subtitle: 'Rent by room type and by amenities',
                    ),
                    _PriceDriversCard(analysis: a, types: types),
                  ],

                  // 3.5 Summary
                  if (a.findings.isNotEmpty) ...[
                    const AnalysisHeading(
                      title: 'Key findings',
                      subtitle: 'What this means when choosing a dorm',
                    ),
                    _FindingsCard(findings: a.findings),
                  ],
                  const SizedBox(height: 8),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Stable colour per room type, cheapest type darkest.
Color _typeColor(String type, List<String> types) {
  const palette = [
    AppColors.green900,
    AppColors.green600,
    AppColors.green300,
    AppColors.almostFull,
    AppColors.textMuted,
  ];
  final i = types.indexOf(type);
  return palette[(i < 0 ? palette.length - 1 : i) % palette.length];
}

// ============================================================
// 3.1 KPI TILES
// ============================================================

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.analysis, required this.columns});

  final DormMarketAnalysis analysis;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final a = analysis;
    final tiles = [
      AnalysisKpiTile(
        icon: Icons.meeting_room_outlined,
        label: 'Dorms with vacancy',
        value: '${a.dormsWithVacancy} of ${a.dormCount}',
        detail: '${(a.vacancyShare * 100).round()}% still open',
      ),
      AnalysisKpiTile(
        icon: Icons.bed_outlined,
        label: 'Vacant beds',
        value: '${a.vacantBeds}',
        detail: 'across ${a.roomCount} ${pluralize(a.roomCount, 'room')}',
      ),
      AnalysisKpiTile(
        icon: Icons.payments_outlined,
        label: 'Typical rent',
        value: a.hasPrices ? formatPeso(a.medianRent) : '—',
        detail: a.hasPrices
            ? 'median · ${formatPesoShort(a.minRent)}–'
                  '${formatPesoShort(a.maxRent)}'
            : 'No prices listed',
      ),
      AnalysisKpiTile(
        icon: Icons.directions_walk_rounded,
        label: 'Avg. distance',
        value: a.averageDistanceM == null
            ? '—'
            : formatDistance(a.averageDistanceM!),
        detail: a.averageDistanceM == null
            ? 'No locations yet'
            : 'straight-line to campus',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - kAnalysisGap * (columns - 1)) / columns;
        return Wrap(
          spacing: kAnalysisGap,
          runSpacing: kAnalysisGap,
          children: [
            for (final t in tiles) SizedBox(width: width, child: t),
          ],
        );
      },
    );
  }
}

// ============================================================
// 3.2 CHART 1 — VACANT BEDS BY ROOM TYPE
// ============================================================

class _VacantBedsCard extends StatelessWidget {
  const _VacantBedsCard({required this.analysis});

  final DormMarketAnalysis analysis;

  @override
  Widget build(BuildContext context) {
    final rows = analysis.vacantBedsByType.where((s) => s.count > 0).toList();
    final max = rows.fold<int>(0, (m, s) => math.max(m, s.count));

    return AnalysisCard(
      title: 'Vacant beds by room type',
      subtitle: '${analysis.vacantBeds} open '
          '${pluralize(analysis.vacantBeds, 'bed')}',
      child: rows.isEmpty
          ? const AnalysisNoData('No vacant beds right now.')
          : Column(
              children: [
                for (final s in rows)
                  AnalysisHBar(
                    label: s.label,
                    fraction: max == 0 ? 0 : s.count / max,
                    trailing: '${s.count}',
                  ),
              ],
            ),
    );
  }
}

// ============================================================
// 3.2 CHART 2 — RENT DISTRIBUTION
// ============================================================

class _RentHistogramCard extends StatelessWidget {
  const _RentHistogramCard({required this.analysis});

  final DormMarketAnalysis analysis;

  @override
  Widget build(BuildContext context) {
    final bins = analysis.rentHistogram;
    final max = bins.fold<int>(0, (m, b) => math.max(m, b.count));
    final median = analysis.medianRent;

    return AnalysisCard(
      title: 'Monthly rent',
      subtitle: analysis.hasPrices
          ? 'Median ${formatPeso(median)} · rooms per price band'
          : 'No prices listed',
      child: bins.isEmpty
          ? const AnalysisNoData('No priced rooms yet.')
          : SizedBox(
              height: 150,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final b in bins)
                    Expanded(
                      child: _VBar(
                        fraction: max == 0 ? 0 : b.count / max,
                        count: b.count,
                        label: formatPesoShort(b.min),
                        highlight: median >= b.min && median < b.max,
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _VBar extends StatelessWidget {
  const _VBar({
    required this.fraction,
    required this.count,
    required this.label,
    required this.highlight,
  });

  final double fraction;
  final int count;
  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: fraction),
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeOutCubic,
                builder: (context, f, _) => FractionallySizedBox(
                  heightFactor: f.clamp(0.02, 1.0).toDouble(),
                  child: Container(
                    decoration: BoxDecoration(
                      color: count == 0
                          ? AppColors.surfaceSoft
                          : highlight
                          ? AppColors.green900
                          : AppColors.green500,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(5),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, style: AppText.smallLabel),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 3.2 CHART 3 — RENT VS DISTANCE
// ============================================================

class _RentDistanceCard extends StatelessWidget {
  const _RentDistanceCard({required this.analysis, required this.types});

  final DormMarketAnalysis analysis;
  final List<String> types;

  @override
  Widget build(BuildContext context) {
    final points = analysis.scatter;
    final r = analysis.distanceRentCorrelation;
    final shownTypes = {for (final p in points) p.roomType}.toList()
      ..sort((a, b) => types.indexOf(a).compareTo(types.indexOf(b)));

    return AnalysisCard(
      title: 'Rent vs. distance',
      subtitle: r == null
          ? 'Each dot is a room'
          : 'r ≈ ${r.toStringAsFixed(2)} · ${_strength(r)}',
      child: points.length < 2
          ? const AnalysisNoData('Needs dorms with map locations.')
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 160,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _ScatterPainter(
                      points: points,
                      colorOf: (t) => _typeColor(t, types),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    for (final t in shownTypes)
                      AnalysisLegend(color: _typeColor(t, types), text: t),
                  ],
                ),
              ],
            ),
    );
  }

  static String _strength(double r) {
    final abs = r.abs();
    if (abs < 0.2) return 'almost no link';
    final dir = r < 0 ? 'closer costs more' : 'farther costs more';
    return abs < 0.5 ? 'weak · $dir' : 'strong · $dir';
  }
}

class _ScatterPainter extends CustomPainter {
  _ScatterPainter({required this.points, required this.colorOf});

  final List<ScatterPoint> points;
  final Color Function(String type) colorOf;

  static const _left = 34.0, _bottom = 18.0;

  @override
  void paint(Canvas canvas, Size size) {
    final maxX = points.map((p) => p.distanceM).reduce(math.max);
    final minY = points.map((p) => p.rent).reduce(math.min);
    final maxY = points.map((p) => p.rent).reduce(math.max);
    final xMax = _niceCeil(maxX, 100);
    final yMin = (minY ~/ 1000) * 1000;
    final yMax = math.max(_niceCeil(maxY.toDouble(), 1000), yMin + 1000.0);

    final plot = Rect.fromLTRB(_left, 4, size.width - 4, size.height - _bottom);

    // Grid + y labels.
    final grid = Paint()
      ..color = AppColors.divider
      ..strokeWidth = 1;
    for (var i = 0; i <= 2; i++) {
      final y = plot.bottom - plot.height * i / 2;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), grid);
      _text(
        canvas,
        formatPesoShort((yMin + (yMax - yMin) * i / 2).round()),
        Offset(0, y - 6),
      );
    }
    _text(canvas, '0 m', Offset(plot.left, plot.bottom + 4));
    _text(
      canvas,
      formatDistance(xMax),
      Offset(plot.right, plot.bottom + 4),
      alignRight: true,
    );

    // Points.
    for (final p in points) {
      final dx = plot.left + plot.width * (p.distanceM / xMax);
      final dy = plot.bottom - plot.height * ((p.rent - yMin) / (yMax - yMin));
      final c = colorOf(p.roomType);
      canvas.drawCircle(
        Offset(dx, dy),
        4.5,
        Paint()..color = c.withValues(alpha: 0.85),
      );
      canvas.drawCircle(
        Offset(dx, dy),
        4.5,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
  }

  static double _niceCeil(double v, double step) =>
      math.max(step, (v / step).ceil() * step);

  void _text(Canvas canvas, String s, Offset at, {bool alignRight = false}) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: AppText.smallLabel.copyWith(fontSize: 9)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, alignRight ? at - Offset(tp.width, 0) : at);
  }

  @override
  bool shouldRepaint(_ScatterPainter old) => old.points != points;
}

// ============================================================
// 3.2 CHART 4 — AMENITIES
// ============================================================

class _AmenitiesCard extends StatelessWidget {
  const _AmenitiesCard({required this.analysis});

  final DormMarketAnalysis analysis;

  @override
  Widget build(BuildContext context) {
    final rows = analysis.amenityCounts.take(7).toList();
    final total = analysis.roomCount;

    return AnalysisCard(
      title: 'Amenities',
      subtitle: 'Rooms that list each, out of $total',
      child: rows.isEmpty
          ? const AnalysisNoData('No amenities listed yet.')
          : Column(
              children: [
                for (final s in rows)
                  AnalysisHBar(
                    label: _amenityName(s.label),
                    icon: _amenityIcon(s.label),
                    fraction: total == 0 ? 0 : s.count / total,
                    trailing: '${(s.count * 100 / total).round()}%',
                  ),
              ],
            ),
    );
  }
}

IconData _amenityIcon(String key) => switch (key) {
  'wifi' || 'wi-fi' || 'internet' => Icons.wifi_rounded,
  'ac' || 'aircon' || 'air conditioning' => Icons.ac_unit_rounded,
  'bath' || 'bathroom' || 'private bath' => Icons.shower_outlined,
  'kitchen' => Icons.kitchen_outlined,
  'laundry' => Icons.local_laundry_service_outlined,
  'security' || 'cctv' => Icons.shield_outlined,
  'parking' => Icons.local_parking_rounded,
  _ => Icons.check_circle_outline_rounded,
};

String _amenityName(String key) => switch (key) {
  'wifi' || 'wi-fi' => 'Wi-Fi',
  'ac' => 'Aircon',
  'bath' => 'Own bath',
  _ when key.isEmpty => key,
  _ => key[0].toUpperCase() + key.substring(1),
};

// ============================================================
// 3.3 WHAT DRIVES PRICE
// ============================================================

class _PriceDriversCard extends StatelessWidget {
  const _PriceDriversCard({required this.analysis, required this.types});

  final DormMarketAnalysis analysis;
  final List<String> types;

  @override
  Widget build(BuildContext context) {
    final stats = analysis.typePrices;
    final lo = analysis.minRent.toDouble();
    final hi = math.max(analysis.maxRent.toDouble(), lo + 1);
    final byAmenities = analysis.medianRentByAmenityCount.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    return AnalysisCard(
      title: 'Rent by room type',
      subtitle: 'Bar = cheapest to priciest · dot = median',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final s in stats)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${s.roomType} · ${s.count} '
                          '${pluralize(s.count, 'room')}',
                          style: AppText.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        formatPeso(s.median),
                        style: AppText.price.copyWith(fontSize: 15),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _RangeStrip(
                    start: (s.min - lo) / (hi - lo),
                    end: (s.max - lo) / (hi - lo),
                    mark: (s.median - lo) / (hi - lo),
                    color: _typeColor(s.roomType, types),
                  ),
                ],
              ),
            ),
          Row(
            children: [
              Text(formatPeso(analysis.minRent), style: AppText.smallLabel),
              const Spacer(),
              Text(formatPeso(analysis.maxRent), style: AppText.smallLabel),
            ],
          ),
          if (byAmenities.length >= 2) ...[
            const Divider(height: 28, color: AppColors.divider),
            Text('Median rent by number of amenities', style: AppText.label),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in byAmenities)
                  AnalysisPill(
                    text: '${e.key} → ${formatPesoShort(e.value)}',
                    icon: Icons.checklist_rounded,
                  ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Bigger room types usually come with more amenities, so part of '
              'this gap is really room type.',
              style: AppText.caption,
            ),
          ],
        ],
      ),
    );
  }
}

/// Track with a coloured min–max segment and a median dot (0..1 positions).
class _RangeStrip extends StatelessWidget {
  const _RangeStrip({
    required this.start,
    required this.end,
    required this.mark,
    required this.color,
  });

  final double start;
  final double end;
  final double mark;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        double x(double t) => t.clamp(0.0, 1.0).toDouble() * w;
        final left = x(start);
        final width = math.max(6.0, x(end) - left);
        return SizedBox(
          height: 14,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                top: 5,
                bottom: 5,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSoft,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Positioned(
                left: math.min(left, w - width),
                width: width,
                top: 3,
                bottom: 3,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Positioned(
                left: (x(mark) - 7).clamp(0.0, math.max(0.0, w - 14)).toDouble(),
                top: 0,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ============================================================
// 3.5 KEY FINDINGS
// ============================================================

class _FindingsCard extends StatelessWidget {
  const _FindingsCard({required this.findings});

  final List<String> findings;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceGreen,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final f in findings)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.lightbulb_outline_rounded,
                      size: 16,
                      color: AppColors.green800,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      f,
                      style: AppText.bodyText.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
