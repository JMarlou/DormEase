import 'package:material_ui/material_ui.dart';

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'package:dormease/core/constants/app_colors.dart';
import 'package:dormease/core/constants/app_text.dart';
import 'package:dormease/core/models/dorm_model.dart';
import 'package:dormease/features/widgets/dorm_card.dart';
import 'package:dormease/providers/dorm_provider.dart';
import 'package:dormease/providers/favorite_provider.dart';
import 'package:dormease/features/dorm_details/dorm_details_screen.dart';
import 'package:dormease/features/analysis/analysis_view.dart';
import 'package:dormease/features/analysis/ml/price_model_analysis.dart';
import 'package:dormease/features/analysis/price_model_view.dart';
import 'package:dormease/features/analysis/location_insights.dart';
import 'package:dormease/features/search/near_filter.dart';

class ExploreScreen extends StatefulWidget {
  final String initialSearchQuery;

  const ExploreScreen({super.key, this.initialSearchQuery = ''});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final MapController _mapController = MapController();
  final ScrollController _listingsScrollController = ScrollController();
  final Map<Object, GlobalKey> _dormCardKeys = {};
  late final AnimationController _cameraAnimationController;
  LatLng? _overviewCenter;
  double? _overviewZoom;
  LatLng? _animationStartCenter;
  LatLng? _animationTargetCenter;
  double _animationStartZoom = 15;
  double _animationTargetZoom = 15;

  static const LatLng _campusLocation = LatLng(13.78421, 121.07428);

  static const List<String> _categories = [
    'All',
    'Dormitory',
    'Boarding House',
    'Shared',
    'Single',
    'Bedspace',
  ];

  int _selectedCategory = 0;

  /// Listings (map + cards) or Analysis (market snapshot of the same results).
  _RentView _view = _RentView.listings;
  bool get _showAnalysis => _view != _RentView.listings;

  /// The student's "near…" picks and value sort.
  NearFilter _near = const NearFilter();

  // Derived from dormProvider.dorms; rebuilt only when that list changes.
  List<Dorm>? _derivedFor;
  LocationIndex _locations = LocationIndex.build(const []);
  Map<String, FairPrice> _bestDeals = const {};

  void _refreshDerived() {
    final all = dormProvider.dorms;
    if (identical(all, _derivedFor)) return;
    _derivedFor = all;
    _locations = LocationIndex.build(all);
    // Value is judged against the whole market, not just the filtered list.
    _bestDeals = PriceModelAnalysis.from(
      all,
      campusLatitude: _campusLocation.latitude,
      campusLongitude: _campusLocation.longitude,
    ).bestDealByDorm;
  }

  String? _lastFittedMapKey;
  Object? _selectedDormId;
  bool _mapReady = false;

  @override
  void initState() {
    super.initState();

    _searchController.text = widget.initialSearchQuery;

    _cameraAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..addListener(_handleCameraAnimation);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      dormProvider.load();
      favoriteProvider.load();
    });
  }

  @override
  void dispose() {
    _cameraAnimationController.dispose();
    _searchController.dispose();
    _mapController.dispose();
    _listingsScrollController.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------
  // FILTERED DORMITORIES
  // ------------------------------------------------------------

  List<Dorm> get _filteredDorms {
    _refreshDerived();
    final query = _searchController.text.trim().toLowerCase();
    final category = _categories[_selectedCategory];

    return dormProvider.dorms.where((dorm) {
      final matchesSearch =
          query.isEmpty ||
          dorm.name.toLowerCase().contains(query) ||
          dorm.address.toLowerCase().contains(query);

      final matchesCategory =
          category == 'All' ||
          dorm.category == category ||
          dorm.rooms.any((room) => room.roomType == category);

      return matchesSearch &&
          matchesCategory &&
          _near.matches(_locations[dorm.id]);
    }).toList()
      ..sort((a, b) {
        if (_near.bestValueFirst) {
          // Biggest discount vs expected rent first; unjudged dorms last.
          final da = _bestDeals[a.id]?.delta;
          final db = _bestDeals[b.id]?.delta;
          if (da != null || db != null) {
            if (da == null) return 1;
            if (db == null) return -1;
            final byValue = da.compareTo(db);
            if (byValue != 0) return byValue;
          }
        }
        // Dorms without a price go last instead of sorting first as ₱0.
        if (a.hasPrice != b.hasPrice) return a.hasPrice ? -1 : 1;
        return a.price.compareTo(b.price);
      });
  }

  // ------------------------------------------------------------
  // VALID MAP COORDINATES
  // ------------------------------------------------------------

  bool _hasValidCoordinates(Dorm dorm) {
    final lat = dorm.latitude;
    final lng = dorm.longitude;

    return lat != null &&
        lng != null &&
        lat >= -90 &&
        lat <= 90 &&
        lng >= -180 &&
        lng <= 180 &&
        (lat != 0 || lng != 0);
  }

  // ------------------------------------------------------------
  // DORM DETAILS
  // ------------------------------------------------------------

  void _showDormDetails(Dorm dorm) {
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => DormDetailsScreen(
          dorm: dorm,
          onViewOnMap: () {
            Navigator.pop(context);
            // Opened from Analysis: bring the (hidden) map back first.
            if (_showAnalysis) _setView(_RentView.listings);

            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                _focusDormOnMap(dorm);
              }
            });
          },
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // AUTOMATIC MAP FITTING
  // ------------------------------------------------------------

  void _fitMapToDorms(List<Dorm> locatedDorms) {
    if (!_mapReady) return;

    if (locatedDorms.isEmpty) {
      _lastFittedMapKey = null;
      return;
    }

    final mapKey = locatedDorms
        .map((dorm) => '${dorm.id}:${dorm.latitude}:${dorm.longitude}')
        .join('|');

    if (_lastFittedMapKey == mapKey) return;

    _lastFittedMapKey = mapKey;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_mapReady) return;

      final points = <LatLng>[
        _campusLocation,
        ...locatedDorms.map(
          (dorm) =>
              LatLng(dorm.latitude!.toDouble(), dorm.longitude!.toDouble()),
        ),
      ];

      final bounds = LatLngBounds.fromPoints(points);

      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: bounds,
          padding: const EdgeInsets.all(40),
          maxZoom: 16,
        ),
      );

      // Keep the fitted all-dorms view so it can be restored smoothly.
      final overviewCamera = _mapController.camera;
      _overviewCenter = overviewCamera.center;
      _overviewZoom = overviewCamera.zoom;
    });
  }

  // ------------------------------------------------------------
  // MAP CONTROLS
  // ------------------------------------------------------------

  void _zoomIn() {
    final camera = _mapController.camera;
    _mapController.move(camera.center, camera.zoom + 1);
  }

  void _zoomOut() {
    final camera = _mapController.camera;
    _mapController.move(camera.center, camera.zoom - 1);
  }

  void _handleCameraAnimation() {
    if (!_mapReady ||
        _animationStartCenter == null ||
        _animationTargetCenter == null) {
      return;
    }

    final t = Curves.easeInOutCubic.transform(_cameraAnimationController.value);
    final start = _animationStartCenter!;
    final target = _animationTargetCenter!;

    final center = LatLng(
      start.latitude + (target.latitude - start.latitude) * t,
      start.longitude + (target.longitude - start.longitude) * t,
    );
    final zoom =
        _animationStartZoom + (_animationTargetZoom - _animationStartZoom) * t;

    _mapController.move(center, zoom);
  }

  void _animateMapTo(LatLng targetCenter, double targetZoom) {
    if (!_mapReady) return;

    final camera = _mapController.camera;
    _animationStartCenter = camera.center;
    _animationTargetCenter = targetCenter;
    _animationStartZoom = camera.zoom;
    _animationTargetZoom = targetZoom;

    _cameraAnimationController
      ..stop()
      ..reset()
      ..forward();
  }

  void _returnToCampus() {
    _animateMapTo(_campusLocation, 15);
  }

  void _showMapOverview() {
    setState(() {
      _selectedDormId = null;
    });

    final overviewCenter = _overviewCenter ?? _campusLocation;
    final overviewZoom = _overviewZoom ?? 15;
    _animateMapTo(overviewCenter, overviewZoom);
  }

  // Called by the View on Maps action. Repeated requests for the same
  // dorm keep the camera focused instead of toggling back to the overview.
  void _focusDormOnMap(Dorm dorm) {
    if (!_hasValidCoordinates(dorm)) return;

    final location = LatLng(
      dorm.latitude!.toDouble(),
      dorm.longitude!.toDouble(),
    );

    setState(() {
      _selectedDormId = dorm.id;
    });

    _animateMapTo(location, 17.5);
  }

  // A second tap on the already-selected marker is the explicit action
  // that returns the map to the all-dorm overview.
  void _selectDormFromMap(Dorm dorm) {
    if (!_hasValidCoordinates(dorm)) return;

    if (_selectedDormId == dorm.id) {
      _showMapOverview();
      return;
    }

    _focusDormOnMap(dorm);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final cardContext = _dormCardKeys[dorm.id]?.currentContext;

      if (cardContext != null && mounted) {
        Scrollable.ensureVisible(
          cardContext,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeInOut,
          alignment: 0.2,
        );
      }
    });
  }

  // ------------------------------------------------------------
  // MAIN BUILD
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([dormProvider, favoriteProvider]),
      builder: (context, _) {
        final dorms = _filteredDorms;

        return Container(
          color: AppColors.background,
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                // Keep the page header and search bar fixed while the
                // map and dorm listings scroll below them.
                _buildHeader(),
                _buildSearchBar(),
                const SizedBox(height: 12),
                _buildViewToggle(),
                const SizedBox(height: 12),
                Expanded(
                  child: RefreshIndicator(
                    color: AppColors.green900,
                    onRefresh: () async {
                      await dormProvider.load();
                      await favoriteProvider.load();
                    },
                    child: ListView(
                      controller: _listingsScrollController,
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 24),
                      children: [
                        // Kept mounted (just hidden) in Analysis mode so the
                        // map controller and camera survive the toggle.
                        Offstage(
                          offstage: _showAnalysis,
                          child: _buildMap(dorms),
                        ),
                        if (_showAnalysis) ...[
                          _buildCategories(),
                          const SizedBox(height: 10),
                          _buildNearRow(),
                          const SizedBox(height: 16),
                          if (_view == _RentView.analysis)
                            AnalysisView(
                              dorms: dorms,
                              isLoading: dormProvider.isLoading,
                              errorMessage: dormProvider.errorMessage,
                              onRetry: dormProvider.load,
                              onOpenDorm: _showDormDetails,
                              filterLabel: _analysisFilterLabel,
                              campusLatitude: _campusLocation.latitude,
                              campusLongitude: _campusLocation.longitude,
                            )
                          else
                            PriceModelView(
                              dorms: dorms,
                              isLoading: dormProvider.isLoading,
                              errorMessage: dormProvider.errorMessage,
                              onRetry: dormProvider.load,
                              onOpenDorm: _showDormDetails,
                              filterLabel: _analysisFilterLabel,
                              campusLatitude: _campusLocation.latitude,
                              campusLongitude: _campusLocation.longitude,
                            ),
                        ] else ...[
                        const SizedBox(height: 16),
                        _buildListingsHeader(dorms.length),
                        const SizedBox(height: 12),
                        _buildCategories(),
                        const SizedBox(height: 10),
                        _buildNearRow(),
                        const SizedBox(height: 12),
                        if (dormProvider.isLoading && dorms.isEmpty)
                          _buildLoading()
                        else if (dormProvider.errorMessage != null && dorms.isEmpty)
                          _buildError()
                        else if (dorms.isEmpty)
                          _buildEmptyState()
                        else
                          ...dorms.map(
                            (dorm) => Padding(
                              key: _dormCardKeys.putIfAbsent(
                                dorm.id,
                                () => GlobalKey(),
                              ),
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  DormCard(
                                    dorm: dorm,
                                    isFavorite:
                                        favoriteProvider.isFavorite(dorm.id),
                                    onFavorite: () =>
                                        favoriteProvider.toggle(dorm),
                                    onTap: () => _showDormDetails(dorm),
                                  ),
                                  DormInsightStrip(
                                    filter: _near,
                                    deal: _bestDeals[dorm.id],
                                    location: _locations[dorm.id],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ------------------------------------------------------------
  // HEADER
  // ------------------------------------------------------------

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nearby dorms',
                  style: AppText.display.copyWith(fontSize: 26),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Find a place close to campus.',
                  style: AppText.bodyText,
                ),
              ],
            ),
          ),
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.notifications_none_rounded,
              color: AppColors.green900,
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // SEARCH BAR
  // ------------------------------------------------------------

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(Icons.search_rounded, color: AppColors.textSecondary),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _searchController,
                onChanged: (_) {
                  setState(() {});
                },
                decoration: const InputDecoration(
                  hintText: 'Search dorms or locations',
                  border: InputBorder.none,
                  isCollapsed: true,
                ),
              ),
            ),
            if (_searchController.text.isNotEmpty)
              GestureDetector(
                onTap: () {
                  _searchController.clear();
                  setState(() {});
                },
                child: const Icon(
                  Icons.close_rounded,
                  color: AppColors.textSecondary,
                  size: 19,
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // INTERACTIVE CARTO VOYAGER MAP
  // ------------------------------------------------------------

  Widget _buildMap(List<Dorm> dorms) {
    final locatedDorms = dorms.where(_hasValidCoordinates).toList();

    _fitMapToDorms(locatedDorms);
    const cartoKey = String.fromEnvironment('CARTO_API_KEY');

debugPrint(
  'CARTO KEY STATUS: ${cartoKey.isNotEmpty ? "PRESENT" : "MISSING"}',
);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              // Keep the map just under half of the available screen height.
              height: (MediaQuery.sizeOf(context).height * 0.27)
                  .clamp(180.0, 300.0),
              width: double.infinity,
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _campusLocation,
                      initialZoom: 15,
                      minZoom: 12,
                      maxZoom: 19,
                      onMapReady: () {
                        _mapReady = true;
                        _fitMapToDorms(locatedDorms);
                      },
                    ),
                    children: [
                      // CARTO VOYAGER MAP TILES
TileLayer(
  urlTemplate:
      'https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png?key=$cartoKey',
  maxZoom: 20,
  userAgentPackageName: 'com.example.dormease',
  errorTileCallback: (tile, error, stackTrace) {
    debugPrint('CARTO TILE ERROR: $error');
  },
),

                      // CAMPUS AND DORM MARKERS
                      MarkerLayer(
                        markers: [
                          // BATSTATEU ALANGILAN CAMPUS
                          Marker(
                            point: _campusLocation,
                            width: 58,
                            height: 58,
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.green900,
                                  width: 2.5,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x33000000),
                                    blurRadius: 8,
                                    offset: Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.school_rounded,
                                color: AppColors.green900,
                                size: 29,
                              ),
                            ),
                          ),

                          // DYNAMIC DORMITORY MARKERS
                          ...locatedDorms.map((dorm) {
                            final isSelected = _selectedDormId == dorm.id;

                            return Marker(
                              point: LatLng(
                                dorm.latitude!.toDouble(),
                                dorm.longitude!.toDouble(),
                              ),
                              width: 180,
                              height: isSelected ? 90 : 36,
                              alignment: Alignment.bottomCenter,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                // Only the dorm selected from the listings is tappable.
                                // All other markers remain visible but do not respond to taps.
                                onTap: () => _selectDormFromMap(dorm),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    if (isSelected)
                                      Container(
                                        constraints: const BoxConstraints(
                                          maxWidth: 165,
                                        ),
                                        margin: const EdgeInsets.only(
                                          bottom: 5,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          border: Border.all(
                                            color: AppColors.green900,
                                            width: 1.2,
                                          ),
                                          boxShadow: const [
                                            BoxShadow(
                                              color: Color(0x33000000),
                                              blurRadius: 6,
                                              offset: Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: Text(
                                          dorm.name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            color: AppColors.green900,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 180,
                                      ),
                                      width: isSelected ? 27 : 19,
                                      height: isSelected ? 27 : 19,
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? AppColors.green500
                                            : AppColors.green900,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white,
                                          width: isSelected ? 4 : 3,
                                        ),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: Color(0x44000000),
                                            blurRadius: 6,
                                            offset: Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                      ),

                      // MAP ATTRIBUTION
                      SimpleAttributionLayer(
                        builder: (context) {
                          return const Text(
                            '© OpenStreetMap contributors, © CARTO',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.black87,
                            ),
                          );
                        },
                      ),
                    ],
                  ),

                  // MAP CONTROL BUTTONS
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Column(
                      children: [
                        _MapControlButton(icon: Icons.add, onTap: _zoomIn),
                        const SizedBox(height: 7),
                        _MapControlButton(icon: Icons.remove, onTap: _zoomOut),
                        const SizedBox(height: 7),
                        _MapControlButton(
                          icon: Icons.school_rounded,
                          onTap: _returnToCampus,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 7),

          // MAP LEGEND
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Row(
              children: [
                const _LegendDot(color: AppColors.green900),
                const SizedBox(width: 5),
                const Text(
                  'Dormitory',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(width: 14),
                const Icon(
                  Icons.school_rounded,
                  size: 13,
                  color: AppColors.green900,
                ),
                const SizedBox(width: 5),
                const Text(
                  'BatStateU Alangilan',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                  ),
                ),
                const Spacer(),
                Text(
                  '${locatedDorms.length} locations',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // LISTINGS HEADER
  // ------------------------------------------------------------

  Future<void> _openNearSheet() async {
    final next = await showNearFilterSheet(context, _near);
    if (next == null || !mounted) return;
    setState(() => _near = next);
  }

  String get _nearSummary {
    final parts = <String>[
      if (_near.places.isNotEmpty)
        '${_near.places.map((p) => p.label.split(' ').first).join(', ')} '
            '≤${_near.maxWalkMinutes} min walk',
      if (_near.bestValueFirst) 'best value first',
    ];
    return parts.isEmpty ? 'Near…  jeepney stop, laundry, food' : parts.join(' · ');
  }

  /// Opens the "near…" sheet; shows a one-line summary when active.
  Widget _buildNearRow() {
    final active = _near.activeCount > 0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Material(
        color: active ? AppColors.surfaceGreen : Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: _openNearSheet,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: active ? AppColors.green700 : AppColors.border,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.near_me_outlined,
                  size: 18,
                  color: active ? AppColors.green900 : AppColors.textSecondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _nearSummary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: active
                        ? AppText.label
                        : AppText.caption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                  ),
                ),
                if (active)
                  GestureDetector(
                    onTap: () => setState(() => _near = const NearFilter()),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: AppColors.green900,
                    ),
                  )
                else
                  const Icon(
                    Icons.tune_rounded,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildViewToggle() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        height: 42,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.surfaceSoft,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            _ViewToggleOption(
              icon: Icons.map_outlined,
              label: 'Listings',
              selected: _view == _RentView.listings,
              onTap: () => _setView(_RentView.listings),
            ),
            _ViewToggleOption(
              icon: Icons.insights_rounded,
              label: 'Analysis',
              selected: _view == _RentView.analysis,
              onTap: () => _setView(_RentView.analysis),
            ),
            _ViewToggleOption(
              icon: Icons.functions_rounded,
              label: 'Price model',
              selected: _view == _RentView.priceModel,
              onTap: () => _setView(_RentView.priceModel),
            ),
          ],
        ),
      ),
    );
  }

  void _setView(_RentView view) {
    if (_view == view) return;
    setState(() => _view = view);
    if (_listingsScrollController.hasClients) {
      _listingsScrollController.jumpTo(0);
    }
  }

  /// Describes the active search + category so the snapshot says what it covers.
  String? get _analysisFilterLabel {
    final query = _searchController.text.trim();
    final parts = <String>[
      if (_selectedCategory != 0) _categories[_selectedCategory],
      if (query.isNotEmpty) '"$query"',
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  // ------------------------------------------------------------
  // LISTINGS HEADER
  // ------------------------------------------------------------

  Widget _buildListingsHeader(int count) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: Text('Available listings', style: AppText.sectionTitle),
          ),
          Text(
            '$count ${count == 1 ? 'dorm' : 'dorms'}',
            style: AppText.caption,
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // CATEGORY FILTERS
  // ------------------------------------------------------------

  Widget _buildCategories() {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final selected = _selectedCategory == index;

          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedCategory = index;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 17),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AppColors.green900 : Colors.white,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: selected ? AppColors.green900 : AppColors.green300,
                ),
              ),
              child: Text(
                _categories[index],
                style: AppText.label.copyWith(
                  color: selected ? Colors.white : AppColors.green900,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ------------------------------------------------------------
  // LOADING STATE
  // ------------------------------------------------------------

  Widget _buildLoading() {
    return const Padding(
      padding: EdgeInsets.all(32),
      child: Center(
        child: CircularProgressIndicator(color: AppColors.green900),
      ),
    );
  }

  // ------------------------------------------------------------
  // ERROR STATE
  // ------------------------------------------------------------

  Widget _buildError() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 48,
            color: AppColors.green500,
          ),
          const SizedBox(height: 12),
          const Text('Unable to load dorms', style: AppText.cardTitle),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: dormProvider.load,
            child: const Text('Try again'),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // EMPTY STATE
  // ------------------------------------------------------------

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          const Icon(
            Icons.search_off_rounded,
            size: 48,
            color: AppColors.green500,
          ),
          const SizedBox(height: 12),
          const Text('No dorms found', style: AppText.cardTitle),
          const SizedBox(height: 5),
          const Text(
            'Try another search or category.',
            style: AppText.bodyText,
            textAlign: TextAlign.center,
          ),
          TextButton(
            onPressed: () {
              _searchController.clear();
              setState(() {
                _selectedCategory = 0;
                _near = const NearFilter();
              });
            },
            child: const Text('Clear filters'),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------
// VIEW TOGGLE OPTION
// ------------------------------------------------------------

class _ViewToggleOption extends StatelessWidget {
  const _ViewToggleOption({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.green900 : AppColors.textSecondary;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              boxShadow: selected
                  ? const [
                      BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 17, color: color),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.label.copyWith(color: color),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------
// MAP LEGEND DOT
// ------------------------------------------------------------

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

// ------------------------------------------------------------
// MAP CONTROL BUTTON
// ------------------------------------------------------------

class _MapControlButton extends StatelessWidget {
  const _MapControlButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      elevation: 3,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(icon, color: AppColors.green900, size: 19),
        ),
      ),
    );
  }
}

/// What the Rent tab shows under the search bar.
enum _RentView { listings, analysis, priceModel }
