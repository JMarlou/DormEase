/// Kinds of places near campus. Used two ways:
///  * rent model: "distance to nearest ___" features (same for everyone);
///  * search: the places a student picks to be near (personal).
enum PoiCategory {
  campus('Campus'),
  transport('Jeepney / bus stop'),
  store('Store / supermarket'),
  food('Food'),
  laundry('Laundry'),
  health('Pharmacy / clinic'),
  bank('Bank / ATM'),
  internet('Internet cafe / printing');

  const PoiCategory(this.label);
  final String label;
}

/// A point of interest near campus.
///
/// Kept in app code ([kPois] in `lib/core/data/pois.dart`, generated from
/// OpenStreetMap by `tools/osm_to_pois.py`), not in Supabase: it's reference
/// data for analysis and search, not something users edit.
class Poi {
  const Poi({
    required this.name,
    required this.category,
    required this.latitude,
    required this.longitude,
    this.osmId,
  });

  final String name;
  final PoiCategory category;
  final double latitude;
  final double longitude;

  /// e.g. 'node/4891877016'; null for places added by hand.
  final String? osmId;
}
