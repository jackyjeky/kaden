import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';
import '../models/activity.dart';
import '../providers/kaden_providers.dart';
import '../services/analytics_engine.dart';
import '../theme/kaden_colors.dart';

enum KadenMapStyle { auto, dark, light, terrain }

/// 1x1 dark charcoal (#161618) PNG fallback so failed network tiles never flash white.
final Uint8List _kDarkFallbackTileBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYGBoAAADAAH/p8Q7AAAAAElFTkSuQmCC',
);

/// 1x1 light muted (#E8EAED) PNG fallback for light mode map tiles.
final Uint8List _kLightFallbackTileBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mN8+fLlfwAJhgP4J0oLAAAAAABJRU5ErkJggg==',
);

/// Free, zero-API-key Esri World Dark Gray / World Street / World Topo map view
/// with zero ColorFilter hacks, `userAgentPackageName: 'com.kaden.app'`,
/// pace-colored routes, personal heatmap glow overlays, GPX breadcrumb
/// guidance, and Strava-style blue/white live GPS location marker.
class KadenMapView extends ConsumerWidget {
  final List<TrackPoint> primaryRoute;
  final List<PaceSegmentPolyline> paceSegments;
  final List<List<TrackPoint>> heatmapRoutes;
  final List<TrackPoint> breadcrumbRoute;
  final List<TrackPoint> savedRoutePreview;
  final TrackPoint? livePosition;
  final bool interactive;
  final bool showEndpoints;
  final bool autoFitBounds;
  final KadenMapStyle mapStyle;
  final MapController? mapController;
  final EdgeInsets fitPadding;
  final double initialZoom;
  final LatLng? fallbackCenter;
  final VoidCallback? onMapReady;
  final VoidCallback? onUserPositionDrag;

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
    this.autoFitBounds = true,
    this.mapStyle = KadenMapStyle.auto,
    this.mapController,
    this.fitPadding = const EdgeInsets.all(28),
    this.initialZoom = 15.0,
    this.fallbackCenter,
    this.onMapReady,
    this.onUserPositionDrag,
  });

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
    final fit = autoFitBounds ? _computeCameraFit(allPts) : null;

    final LatLng center;
    final double resolvedZoom;
    if (!autoFitBounds && livePosition != null) {
      center = LatLng(livePosition!.lat, livePosition!.lng);
      resolvedZoom = initialZoom;
    } else if (allPts.isNotEmpty) {
      center = allPts.first;
      resolvedZoom = initialZoom;
    } else if (fallbackCenter != null) {
      center = fallbackCenter!;
      resolvedZoom = initialZoom;
    } else {
      // No fake hardcoded city fallback: zoom out gracefully until live GPS arrives.
      center = const LatLng(0.0, 108.0);
      resolvedZoom = 2.4;
    }

    final resolvedStyle = switch (mapStyle) {
      KadenMapStyle.auto => p.isDark ? KadenMapStyle.dark : KadenMapStyle.light,
      _ => mapStyle,
    };

    final String urlTemplate;
    final String? referenceUrlTemplate;
    final int maxNativeZoom;
    final Color bgColor;
    final Uint8List fallbackTileBytes;

    switch (resolvedStyle) {
      case KadenMapStyle.light:
        urlTemplate =
            'https://services.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/{z}/{y}/{x}';
        referenceUrlTemplate = null;
        maxNativeZoom = 18;
        bgColor = const Color(0xFFE8EAED);
        fallbackTileBytes = _kLightFallbackTileBytes;
      case KadenMapStyle.terrain:
        urlTemplate =
            'https://services.arcgisonline.com/ArcGIS/rest/services/World_Topo_Map/MapServer/tile/{z}/{y}/{x}';
        referenceUrlTemplate = null;
        maxNativeZoom = 18;
        bgColor = p.isDark ? const Color(0xFF161618) : const Color(0xFFE8EAED);
        fallbackTileBytes =
            p.isDark ? _kDarkFallbackTileBytes : _kLightFallbackTileBytes;
      case KadenMapStyle.dark:
      case KadenMapStyle.auto:
        urlTemplate =
            'https://services.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Base/MapServer/tile/{z}/{y}/{x}';
        referenceUrlTemplate =
            'https://services.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Reference/MapServer/tile/{z}/{y}/{x}';
        maxNativeZoom = 16;
        bgColor = const Color(0xFF222226);
        fallbackTileBytes = _kDarkFallbackTileBytes;
    }

    final polylines = <Polyline>[];

    // 1. Personal Heatmap (glowing multi-run #FC4C02 overlays)
    for (final runPts in heatmapRoutes) {
      if (runPts.length < 2) continue;
      final coords = runPts.map((e) => LatLng(e.lat, e.lng)).toList();
      polylines.add(
        Polyline(
          points: coords,
          strokeWidth: 8.5,
          color: KadenColors.primaryOrange.withValues(alpha: 0.22),
        ),
      );
      polylines.add(
        Polyline(
          points: coords,
          strokeWidth: 2.8,
          color: KadenColors.primaryOrange.withValues(alpha: 0.85),
        ),
      );
    }

    // 2. Saved route preview overlay
    if (savedRoutePreview.length >= 2) {
      polylines.add(
        Polyline(
          points: savedRoutePreview.map((e) => LatLng(e.lat, e.lng)).toList(),
          strokeWidth: 6.0,
          color: Colors.black.withValues(alpha: p.isDark ? 0.45 : 0.14),
        ),
      );
      polylines.add(
        Polyline(
          points: savedRoutePreview.map((e) => LatLng(e.lat, e.lng)).toList(),
          strokeWidth: 3.4,
          color: KadenColors.locationBlue,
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
            color: resolvedStyle == KadenMapStyle.light
                ? Colors.white.withValues(alpha: 0.85)
                : Colors.black.withValues(alpha: 0.50),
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
          color: resolvedStyle == KadenMapStyle.light
              ? Colors.white.withValues(alpha: 0.88)
              : Colors.black.withValues(alpha: 0.55),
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

    // Strava-style real current location marker: #0A84FF dot + crisp white border + halo
    if (livePosition != null) {
      markers.add(
        Marker(
          point: LatLng(livePosition!.lat, livePosition!.lng),
          width: 46,
          height: 46,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: KadenColors.locationBlue.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: KadenColors.locationBlue.withValues(alpha: 0.36),
                    width: 1.2,
                  ),
                ),
              ),
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: KadenColors.locationBlue,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2.8),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x55000000),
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
    }

    return ColoredBox(
      color: bgColor,
      child: IgnorePointer(
        ignoring: !interactive,
        child: FlutterMap(
          mapController: mapController,
          options: MapOptions(
            initialCenter: center,
            initialZoom: resolvedZoom,
            initialCameraFit: fit,
            backgroundColor: bgColor,
            onMapReady: onMapReady,
            onPositionChanged: (_, hasGesture) {
              if (hasGesture && onUserPositionDrag != null) {
                onUserPositionDrag!();
              }
            },
            interactionOptions: InteractionOptions(
              flags: interactive ? InteractiveFlag.all : InteractiveFlag.none,
            ),
          ),
          children: [
            if (!disableTiles)
              TileLayer(
                urlTemplate: urlTemplate,
                subdomains: const [],
                maxNativeZoom: maxNativeZoom,
                userAgentPackageName: 'com.kaden.app',
                errorImage: MemoryImage(fallbackTileBytes),
                tileDisplay: const TileDisplay.instantaneous(),
              ),
            if (!disableTiles && referenceUrlTemplate != null)
              TileLayer(
                urlTemplate: referenceUrlTemplate,
                subdomains: const [],
                maxNativeZoom: maxNativeZoom,
                userAgentPackageName: 'com.kaden.app',
                tileDisplay: const TileDisplay.instantaneous(),
              ),
            if (polylines.isNotEmpty) PolylineLayer(polylines: polylines),
            if (markers.isNotEmpty) MarkerLayer(markers: markers),
          ],
        ),
      ),
    );
  }
}
