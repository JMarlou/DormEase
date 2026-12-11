import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:dormease/core/constants/app_colors.dart';
import 'package:dormease/core/constants/app_text.dart';
import 'package:dormease/core/models/dorm_model.dart';
import 'package:dormease/features/analysis/analysis_widgets.dart';
import 'package:dormease/features/analysis/dorm_market_analysis.dart';
import 'package:dormease/features/analysis/ml/price_model_analysis.dart';
import 'package:dormease/features/analysis/ml/rent_model.dart';

/// Price model tab of the Rent screen: the linear-regression results, kept
/// separate from the descriptive Analysis tab.
///
/// Shows how accurate the model is (vs. a simple baseline), what it learned,
/// predicted vs. listed rent, the Good deal / Fair / Pricey split, and the
/// top deals. Same search and category filters as the other tabs.
class PriceModelView extends StatelessWidget {
  const PriceModelView({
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

  @override
  Widget build(BuildContext context) {
    if (isLoading && dorms.isEmpty) return const AnalysisStateMessage.loading();
    if (errorMessage != null && dorms.isEmpty) {
      return AnalysisStateMessage(
        icon: Icons.cloud_off_rounded,
        title: 'Unable to load dorms',
        body: 'The price model needs listings to learn from.',
        actionLabel: 'Try again',
        onAction: onRetry,
      );
    }

    final m = PriceModelAnalysis.from(
      dorms,
      campusLatitude: campusLatitude,
      campusLongitude: campusLongitude,
    );
    if (m.isEmpty) {
      return const AnalysisStateMessage(
        icon: Icons.functions_rounded,
        title: 'Nothing to learn from',
        body: 'No priced rooms match your search. Try another search or '
            'category.',
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 600;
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
                  AnalysisHeading(
                    title: 'Price model',
                    subtitle:
                        'Linear regression: what should a room like this '
                        'cost? · ${m.fairPrices.length} priced '
                        '${pluralize(m.fairPrices.length, 'room')}'
                        '${filterLabel == null ? '' : ' · $filterLabel'}',
                  ),
                  _AccuracyCard(analysis: m),
                  if (m.usesRegression) ...[
                    const SizedBox(height: kAnalysisGap),
                    pair(
                      _PredictedVsListedCard(analysis: m),
                      _EffectsCard(effects: m.effects),
                    ),
                  ],
                  const AnalysisHeading(
                    title: 'Fair-price check',
                    subtitle: 'Listed rent vs. what the model expects',
                  ),
                  pair(
                    _BadgesCard(analysis: m),
                    _TopDealsCard(analysis: m, onOpenDorm: onOpenDorm),
                  ),
                  const SizedBox(height: kAnalysisGap),
                  const _MethodNote(),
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

// ============================================================
// ACCURACY (model vs. baseline, both cross-validated)
// ============================================================

class _AccuracyCard extends StatelessWidget {
  const _AccuracyCard({required this.analysis});

  final PriceModelAnalysis analysis;

  @override
  Widget build(BuildContext context) {
    final cv = analysis.cv;
    final base = analysis.baselineCv;
    final gain = analysis.improvementOverBaseline;

    if (!analysis.usesRegression || cv == null) {
      final need = 3 * 5; // ~3 rooms per model term
      return AnalysisCard(
        title: 'Not enough rooms to train yet',
        subtitle: '${analysis.fairPrices.length} priced rooms; the model '
            'needs about $need',
        child: const Text(
          'Until then each room is compared with the median rent for its '
          'room type.',
          style: AppText.caption,
        ),
      );
    }

    final verdict = gain == null
        ? ''
        : gain >= 50
        ? 'Beats room type alone by ${formatPeso(gain.round())} per room.'
        : gain > -50
        ? 'About as accurate as room type alone: location and amenities add '
              'little on this data.'
        : 'Worse than room type alone on unseen rooms (likely overfitting).';

    return AnalysisCard(
      title: 'How accurate is it?',
      subtitle: '5-fold cross-validation: trained on 4/5 of rooms, tested '
          'on the rest',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _Metric(
                  label: 'Regression',
                  value: '±${formatPeso(cv.mae.round())}',
                  detail: 'avg. error · R² ${cv.rSquared.toStringAsFixed(2)}',
                  strong: true,
                ),
              ),
              const SizedBox(width: kAnalysisGap),
              Expanded(
                child: _Metric(
                  label: 'Baseline: room-type median',
                  value: base == null ? '—' : '±${formatPeso(base.mae.round())}',
                  detail: base == null
                      ? ''
                      : 'avg. error · R² ${base.rSquared.toStringAsFixed(2)}',
                ),
              ),
            ],
          ),
          if (verdict.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              verdict,
              style: AppText.bodyText.copyWith(color: AppColors.textPrimary),
            ),
          ],
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    required this.detail,
    this.strong = false,
  });

  final String label;
  final String value;
  final String detail;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: strong ? AppColors.surfaceGreen : AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.smallLabel, maxLines: 1),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: AppText.price.copyWith(fontSize: 20)),
          ),
          Text(detail, style: AppText.caption, maxLines: 1),
        ],
      ),
    );
  }
}

// ============================================================
// PREDICTED VS LISTED
// ============================================================

class _PredictedVsListedCard extends StatelessWidget {
  const _PredictedVsListedCard({required this.analysis});

  final PriceModelAnalysis analysis;

  @override
  Widget build(BuildContext context) {
    return AnalysisCard(
      title: 'Expected vs. listed rent',
      subtitle: 'Each dot is a room · on the line = priced as expected',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 190,
            width: double.infinity,
            child: CustomPaint(
              painter: _PredictedPainter(analysis.fairPrices),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              for (final b in PriceBadge.values)
                AnalysisLegend(color: _badgeColors[b]!.$1, text: b.label),
            ],
          ),
        ],
      ),
    );
  }
}

class _PredictedPainter extends CustomPainter {
  _PredictedPainter(this.points);

  final List<FairPrice> points;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 34.0, bottom = 18.0;
    final values = [
      for (final p in points) ...[p.expected, p.listing.price],
    ];
    final lo = (values.reduce(math.min) ~/ 1000) * 1000;
    final hi = math.max(((values.reduce(math.max) + 999) ~/ 1000) * 1000, lo + 1000);
    final plot = Rect.fromLTRB(left, 4, size.width - 4, size.height - bottom);

    double x(num v) => plot.left + plot.width * (v - lo) / (hi - lo);
    double y(num v) => plot.bottom - plot.height * (v - lo) / (hi - lo);

    final grid = Paint()
      ..color = AppColors.divider
      ..strokeWidth = 1;
    for (var i = 0; i <= 2; i++) {
      final v = lo + (hi - lo) * i / 2;
      canvas.drawLine(Offset(plot.left, y(v)), Offset(plot.right, y(v)), grid);
      _text(canvas, formatPesoShort(v.round()), Offset(0, y(v) - 6));
    }
    _text(canvas, 'expected →', Offset(plot.right, plot.bottom + 4), right: true);

    // y = x line: listed exactly as expected.
    canvas.drawLine(
      Offset(x(lo), y(lo)),
      Offset(x(hi), y(hi)),
      Paint()
        ..color = AppColors.green300
        ..strokeWidth = 1.5,
    );

    for (final p in points) {
      final c = Offset(x(p.expected), y(p.listing.price));
      canvas.drawCircle(
        c,
        4,
        Paint()..color = _badgeColors[p.badge]!.$1.withValues(alpha: 0.85),
      );
      canvas.drawCircle(
        c,
        4,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
  }

  void _text(Canvas canvas, String s, Offset at, {bool right = false}) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: AppText.smallLabel.copyWith(fontSize: 9)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, right ? at - Offset(tp.width, 0) : at);
  }

  @override
  bool shouldRepaint(_PredictedPainter old) => old.points != points;
}

// ============================================================
// WHAT THE MODEL LEARNED
// ============================================================

class _EffectsCard extends StatelessWidget {
  const _EffectsCard({required this.effects});

  final List<RentEffect> effects;

  @override
  Widget build(BuildContext context) {
    return AnalysisCard(
      title: 'What the model learned',
      subtitle: 'Change in expected monthly rent, other things equal',
      child: Column(
        children: [
          for (final e in effects)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      e.label,
                      style: AppText.caption.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    '${e.pesos >= 0 ? '+' : '−'}'
                    '${formatPeso(e.pesos.abs().round())}',
                    style: AppText.label.copyWith(
                      color: e.pesos >= 0
                          ? AppColors.textPrimary
                          : AppColors.available,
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

// ============================================================
// BADGES + TOP DEALS
// ============================================================

const _badgeColors = {
  PriceBadge.goodDeal: (AppColors.available, AppColors.availableBg),
  PriceBadge.fair: (AppColors.green700, AppColors.surfaceGreen),
  PriceBadge.pricey: (AppColors.fullyOccupied, AppColors.fullyOccupiedBg),
};

class _BadgesCard extends StatelessWidget {
  const _BadgesCard({required this.analysis});

  final PriceModelAnalysis analysis;

  @override
  Widget build(BuildContext context) {
    final a = analysis;
    final total = a.fairPrices.length;
    return AnalysisCard(
      title: 'Price badges',
      subtitle: 'Within ±10% of expected counts as fair',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 18,
              child: Row(
                children: [
                  for (final b in PriceBadge.values)
                    if (a.badgeCount(b) > 0)
                      Expanded(
                        flex: a.badgeCount(b),
                        child: Container(color: _badgeColors[b]!.$1),
                      ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          for (final b in PriceBadge.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  _BadgeChip(badge: b),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      switch (b) {
                        PriceBadge.goodDeal => '>10% below expected',
                        PriceBadge.fair => 'within ±10%',
                        PriceBadge.pricey => '>10% above expected',
                      },
                      style: AppText.caption,
                    ),
                  ),
                  Text('${a.badgeCount(b)} / $total', style: AppText.label),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _BadgeChip extends StatelessWidget {
  const _BadgeChip({required this.badge});

  final PriceBadge badge;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = _badgeColors[badge]!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(badge.label, style: AppText.label.copyWith(color: fg)),
    );
  }
}

/// Collapsed: the top good deals that still have a slot.
/// Tapped: every priced room, best value first — good, fair and pricey.
class _TopDealsCard extends StatefulWidget {
  const _TopDealsCard({required this.analysis, required this.onOpenDorm});

  final PriceModelAnalysis analysis;
  final ValueChanged<Dorm> onOpenDorm;

  @override
  State<_TopDealsCard> createState() => _TopDealsCardState();
}

class _TopDealsCardState extends State<_TopDealsCard> {
  bool _expanded = false;

  void _toggle() => setState(() => _expanded = !_expanded);

  @override
  Widget build(BuildContext context) {
    final a = widget.analysis;
    final total = a.fairPrices.length;
    final open = a.goodDealsWithVacancy;
    final rows = _expanded
        ? ([...a.fairPrices]..sort((x, y) => x.delta.compareTo(y.delta)))
        : a.topDeals();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: _toggle,
        child: AnalysisCard(
          title: _expanded ? 'All rooms by value' : 'Top deals',
          subtitle: _expanded
              ? '$total ${pluralize(total, 'room')} · biggest discount first'
              : '$open good ${pluralize(open, 'deal')} with open slots · '
                    'tap to see all',
          padding: const EdgeInsets.fromLTRB(16, 16, 8, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (rows.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(right: 8, bottom: 8),
                  child: AnalysisNoData(
                    'No open rooms are priced well below expected.',
                  ),
                )
              else
                for (final f in rows)
                  _DealRow(
                    fair: f,
                    onTap: () => widget.onOpenDorm(f.listing.dorm),
                  ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _toggle,
                  icon: Icon(
                    _expanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                  ),
                  label: Text(
                    _expanded
                        ? 'Show top deals only'
                        : 'See all $total ${pluralize(total, 'room')}',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One room: % vs expected (coloured by badge), dorm, type, listed vs expected.
class _DealRow extends StatelessWidget {
  const _DealRow({required this.fair, required this.onTap});

  final FairPrice fair;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = _badgeColors[fair.badge]!;
    final pct = (fair.delta * 100).round();
    final l = fair.listing;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${pct > 0 ? '+' : ''}$pct%',
                  style: AppText.label.copyWith(color: fg),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.dorm.name,
                      style: AppText.cardTitle.copyWith(fontSize: 14),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${l.roomType} · ${formatPeso(l.price)} '
                      '(expected ${formatPeso(fair.expected)})'
                      '${l.isVacant ? '' : ' · full'}',
                      style: AppText.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// METHOD NOTE
// ============================================================

class _MethodNote extends StatelessWidget {
  const _MethodNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Text(
        'Model: ordinary least squares on room type (one-hot), number of '
        'amenities and straight-line distance to campus. It learns from the '
        'listed prices themselves, so it can\'t see room quality, safety or '
        'landlord reputation, and a "good deal" can still have a reason '
        'for being cheap.',
        style: AppText.caption,
      ),
    );
  }
}
