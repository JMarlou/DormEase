import 'package:material_ui/material_ui.dart';

import 'package:dormease/core/constants/app_colors.dart';
import 'package:dormease/core/constants/app_text.dart';
import 'package:dormease/core/data/jeepney_routes.dart';
import 'package:dormease/core/models/poi_model.dart';
import 'package:dormease/features/analysis/dorm_market_analysis.dart';
import 'package:dormease/features/analysis/location_insights.dart';

/// A student's personal "near…" choices for the Rent tab.
///
/// Personal, unlike the rent model's features: these never change what a
/// room is *expected* to cost, only which dorms are shown and in what order.
class NearFilter {
  const NearFilter({
    this.places = const {},
    this.maxWalkMinutes = 10,
    this.destination,
    this.maxCommuteMinutes = 30,
    this.bestValueFirst = false,
  });

  /// Kinds of places that must be within [maxWalkMinutes].
  final Set<PoiCategory> places;
  final int maxWalkMinutes;

  /// Where they ride to regularly; must be within [maxCommuteMinutes].
  final TransitDestination? destination;
  final int maxCommuteMinutes;

  /// Sort by the rent model's value (listed vs expected) instead of price.
  final bool bestValueFirst;

  bool get filtersLocation => places.isNotEmpty || destination != null;
  int get activeCount =>
      places.length + (destination == null ? 0 : 1) + (bestValueFirst ? 1 : 0);

  NearFilter copyWith({
    Set<PoiCategory>? places,
    int? maxWalkMinutes,
    TransitDestination? destination,
    bool clearDestination = false,
    int? maxCommuteMinutes,
    bool? bestValueFirst,
  }) => NearFilter(
    places: places ?? this.places,
    maxWalkMinutes: maxWalkMinutes ?? this.maxWalkMinutes,
    destination: clearDestination ? null : destination ?? this.destination,
    maxCommuteMinutes: maxCommuteMinutes ?? this.maxCommuteMinutes,
    bestValueFirst: bestValueFirst ?? this.bestValueFirst,
  );

  /// Dorms without a map location can't be checked, so they're hidden
  /// while a location filter is on.
  bool matches(DormLocationInsights? at) {
    if (!filtersLocation) return true;
    if (at == null) return false;
    for (final c in places) {
      final near = at.nearest[c];
      if (near == null || near.walkMinutes > maxWalkMinutes) return false;
    }
    final d = destination;
    if (d != null && at.commuteTo(d).totalMinutes > maxCommuteMinutes) {
      return false;
    }
    return true;
  }
}

/// Opens the "near…" sheet. Returns the new filter, or null if dismissed.
Future<NearFilter?> showNearFilterSheet(
  BuildContext context,
  NearFilter current,
) {
  return showModalBottomSheet<NearFilter>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    builder: (context) => _NearFilterSheet(initial: current),
  );
}

class _NearFilterSheet extends StatefulWidget {
  const _NearFilterSheet({required this.initial});

  final NearFilter initial;

  @override
  State<_NearFilterSheet> createState() => _NearFilterSheetState();
}

class _NearFilterSheetState extends State<_NearFilterSheet> {
  late NearFilter _f = widget.initial;

  static const _pickable = [
    PoiCategory.campus,
    PoiCategory.transport,
    PoiCategory.store,
    PoiCategory.food,
    PoiCategory.laundry,
    PoiCategory.health,
    PoiCategory.bank,
    PoiCategory.internet,
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Find a dorm near…', style: AppText.sectionTitle),
            const SizedBox(height: 4),
            const Text(
              'Walking and jeepney times are estimates.',
              style: AppText.caption,
            ),
            const SizedBox(height: 18),

            // ---- places within walking distance ----
            Text('Within walking distance of', style: AppText.label),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in _pickable)
                  FilterChip(
                    label: Text(c.label),
                    avatar: Icon(poiIcon(c), size: 16),
                    selected: _f.places.contains(c),
                    onSelected: (on) => setState(() {
                      final next = {..._f.places};
                      on ? next.add(c) : next.remove(c);
                      _f = _f.copyWith(places: next);
                    }),
                  ),
              ],
            ),
            if (_f.places.isNotEmpty)
              _MinutesSlider(
                label: 'Max walk',
                value: _f.maxWalkMinutes,
                min: 5,
                max: 25,
                onChanged: (v) =>
                    setState(() => _f = _f.copyWith(maxWalkMinutes: v)),
              ),
            const SizedBox(height: 18),

            // ---- jeepney commute ----
            Text('I commute by jeepney to', style: AppText.label),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Nowhere regular'),
                  selected: _f.destination == null,
                  onSelected: (_) =>
                      setState(() => _f = _f.copyWith(clearDestination: true)),
                ),
                for (final d in kDestinations)
                  ChoiceChip(
                    label: Text(d.label),
                    selected: _f.destination?.id == d.id,
                    onSelected: (_) =>
                        setState(() => _f = _f.copyWith(destination: d)),
                  ),
              ],
            ),
            if (_f.destination != null)
              _MinutesSlider(
                label: 'Max door-to-door',
                value: _f.maxCommuteMinutes,
                min: 15,
                max: 60,
                onChanged: (v) =>
                    setState(() => _f = _f.copyWith(maxCommuteMinutes: v)),
              ),
            const SizedBox(height: 10),

            // ---- sort ----
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _f.bestValueFirst,
              title: const Text('Best value first'),
              subtitle: const Text(
                'Rooms priced furthest below what similar rooms cost',
                style: AppText.caption,
              ),
              onChanged: (v) =>
                  setState(() => _f = _f.copyWith(bestValueFirst: v)),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                TextButton(
                  onPressed: () => setState(() => _f = const NearFilter()),
                  child: const Text('Reset'),
                ),
                const Spacer(),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.green900,
                  ),
                  onPressed: () => Navigator.pop(context, _f),
                  child: const Text('Show dorms'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MinutesSlider extends StatelessWidget {
  const _MinutesSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          SizedBox(width: 120, child: Text(label, style: AppText.caption)),
          Expanded(
            child: Slider(
              value: value.toDouble(),
              min: min.toDouble(),
              max: max.toDouble(),
              divisions: (max - min) ~/ 5,
              activeColor: AppColors.green900,
              label: '$value min',
              onChanged: (v) => onChanged(v.round()),
            ),
          ),
          SizedBox(
            width: 52,
            child: Text(
              '$value min',
              textAlign: TextAlign.right,
              style: AppText.label,
            ),
          ),
        ],
      ),
    );
  }
}

IconData poiIcon(PoiCategory c) => switch (c) {
  PoiCategory.campus => Icons.school_outlined,
  PoiCategory.transport => Icons.directions_bus_outlined,
  PoiCategory.store => Icons.storefront_outlined,
  PoiCategory.food => Icons.restaurant_outlined,
  PoiCategory.laundry => Icons.local_laundry_service_outlined,
  PoiCategory.health => Icons.local_pharmacy_outlined,
  PoiCategory.bank => Icons.account_balance_outlined,
  PoiCategory.internet => Icons.print_outlined,
};

/// Small facts under a dorm card: price badge, walk to the jeepney, the
/// commute to the student's destination and walks to their picked places.
class DormInsightStrip extends StatelessWidget {
  const DormInsightStrip({
    super.key,
    required this.filter,
    this.deal,
    this.location,
  });

  final NearFilter filter;
  final FairPrice? deal;
  final DormLocationInsights? location;

  @override
  Widget build(BuildContext context) {
    final chips = <Widget>[];
    final d = deal;
    if (d != null && d.badge != PriceBadge.fair) {
      final good = d.badge == PriceBadge.goodDeal;
      chips.add(
        _Chip(
          icon: good ? Icons.local_offer_outlined : Icons.trending_up_rounded,
          text: '${d.badge.label} · ${(d.delta * 100).round()}%',
          fg: good ? AppColors.available : AppColors.fullyOccupied,
          bg: good ? AppColors.availableBg : AppColors.fullyOccupiedBg,
        ),
      );
    }
    final at = location;
    if (at != null) {
      chips.add(
        _Chip(
          icon: Icons.directions_walk_rounded,
          text: '≈${at.walkMinutesToStop} min to jeep',
        ),
      );
      final dest = filter.destination;
      if (dest != null) {
        final c = at.commuteTo(dest);
        chips.add(
          _Chip(
            icon: Icons.directions_bus_outlined,
            text: '≈${c.totalMinutes} min to ${dest.label}',
          ),
        );
      }
      for (final p in filter.places) {
        if (p == PoiCategory.transport) continue; // already shown
        final near = at.nearest[p];
        if (near == null) continue;
        chips.add(
          _Chip(icon: poiIcon(p), text: '${near.walkMinutes} min'),
        );
      }
    }
    if (chips.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6, left: 4, right: 4),
      child: Wrap(spacing: 6, runSpacing: 6, children: chips),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.icon,
    required this.text,
    this.fg = AppColors.green800,
    this.bg = AppColors.surfaceGreen,
  });

  final IconData icon;
  final String text;
  final Color fg;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 4),
          Text(text, style: AppText.smallLabel.copyWith(color: fg)),
        ],
      ),
    );
  }
}
