import 'package:material_ui/material_ui.dart';

import 'package:dormease/core/constants/app_colors.dart';
import 'package:dormease/core/constants/app_text.dart';
import 'package:dormease/core/models/dorm_model.dart';
import 'package:dormease/features/analysis/dorm_market_analysis.dart';

/// Market overview of whatever the Rent tab is currently showing.
///
/// It is a plain (non-scrolling) column so it can sit inside the Rent tab's
/// ListView, under the same search box and category chips. All numbers come
/// from [DormMarketAnalysis]; this widget only lays them out.
class AnalysisView extends StatelessWidget {
  const AnalysisView({
    super.key,
    required this.dorms,
    required this.isLoading,
    required this.errorMessage,
    required this.onRetry,
    required this.onOpenDorm,
    this.filterLabel,
  });

  final List<Dorm> dorms;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onRetry;
  final ValueChanged<Dorm> onOpenDorm;

  /// e.g. "Single · “mabini”", shown so it's clear what's being analysed.
  final String? filterLabel;

  static const double _maxContentWidth = 720;
  static const double _wideBreakpoint = 560;

  @override
  Widget build(BuildContext context) {
    if (isLoading && dorms.isEmpty) {
      return const _StateMessage.loading();
    }
    if (errorMessage != null && dorms.isEmpty) {
      return _StateMessage(
        icon: Icons.cloud_off_rounded,
        title: 'Unable to load dorms',
        body: 'The analysis needs listings to work with.',
        actionLabel: 'Try again',
        onAction: onRetry,
      );
    }

    final analysis = DormMarketAnalysis.from(dorms);
    if (analysis.isEmpty) {
      return const _StateMessage(
        icon: Icons.insights_rounded,
        title: 'Nothing to analyse',
        body: 'No dorms match your search. Try another search or category.',
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxContentWidth),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= _wideBreakpoint;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Header(analysis: analysis, filterLabel: filterLabel),
                  const SizedBox(height: 14),
                  _StatGrid(analysis: analysis, columns: wide ? 4 : 2),
                  const SizedBox(height: 14),
                  if (analysis.hasPrices) ...[
                    _PriceDistributionCard(analysis: analysis),
                    const SizedBox(height: 14),
                  ],
                  _AvailabilityCard(analysis: analysis),
                  const SizedBox(height: 14),
                  if (wide)
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: _RoomTypesCard(analysis: analysis)),
                          const SizedBox(width: 14),
                          Expanded(child: _AmenitiesCard(analysis: analysis)),
                        ],
                      ),
                    )
                  else ...[
                    _RoomTypesCard(analysis: analysis),
                    const SizedBox(height: 14),
                    _AmenitiesCard(analysis: analysis),
                  ],
                  if (analysis.valuePicks.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _ValuePicksCard(
                      picks: analysis.valuePicks,
                      onOpenDorm: onOpenDorm,
                    ),
                  ],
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
// HEADER
// ============================================================

class _Header extends StatelessWidget {
  const _Header({required this.analysis, this.filterLabel});

  final DormMarketAnalysis analysis;
  final String? filterLabel;

  @override
  Widget build(BuildContext context) {
    final dorms = analysis.dormCount;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Market snapshot', style: AppText.sectionTitle),
        const SizedBox(height: 3),
        Text(
          'Based on $dorms ${dorms == 1 ? 'dorm' : 'dorms'} and '
          '${analysis.roomCount} ${analysis.roomCount == 1 ? 'room' : 'rooms'}'
          '${filterLabel == null ? '' : ' · $filterLabel'}',
          style: AppText.caption,
        ),
      ],
    );
  }
}

// ============================================================
// STAT TILES
// ============================================================

class _StatGrid extends StatelessWidget {
  const _StatGrid({required this.analysis, required this.columns});

  final DormMarketAnalysis analysis;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final a = analysis;
    final tiles = <_StatTile>[
      _StatTile(
        icon: Icons.payments_outlined,
        label: 'Avg. starting price',
        value: a.hasPrices ? formatPeso(a.averageStartingPrice) : '—',
        detail: a.hasPrices ? 'per month' : 'No prices listed',
      ),
      _StatTile(
        icon: Icons.straighten_rounded,
        label: 'Price range',
        value: a.hasPrices
            ? '${_short(a.lowestPrice)}–${_short(a.highestPrice)}'
            : '—',
        detail: a.hasPrices
            ? 'Median ${formatPeso(a.medianRoomPrice)}'
            : 'No prices listed',
      ),
      _StatTile(
        icon: Icons.bed_outlined,
        label: 'Open slots',
        value: '${a.openSlots}',
        detail: '${a.availableDorms} of ${a.dormCount} dorms open',
      ),
      a.averageWalkMinutes != null
          ? _StatTile(
              icon: Icons.directions_walk_rounded,
              label: 'Avg. walk',
              value: '${a.averageWalkMinutes} min',
              detail: 'to campus',
            )
          : _StatTile(
              icon: Icons.star_rounded,
              iconColor: AppColors.star,
              label: 'Avg. rating',
              value: a.ratedDormCount == 0
                  ? '—'
                  : a.averageRating.toStringAsFixed(1),
              detail: a.ratedDormCount == 0
                  ? 'No reviews yet'
                  : 'from ${a.ratedDormCount} rated '
                        '${a.ratedDormCount == 1 ? 'dorm' : 'dorms'}',
            ),
    ];

    const spacing = 10.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final tile in tiles) SizedBox(width: width, child: tile),
          ],
        );
      },
    );
  }

  /// ₱12,500 -> "₱12.5k", ₱3,000 -> "₱3k" (keeps the range on one line).
  static String _short(int value) {
    if (value < 1000) return formatPeso(value);
    final k = value / 1000;
    final text = k == k.roundToDouble()
        ? k.toStringAsFixed(0)
        : k.toStringAsFixed(1);
    return '₱${text}k';
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.detail,
    this.iconColor = AppColors.green700,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.surfaceGreen,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 16, color: iconColor),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: AppText.smallLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: AppText.price.copyWith(fontSize: 20)),
          ),
          const SizedBox(height: 2),
          Text(
            detail,
            style: AppText.caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

// ============================================================
// PRICE DISTRIBUTION
// ============================================================

class _PriceDistributionCard extends StatelessWidget {
  const _PriceDistributionCard({required this.analysis});

  final DormMarketAnalysis analysis;

  @override
  Widget build(BuildContext context) {
    final buckets = analysis.priceBuckets;
    final maxCount = buckets.fold<int>(
      0,
      (m, b) => b.roomCount > m ? b.roomCount : m,
    );
    final median = analysis.medianRoomPrice;

    return _SectionCard(
      title: 'Monthly rent',
      subtitle: 'How room prices are spread out',
      child: Column(
        children: [
          for (final bucket in buckets)
            _BarRow(
              label: bucket.label,
              value: bucket.roomCount,
              fraction: maxCount == 0 ? 0 : bucket.roomCount / maxCount,
              highlight:
                  median >= bucket.min &&
                  (bucket.max == null || median < bucket.max!),
              trailing:
                  '${bucket.roomCount} ${bucket.roomCount == 1 ? 'room' : 'rooms'}',
            ),
          const SizedBox(height: 4),
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: AppColors.green900,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Most typical range (median ${formatPeso(median)})',
                  style: AppText.caption,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One labelled horizontal bar that grows in when first shown.
class _BarRow extends StatelessWidget {
  const _BarRow({
    required this.label,
    required this.value,
    required this.fraction,
    required this.trailing,
    this.highlight = false,
  });

  final String label;
  final int value;
  final double fraction;
  final String trailing;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: 104,
            child: Text(
              label,
              style: AppText.caption.copyWith(color: AppColors.textPrimary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Container(
                height: 14,
                color: AppColors.surfaceSoft,
                alignment: Alignment.centerLeft,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: fraction),
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeOutCubic,
                  builder: (context, f, _) => FractionallySizedBox(
                    widthFactor: f.clamp(0.0, 1.0).toDouble(),
                    heightFactor: 1,
                    child: Container(
                      decoration: BoxDecoration(
                        color: highlight
                            ? AppColors.green900
                            : AppColors.green500,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 58,
            child: Text(
              trailing,
              textAlign: TextAlign.right,
              style: AppText.caption,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// AVAILABILITY
// ============================================================

class _AvailabilityCard extends StatelessWidget {
  const _AvailabilityCard({required this.analysis});

  final DormMarketAnalysis analysis;

  @override
  Widget build(BuildContext context) {
    final a = analysis;
    final openShare = a.dormCount == 0 ? 0.0 : a.availableDorms / a.dormCount;

    return _SectionCard(
      title: 'Availability',
      subtitle: 'Dorms that still have room',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 16,
              child: Row(
                children: [
                  if (a.availableDorms > 0)
                    Expanded(
                      flex: a.availableDorms,
                      child: Container(color: AppColors.available),
                    ),
                  if (a.fullDorms > 0)
                    Expanded(
                      flex: a.fullDorms,
                      child: Container(color: AppColors.fullyOccupiedBg),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              _Legend(
                color: AppColors.available,
                text: '${a.availableDorms} open '
                    '(${(openShare * 100).round()}%)',
              ),
              _Legend(
                color: AppColors.fullyOccupiedBg,
                text: '${a.fullDorms} full',
              ),
            ],
          ),
          if (a.totalCapacity > 0) ...[
            const SizedBox(height: 12),
            Text(
              '${a.openSlots} of ${a.totalCapacity} beds open '
              '(${(a.occupancyOpenShare * 100).round()}%)',
              style: AppText.caption,
            ),
          ],
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.text});

  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(text, style: AppText.caption),
      ],
    );
  }
}

// ============================================================
// ROOM TYPES
// ============================================================

class _RoomTypesCard extends StatelessWidget {
  const _RoomTypesCard({required this.analysis});

  final DormMarketAnalysis analysis;

  @override
  Widget build(BuildContext context) {
    final types = analysis.roomTypes.take(5).toList();

    return _SectionCard(
      title: 'Room types',
      subtitle: 'Average rent by type',
      child: types.isEmpty
          ? const Text('No room details yet.', style: AppText.caption)
          : Column(
              children: [
                for (var i = 0; i < types.length; i++) ...[
                  if (i > 0) const Divider(height: 16, color: AppColors.divider),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              types[i].roomType,
                              style: AppText.cardTitle.copyWith(fontSize: 14),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              '${types[i].roomCount} '
                              '${types[i].roomCount == 1 ? 'room' : 'rooms'} · '
                              '${types[i].openSlots} open',
                              style: AppText.caption,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        types[i].averagePrice > 0
                            ? formatPeso(types[i].averagePrice)
                            : '—',
                        style: AppText.price.copyWith(fontSize: 15),
                      ),
                    ],
                  ),
                ],
              ],
            ),
    );
  }
}

// ============================================================
// AMENITIES
// ============================================================

class _AmenitiesCard extends StatelessWidget {
  const _AmenitiesCard({required this.analysis});

  final DormMarketAnalysis analysis;

  @override
  Widget build(BuildContext context) {
    final amenities = analysis.amenities.take(8).toList();
    final total = analysis.dormCount;

    return _SectionCard(
      title: 'Common amenities',
      subtitle: 'Share of dorms that offer each',
      child: amenities.isEmpty
          ? const Text('No amenities listed yet.', style: AppText.caption)
          : Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in amenities)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceGreen,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _amenityIcon(a.amenity),
                          size: 14,
                          color: AppColors.green800,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${_amenityName(a.amenity)} · '
                          '${(a.dormCount * 100 / total).round()}%',
                          style: AppText.label,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  static IconData _amenityIcon(String key) => switch (key) {
    'wifi' || 'wi-fi' || 'internet' => Icons.wifi_rounded,
    'ac' || 'aircon' || 'air conditioning' => Icons.ac_unit_rounded,
    'bath' || 'bathroom' || 'private bath' => Icons.shower_outlined,
    'kitchen' => Icons.kitchen_outlined,
    'laundry' => Icons.local_laundry_service_outlined,
    'security' || 'cctv' => Icons.shield_outlined,
    'parking' => Icons.local_parking_rounded,
    _ => Icons.check_circle_outline_rounded,
  };

  static String _amenityName(String key) => switch (key) {
    'wifi' || 'wi-fi' => 'Wi-Fi',
    'ac' => 'Aircon',
    'bath' => 'Own bath',
    _ when key.isEmpty => key,
    _ => key[0].toUpperCase() + key.substring(1),
  };
}

// ============================================================
// VALUE PICKS
// ============================================================

class _ValuePicksCard extends StatelessWidget {
  const _ValuePicksCard({required this.picks, required this.onOpenDorm});

  final List<ValuePick> picks;
  final ValueChanged<Dorm> onOpenDorm;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Worth a look',
      subtitle: 'Standouts among open dorms',
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
      child: Column(
        children: [
          for (final pick in picks)
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => onOpenDorm(pick.dorm),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceGreen,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.home_work_outlined,
                          color: AppColors.green800,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              pick.dorm.name,
                              style: AppText.cardTitle.copyWith(fontSize: 14),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              pick.reason,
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
            ),
        ],
      ),
    );
  }
}

// ============================================================
// SHARED PIECES
// ============================================================

final _cardDecoration = BoxDecoration(
  color: AppColors.surface,
  borderRadius: BorderRadius.circular(18),
  border: Border.all(color: AppColors.border),
);

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final String title;
  final String subtitle;
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.cardTitle),
          const SizedBox(height: 2),
          Text(subtitle, style: AppText.caption),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _StateMessage extends StatelessWidget {
  const _StateMessage({
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  }) : loading = false;

  const _StateMessage.loading()
    : icon = Icons.hourglass_empty_rounded,
      title = '',
      body = '',
      actionLabel = null,
      onAction = null,
      loading = true;

  final IconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(
          child: CircularProgressIndicator(color: AppColors.green900),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Icon(icon, size: 48, color: AppColors.green500),
          const SizedBox(height: 12),
          Text(title, style: AppText.cardTitle, textAlign: TextAlign.center),
          const SizedBox(height: 5),
          Text(body, style: AppText.bodyText, textAlign: TextAlign.center),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}
