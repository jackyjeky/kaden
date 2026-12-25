import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';
import '../../core/models/activity.dart';
import '../../core/models/saved_route.dart';
import '../../core/providers/kaden_providers.dart';
import '../../core/services/formatters.dart';
import '../../core/services/gps_filter.dart';
import '../../core/services/gps_service.dart';
import '../../core/services/gpx_service.dart';
import '../../core/theme/kaden_colors.dart';
import '../../core/theme/kaden_typography.dart';
import '../../core/widgets/gps_status_widgets.dart';
import '../../core/widgets/kaden_map_view.dart';

class MapsScreen extends ConsumerStatefulWidget {
  const MapsScreen({super.key});

  @override
  ConsumerState<MapsScreen> createState() => _MapsScreenState();
}

class _MapsScreenState extends ConsumerState<MapsScreen> {
  final MapController _mapController = MapController();
  final TextEditingController _searchCtrl = TextEditingController();
  bool _showHeatmap = false;
  bool _showRoutes = true;
  bool _onlySaved = false;
  bool _followUser = true;
  bool _mapReady = false;
  bool _hasSnappedToGps = false;
  ActivityType _sportFilter = ActivityType.run;
  KadenMapStyle _mapStyle = KadenMapStyle.auto;
  SavedRoute? _selectedRoute;
  final Set<String> _bookmarkedIds = {};
  double? _maxLengthKm;
  String _surfaceFilter = 'All';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(locationProvider.notifier).ensureStarted();
      }
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onMapReady() {
    _mapReady = true;
    final pos = ref.read(locationProvider).position;
    if (pos != null && (!_hasSnappedToGps || _followUser)) {
      _hasSnappedToGps = true;
      _safeMove(LatLng(pos.lat, pos.lng), 16.0);
    }
  }

  void _safeMove(LatLng target, double zoom) {
    if (!_mapReady) return;
    try {
      _mapController.move(target, zoom);
    } catch (_) {
      // MapController may not be attached on very first frame in tests.
    }
  }

  Future<void> _importGpxRoute() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['gpx', 'xml'],
      );
      if (files.isEmpty) return;
      final bytes = await files.first.readAsBytes();
      final xml = utf8.decode(bytes);
      final route = GpxService.importRouteGpx(
        xml,
        fallbackName: files.first.name.replaceAll('.gpx', ''),
      );
      await ref.read(savedRoutesProvider.notifier).save(route);
      if (mounted) {
        setState(() {
          _selectedRoute = route;
          _showRoutes = true;
          _followUser = false;
        });
        if (route.points.isNotEmpty) {
          _safeMove(
            LatLng(route.points.first.lat, route.points.first.lng),
            14.2,
          );
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Imported GPX route: ${route.name}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not import GPX: $e')),
        );
      }
    }
  }

  void _followRoute(SavedRoute route) {
    ref.read(activeBreadcrumbRouteProvider.notifier).select(route);
    ref.read(selectedTabProvider.notifier).select(2);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Loaded "${route.name}" for live navigation.')),
    );
  }

  void _cycleMapStyle() {
    setState(() {
      _mapStyle = switch (_mapStyle) {
        KadenMapStyle.auto => KadenMapStyle.light,
        KadenMapStyle.dark => KadenMapStyle.light,
        KadenMapStyle.light => KadenMapStyle.terrain,
        KadenMapStyle.terrain => KadenMapStyle.dark,
      };
    });
  }

  void _recenterToUser(GpsLocationState gpsState) {
    setState(() => _followUser = true);
    if (gpsState.position != null) {
      _safeMove(
        LatLng(gpsState.position!.lat, gpsState.position!.lng),
        16.0,
      );
    } else {
      ref.read(locationProvider.notifier).retry();
    }
  }

  ({String label, Color color}) _difficultyFor(SavedRoute route) {
    final km = route.distanceM / 1000.0;
    if (km >= 15 || route.elevationGainM >= 350) {
      return (label: 'Hard', color: KadenColors.danger);
    }
    if (km >= 7 || route.elevationGainM >= 120) {
      return (label: 'Moderate', color: KadenColors.warning);
    }
    return (label: 'Easy', color: KadenColors.success);
  }

  List<SavedRoute> _filterRoutes(List<SavedRoute> all) {
    final q = _searchCtrl.text.trim().toLowerCase();
    return all.where((r) {
      if (_onlySaved && !_bookmarkedIds.contains(r.id)) return false;
      if (q.isNotEmpty && !r.name.toLowerCase().contains(q)) return false;
      if (_maxLengthKm != null && (r.distanceM / 1000.0) > _maxLengthKm!) {
        return false;
      }
      if (_surfaceFilter == 'Hilly' && r.elevationGainM < 80) return false;
      if (_surfaceFilter == 'Flat' && r.elevationGainM >= 80) return false;
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final p = KadenPalette.of(context);
    final activities = ref.watch(activitiesProvider);
    final allRoutes = ref.watch(savedRoutesProvider);
    final settings = ref.watch(settingsProvider);
    final gpsState = ref.watch(locationProvider);

    // Explicitly snap camera on first real GPS fix & while follow-mode is active.
    ref.listen<GpsLocationState>(locationProvider, (prev, next) {
      if (next.position != null && _mapReady && (!_hasSnappedToGps || _followUser)) {
        _hasSnappedToGps = true;
        _safeMove(LatLng(next.position!.lat, next.position!.lng), 16.0);
      }
    });

    final routes = _filterRoutes(allRoutes);
    if (_selectedRoute != null &&
        !routes.any((r) => r.id == _selectedRoute!.id)) {
      _selectedRoute = null;
    }

    final heatmapRoutes = _showHeatmap
        ? activities
            .where((a) => a.trackPoints.length >= 2)
            .map((a) => a.trackPoints)
            .toList()
        : const <List<TrackPoint>>[];

    final previewPoints =
        _showRoutes ? (_selectedRoute?.points ?? const []) : const <TrackPoint>[];

    final liveTrackPoint = gpsState.position != null
        ? TrackPoint(
            lat: gpsState.position!.lat,
            lng: gpsState.position!.lng,
            elevationM: gpsState.position!.elevationM,
            timestampSec: 0,
            accuracyM: gpsState.position!.accuracyM,
          )
        : null;

    final mapStyleIcon = switch (_mapStyle) {
      KadenMapStyle.terrain => Icons.terrain_rounded,
      KadenMapStyle.light => Icons.light_mode_rounded,
      KadenMapStyle.dark || KadenMapStyle.auto => Icons.layers_rounded,
    };

    return Scaffold(
      body: Stack(
        children: [
          // Full-bleed CartoDB Dark Matter / Voyager / Terrain Map
          Positioned.fill(
            child: KadenMapView(
              mapController: _mapController,
              onMapReady: _onMapReady,
              autoFitBounds: false,
              heatmapRoutes: heatmapRoutes,
              savedRoutePreview: previewPoints,
              livePosition: liveTrackPoint,
              mapStyle: _mapStyle,
              showEndpoints: false,
              initialZoom: 16.0,
              fallbackCenter: liveTrackPoint != null
                  ? LatLng(liveTrackPoint.lat, liveTrackPoint.lng)
                  : null,
              onUserPositionDrag: () {
                if (_followUser) {
                  setState(() => _followUser = false);
                }
              },
              fitPadding: const EdgeInsets.fromLTRB(32, 160, 32, 200),
            ),
          ),

          // Floating Top Search Bar + Filter Chips + GPS Status
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Search Bar with sport dropdown + text input + Saved bookmark button
                  Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: p.surface.withValues(alpha: 0.96),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: p.border, width: 1),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Row(
                      children: [
                        // Orange Sport Dropdown
                        PopupMenuButton<ActivityType>(
                          padding: EdgeInsets.zero,
                          tooltip: 'Select sport',
                          onSelected: (v) => setState(() => _sportFilter = v),
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: ActivityType.run,
                              child: Text('Run'),
                            ),
                            PopupMenuItem(
                              value: ActivityType.trail,
                              child: Text('Trail Run'),
                            ),
                            PopupMenuItem(
                              value: ActivityType.ride,
                              child: Text('Ride'),
                            ),
                          ],
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: p.accentSoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _sportFilter == ActivityType.ride
                                      ? Icons.directions_bike_rounded
                                      : _sportFilter == ActivityType.trail
                                          ? Icons.terrain_rounded
                                          : Icons.directions_run_rounded,
                                  color: KadenColors.primaryOrange,
                                  size: 16,
                                ),
                                const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: KadenColors.primaryOrange,
                                  size: 16,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _searchCtrl,
                            onChanged: (_) => setState(() {}),
                            style: TextStyle(fontSize: 13, color: p.textPrimary),
                            decoration: InputDecoration(
                              hintText: 'Search saved routes...',
                              hintStyle: TextStyle(
                                fontSize: 13,
                                color: p.textSecondary,
                              ),
                              isDense: true,
                              filled: false,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () =>
                              setState(() => _onlySaved = !_onlySaved),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 6,
                            ),
                            child: Icon(
                              _onlySaved
                                  ? Icons.bookmark_rounded
                                  : Icons.bookmark_border_rounded,
                              size: 20,
                              color: _onlySaved
                                  ? KadenColors.primaryOrange
                                  : p.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Horizontal filter pill chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _filterChip(
                          label: 'Routes',
                          icon: Icons.route_rounded,
                          active: _showRoutes,
                          onTap: () =>
                              setState(() => _showRoutes = !_showRoutes),
                          p: p,
                        ),
                        const SizedBox(width: 8),
                        _filterChip(
                          label: 'Heatmap',
                          icon: Icons.local_fire_department_rounded,
                          active: _showHeatmap,
                          onTap: () =>
                              setState(() => _showHeatmap = !_showHeatmap),
                          p: p,
                        ),
                        const SizedBox(width: 8),
                        _filterChip(
                          label: _maxLengthKm == null
                              ? 'Length'
                              : '≤${_maxLengthKm!.round()} km',
                          active: _maxLengthKm != null,
                          onTap: () => setState(() {
                            _maxLengthKm = _maxLengthKm == null
                                ? 5
                                : _maxLengthKm == 5
                                    ? 10
                                    : null;
                          }),
                          p: p,
                        ),
                        const SizedBox(width: 8),
                        _filterChip(
                          label: _surfaceFilter == 'All'
                              ? 'Elevation'
                              : _surfaceFilter,
                          active: _surfaceFilter != 'All',
                          onTap: () => setState(() {
                            _surfaceFilter = switch (_surfaceFilter) {
                              'All' => 'Hilly',
                              'Hilly' => 'Flat',
                              _ => 'All',
                            };
                          }),
                          p: p,
                        ),
                        const SizedBox(width: 8),
                        _filterChip(
                          label: 'Surface',
                          active: false,
                          onTap: () {
                            if (routes.isNotEmpty) {
                              setState(() => _selectedRoute = routes.first);
                            }
                          },
                          p: p,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  GpsStatusPill(
                    gpsState: gpsState,
                    onTap: () => _recenterToUser(gpsState),
                  ),
                  if (gpsState.needsAction) ...[
                    const SizedBox(height: 8),
                    GpsPermissionBanner(
                      gpsState: gpsState,
                      onOpenLocationSettings: () => ref
                          .read(locationProvider.notifier)
                          .openLocationSettings(),
                      onOpenAppSettings: () =>
                          ref.read(locationProvider.notifier).openAppSettings(),
                      onRetry: () =>
                          ref.read(locationProvider.notifier).retry(),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Right-side circular floating map controls
          Positioned(
            right: 12,
            top: gpsState.needsAction ? 275 : 196,
            child: Column(
              children: [
                _circleControl(
                  icon: mapStyleIcon,
                  tooltip: 'Switch map layer',
                  onTap: _cycleMapStyle,
                  p: p,
                ),
                const SizedBox(height: 10),
                _circleControl(
                  icon: _followUser
                      ? Icons.my_location_rounded
                      : Icons.location_searching_rounded,
                  tooltip: 'Recenter to GPS',
                  iconColor: _followUser
                      ? KadenColors.locationBlue
                      : p.textPrimary,
                  onTap: () => _recenterToUser(gpsState),
                  p: p,
                ),
              ],
            ),
          ),

          // Bottom area: Either selected route preview card OR route selector strip + "+ Import GPX"
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Bottom-right dark pill "+ Import GPX"
                Material(
                  color: p.surface.withValues(alpha: 0.96),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                    side: BorderSide(color: p.buttonBorder, width: 1),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: _importGpxRoute,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.add_rounded,
                            size: 18,
                            color: KadenColors.primaryOrange,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Import GPX',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                if (_selectedRoute != null)
                  _buildSelectedRouteCard(
                    p,
                    _selectedRoute!,
                    settings.unit,
                    gpsState,
                  )
                else if (_showRoutes && routes.isNotEmpty)
                  _buildRoutesCompactStrip(p, routes, settings.unit),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoutesCompactStrip(
    KadenPalette p,
    List<SavedRoute> routes,
    unit,
  ) {
    return SizedBox(
      height: 76,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: routes.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final route = routes[index];
          final diff = _difficultyFor(route);
          return Material(
            color: p.surface.withValues(alpha: 0.96),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: p.border, width: 1),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                setState(() {
                  _selectedRoute = route;
                  _followUser = false;
                });
                if (route.points.isNotEmpty) {
                  _safeMove(
                    LatLng(route.points.first.lat, route.points.first.lng),
                    14.2,
                  );
                }
              },
              child: Container(
                width: 210,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: diff.color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            route.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${KadenFormatters.distanceWithUnit(route.distanceM, unit)} · ${KadenFormatters.elevation(route.elevationGainM, unit, signed: true)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KadenTypography.tabular(
                        TextStyle(fontSize: 11, color: p.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSelectedRouteCard(
    KadenPalette p,
    SavedRoute route,
    unit,
    GpsLocationState gpsState,
  ) {
    final diff = _difficultyFor(route);
    final isBookmarked = _bookmarkedIds.contains(route.id);
    final estMin = ((route.distanceM / 1000.0) * 6.0).round().clamp(1, 999);
    String locationText = 'From your location';
    if (gpsState.position != null && route.points.isNotEmpty) {
      final dMeters = GpsFilter.haversineMeters(
        gpsState.position!.lat,
        gpsState.position!.lng,
        route.points.first.lat,
        route.points.first.lng,
      );
      if (dMeters < 500) {
        locationText = '${dMeters.round()}m from your location';
      } else {
        locationText =
            '${(dMeters / 1000.0).toStringAsFixed(1)} km from your location';
      }
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.surface.withValues(alpha: 0.98),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              // Mini route preview box
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 68,
                  height: 68,
                  child: KadenMapView(
                    primaryRoute: route.points,
                    interactive: false,
                    showEndpoints: false,
                    fitPadding: const EdgeInsets.all(8),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            route.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: Icon(
                            isBookmarked
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            size: 20,
                            color: isBookmarked
                                ? KadenColors.primaryOrange
                                : p.textSecondary,
                          ),
                          onPressed: () {
                            setState(() {
                              if (isBookmarked) {
                                _bookmarkedIds.remove(route.id);
                              } else {
                                _bookmarkedIds.add(route.id);
                              }
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: diff.color.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            diff.label,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: diff.color,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${KadenFormatters.distanceWithUnit(route.distanceM, unit)} · ${KadenFormatters.elevation(route.elevationGainM, unit, signed: true)} · ~${estMin}m',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KadenTypography.tabular(
                              TextStyle(fontSize: 11, color: p.textSecondary),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      locationText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: p.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                  ),
                  onPressed: () => setState(() => _selectedRoute = null),
                  child: const Text('Close'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                  ),
                  onPressed: () => _followRoute(route),
                  icon: const Icon(Icons.navigation_rounded, size: 16),
                  label: const Text('Start Follow'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _filterChip({
    required String label,
    IconData? icon,
    required bool active,
    required VoidCallback onTap,
    required KadenPalette p,
  }) {
    return Material(
      color: p.surface.withValues(alpha: 0.96),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(
          color: active ? KadenColors.primaryOrange : p.border,
          width: active ? 1.4 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 14,
                  color: active ? KadenColors.primaryOrange : p.textPrimary,
                ),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: active ? KadenColors.primaryOrange : p.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _circleControl({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    required KadenPalette p,
    Color? iconColor,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: p.surface.withValues(alpha: 0.95),
        shape: CircleBorder(side: BorderSide(color: p.border, width: 1)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(icon, size: 20, color: iconColor ?? p.textPrimary),
          ),
        ),
      ),
    );
  }
}
