import 'dart:math' as math;
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';
import '../models/activity.dart';
import '../providers/kaden_providers.dart';
import '../services/analytics_engine.dart';
import '../theme/kaden_colors.dart';

enum KadenMapStyle { standard, topo }

/// Reusable free OpenStreetMap view with DarkMatter/Positron filtering,
/// `userAgentPackageName: 'com.kaden.app'`, pace-colored routes, personal
/// heatmap glow overlays, GPX breadcrumb guidance, and live GPS puck.
class KadenMapView extends ConsumerWidget {
  final List<TrackPoint> primaryRoute;
  final List<PaceSegmentPolyline> paceSegments;
  final List<List<TrackPoint>> heatmapRoutes;
  final List<TrackPoint> breadcrumbRoute;
  final List<TrackPoint> savedRoutePreview;
  final TrackPoint? livePosition;
  final bool interactive;
  final bool showEndpoints;
  final KadenMapStyle mapStyle;
  final MapController? mapController;
  final EdgeInsets fitPadding;
  final double initialZoom;
  final LatLng fallbackCenter;

  const KadenMapView({
    super.key,
    this.primaryRoute = const [],
    this.paceSegments = const [],
    this.heatmapRoutes = const [],
    this.breadcrumbRoute = const [],
    this.savedRoutePreview = const [],
    this.livePosition,
    this.interactive = true,
    this.showEndpoints = true,
    this.mapStyle = KadenMapStyle.standard,
    this.mapController,
    this.fitPadding = const EdgeInsets.all(28),
    this.initialZoom = 14.2,
    this.fallbackCenter = const LatLng(-6.2186, 106.8020),
  });

  // DarkMatter-inspired inversion + charcoal tint for free OSM tiles.
  static const List<double> _darkMatrix = [
    -0.84, 0.0, 0.0, 0.0, 224.0,
    0.0, -0.84, 0.0, 0.0, 224.0,
    0.0, 0.0, -0.82, 0.0, 232.0,
    0.0, 0.0, 0.0, 1.0, 0.0,
  ];

  // Positron-inspired gentle desaturation for clean light-mode outdoor maps.
  static const List<double> _lightMatrix = [
    0.76, 0.16, 0.08, 0.0, 12.0,
    0.10, 0.80, 0.10, 0.0, 12.0,
    0.08, 0.16, 0.76, 0.0, 14.0,
    0.0, 0.0, 0.0, 1.0, 0.0,
  ];

  List<LatLng> _collectAllBoundsPoints() {
    final pts = <LatLng>[];
    for (final p in primaryRoute) {
      pts.add(LatLng(p.lat, p.lng));
    }
    for (final seg in paceSegments) {
      for (final p in seg.points) {
        pts.add(LatLng(p.lat, p.lng));
      }
    }
    for (final route in heatmapRoutes) {
      for (final p in route) {
        pts.add(LatLng(p.lat, p.lng));
      }
    }
    for (final p in breadcrumbRoute) {
      pts.add(LatLng(p.lat, p.lng));
    }
    for (final p in savedRoutePreview) {
      pts.add(LatLng(p.lat, p.lng));
    }
    if (livePosition != null) {
      pts.add(LatLng(livePosition!.lat, livePosition!.lng));
    }
    return pts;
  }

  CameraFit? _computeCameraFit(List<LatLng> all) {
    if (all.length < 2) return null;
    double minLat = all.first.latitude;
    double maxLat = all.first.latitude;
    double minLng = all.first.longitude;
    double maxLng = all.first.longitude;
    for (final pt in all) {
      minLat = math.min(minLat, pt.latitude);
      maxLat = math.max(maxLat, pt.latitude);
      minLng = math.min(minLng, pt.longitude);
      maxLng = math.max(maxLng, pt.longitude);
    }
    final latPad = math.max((maxLat - minLat) * 0.08, 0.0008);
    final lngPad = math.max((maxLng - minLng) * 0.08, 0.0008);
    return CameraFit.bounds(
      bounds: LatLngBounds(
        LatLng(minLat - latPad, minLng - lngPad),
        LatLng(maxLat + latPad, maxLng + lngPad),
      ),
      padding: fitPadding,
      maxZoom: 16.8,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = KadenPalette.of(context);
    final disableTiles = ref.watch(useOfflineTestTilesProvider);
    final allPts = _collectAllBoundsPoints();
    final fit = _computeCameraFit(allPts);
    final center = allPts.isNotEmpty ? allPts.first : fallbackCenter;

    final polylines = <Polyline>[];

    // 1. Personal Heatmap (glowing multi-run #FC4C02 overlays)
    for (final runPts in heatmapRoutes) {
      if (runPts.length < 2) continue;
      final coords = runPts.map((e) => LatLng(e.lat, e.lng)).toList();
      polylines.add(
        Polyline(
          points: coords,
          strokeWidth: 7.5,
          color: KadenColors.primaryOrange.withValues(alpha: 0.18),
        ),
      );
      polylines.add(
        Polyline(
          points: coords,
          strokeWidth: 2.8,
          color: KadenColors.primaryOrange.withValues(alpha: 0.78),
        ),
      );
    }

    // 2. Saved route preview overlay
    if (savedRoutePreview.length >= 2) {
      polylines.add(
        Polyline(
          points: savedRoutePreview.map((e) => LatLng(e.lat, e.lng)).toList(),
          strokeWidth: 3.4,
          color: KadenColors.routeGuide.withValues(alpha: 0.9),
        ),
      );
    }

    // 3. Breadcrumb navigation guide route (during live recording)
    if (breadcrumbRoute.length >= 2) {
      polylines.add(
        Polyline(
          points: breadcrumbRoute.map((e) => LatLng(e.lat, e.lng)).toList(),
          strokeWidth: 5.5,
          color: Colors.black.withValues(alpha: p.isDark ? 0.55 : 0.16),
        ),
      );
      polylines.add(
        Polyline(
          points: breadcrumbRoute.map((e) => LatLng(e.lat, e.lng)).toList(),
          strokeWidth: 3.2,
          color: KadenColors.routeGuide,
          pattern: const StrokePattern.dotted(spacingFactor: 1.8),
        ),
      );
    }

    // 4. Pace-color-coded route segments (Activity Detail)
    if (paceSegments.isNotEmpty) {
      for (final seg in paceSegments) {
        if (seg.points.length < 2) continue;
        final coords = seg.points.map((e) => LatLng(e.lat, e.lng)).toList();
        polylines.add(
          Polyline(
            points: coords,
            strokeWidth: 6.2,
            color: p.isDark
                ? Colors.black.withValues(alpha: 0.48)
                : Colors.white.withValues(alpha: 0.85),
          ),
        );
        polylines.add(
          Polyline(
            points: coords,
            strokeWidth: 3.8,
            color: seg.color,
          ),
        );
      }
    } else if (primaryRoute.length >= 2) {
      // 5. Primary #FC4C02 polyline (Feed mini-map / Live Record)
      final coords = primaryRoute.map((e) => LatLng(e.lat, e.lng)).toList();
      polylines.add(
        Polyline(
          points: coords,
          strokeWidth: 6.2,
          color: p.isDark
              ? Colors.black.withValues(alpha: 0.50)
              : Colors.white.withValues(alpha: 0.88),
        ),
      );
      polylines.add(
        Polyline(
          points: coords,
          strokeWidth: 3.6,
          color: KadenColors.primaryOrange,
        ),
      );
    }

    final markers = <Marker>[];
    final endpointSource = primaryRoute.isNotEmpty
        ? primaryRoute
        : (paceSegments.isNotEmpty
            ? [
                paceSegments.first.points.first,
                paceSegments.last.points.last,
              ]
            : const <TrackPoint>[]);

    if (showEndpoints && endpointSource.length >= 2) {
      final start = endpointSource.first;
      final end = endpointSource.last;
      markers.add(
        Marker(
          point: LatLng(start.lat, start.lng),
          width: 14,
          height: 14,
          child: Container(
            decoration: BoxDecoration(
              color: KadenColors.success,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2.2),
            ),
          ),
        ),
      );
      if (livePosition == null) {
        markers.add(
          Marker(
            point: LatLng(end.lat, end.lng),
            width: 14,
            height: 14,
            child: Container(
              decoration: BoxDecoration(
                color: p.isDark ? Colors.white : KadenColors.lightTextPrimary,
                shape: BoxShape.circle,
                border: Border.all(
                  color: KadenColors.primaryOrange,
                  width: 2.6,
                ),
              ),
            ),
          ),
        );
      }
    }

    if (livePosition != null) {
      markers.add(
        Marker(
          point: LatLng(livePosition!.lat, livePosition!.lng),
          width: 34,
          height: 34,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: KadenColors.primaryOrange.withValues(alpha: 0.24),
                  shape: BoxShape.circle,
                ),
              ),
              Container(
                width: 15,
                height: 15,
                decoration: BoxDecoration(
                  color: KadenColors.primaryOrange,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2.5),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final urlTemplate = mapStyle == KadenMapStyle.topo
        ? 'https://tile.opentopomap.org/{z}/{x}/{y}.png'
        : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

    return ColoredBox(
      color: p.isDark ? const Color(0xFF17181C) : const Color(0xFFE9EAEE),
      child: IgnorePointer(
        ignoring: !interactive,
        child: FlutterMap(
          mapController: mapController,
          options: MapOptions(
            initialCenter: center,
            initialZoom: initialZoom,
            initialCameraFit: fit,
            interactionOptions: InteractionOptions(
              flags: interactive ? InteractiveFlag.all : InteractiveFlag.none,
            ),
          ),
          children: [
            if (!disableTiles)
              TileLayer(
                urlTemplate: urlTemplate,
                userAgentPackageName: 'com.kaden.app',
                tileBuilder: (context, tileWidget, tile) {
                  if (mapStyle == KadenMapStyle.topo) return tileWidget;
                  return ColorFiltered(
                    colorFilter: ColorFilter.matrix(
                      p.isDark ? _darkMatrix : _lightMatrix,
                    ),
                    child: tileWidget,
                  );
                },
              ),
            if (polylines.isNotEmpty) PolylineLayer(polylines: polylines),
            if (markers.isNotEmpty) MarkerLayer(markers: markers),
          ],
        ),
      ),
    );
  }
}
