// Jeepney route(s) students use from Golden Country Homes / Alangilan.
//
// Route as described by the team: Balagtas roundabout -> Alangilan ->
// Kumintang (STI) -> Lawas (UB) -> BSU Pablo Borbon (bayan) -> public market
// (bayan). SM Batangas is one more ride from Lawas.
//
// Stop coordinates are real OpenStreetMap bus/jeepney stops (see pois.dart,
// (c) OpenStreetMap contributors, ODbL). RIDE TIMES ARE ESTIMATES from the
// distance along the route; tune the constants below with real timings.

/// A place where the jeepney stops.
class TransitStop {
  const TransitStop(this.name, this.latitude, this.longitude);

  final String name;
  final double latitude;
  final double longitude;
}

/// Stops in the order the jeepney passes them.
class JeepneyRoute {
  const JeepneyRoute({required this.name, required this.stops});

  final String name;
  final List<TransitStop> stops;
}

/// Somewhere students go, reached by riding [route] to [stopIndex], then
/// optionally transferring to a second ride to [transferTo].
class TransitDestination {
  const TransitDestination({
    required this.id,
    required this.label,
    required this.stopIndex,
    this.transferTo,
  });

  final String id;
  final String label;

  /// Index into [kMainRoute.stops] where you get off (or transfer).
  final int stopIndex;

  /// Final stop of a second ride, e.g. SM from Lawas.
  final TransitStop? transferTo;
}

// ------------------------------------------------------------
// Assumptions (estimates; replace with real timings when you have them)
// ------------------------------------------------------------

/// Walking pace, same as Dorm.walkMinutes (80 m/min ≈ 4.8 km/h).
const double kWalkMetersPerMinute = 80;

/// Streets aren't straight lines; real walks are ~30% longer.
const double kWalkDetourFactor = 1.3;

/// Average jeepney speed including stops and traffic.
const double kJeepneyKmh = 15;

/// Road distance vs straight line between consecutive stops.
const double kRideDetourFactor = 1.2;

/// Waiting for the second jeepney on a transfer.
const double kTransferWaitMinutes = 5;

// ------------------------------------------------------------
// Data
// ------------------------------------------------------------

const JeepneyRoute kMainRoute = JeepneyRoute(
  name: 'Balagtas – Bayan',
  stops: [
    TransitStop('Balagtas Rotonda', 13.7975737, 121.0702896), // 0
    TransitStop('Balagtas Crossing', 13.7914413, 121.0699990), // 1
    TransitStop('Alangilan Elementary School', 13.7871147, 121.0692603), // 2
    TransitStop('Golden Country / BSU Alangilan', 13.7860498, 121.0691499), // 3
    TransitStop('Camella Homes', 13.7830999, 121.0683311), // 4
    TransitStop('Madonna Homes', 13.7781258, 121.0669367), // 5
    TransitStop('Villa Celia Subdivision', 13.7736868, 121.0660544), // 6
    TransitStop('De Joya Subdivision (Kumintang)', 13.7719228, 121.0657075), // 7
    TransitStop('Don Ramos', 13.7695338, 121.0658257), // 8
    TransitStop('Capitol Site', 13.7661380, 121.0618309), // 9
    TransitStop('University of Batangas (Lawas)', 13.7634605, 121.0582242), // 10
    TransitStop('Crossing Lawas', 13.7627991, 121.0568999), // 11
    TransitStop('Nuciti Central', 13.7599316, 121.0575269), // 12
    TransitStop('Bay Mall', 13.7589062, 121.0577534), // 13
    TransitStop('BSU Gate 1 (Pablo Borbon)', 13.7554463, 121.0532479), // 14
    TransitStop('Old Market West (Public Market)', 13.7566453, 121.0547507), // 15
  ],
);

const List<TransitDestination> kDestinations = [
  // TODO(team): STI isn't on OpenStreetMap; check this is the right stop.
  TransitDestination(id: 'kumintang', label: 'Kumintang (STI)', stopIndex: 7),
  TransitDestination(id: 'lawas', label: 'Lawas (UB)', stopIndex: 10),
  TransitDestination(id: 'bsu_pb', label: 'BSU Pablo Borbon', stopIndex: 14),
  TransitDestination(id: 'market', label: 'Public market', stopIndex: 15),
  TransitDestination(
    id: 'sm',
    label: 'SM Batangas',
    stopIndex: 10, // transfer at Lawas
    transferTo: TransitStop('SM Batangas West Entrance', 13.7554513, 121.0669358),
  ),
];
