import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import '../models/activity.dart';
import '../models/athlete.dart';
import '../theme/app_colors.dart';

enum MapTileStyle { dark, light, topo }

enum PolylineColorMode { volt, pace, heartRate, elevation }

class RouteMapWidget extends StatelessWidget {
  /// Global flag so offline widget tests can disable HTTP map tiles cleanly.
  static bool enableNetworkTiles = true;

  final List<TrackPoint> points;
  final List<TrackPoint> ghostPoints;
  final List<List<TrackPoint>> heatmapLines;
  final List<List<TrackPoint>> personalHeatmapLines;
  final List<List<TrackPoint>> segmentLines;
  final List<PrivacyZone> privacyZones;
  final PolylineColorMode colorMode;
  final MapTileStyle? tileStyleOverride;
  final int? highlightIndex;
  final int? flybyIndex;
  final bool interactive;
  final bool showStartEndPins;
  final bool showReadyPuck;
  final bool showPrivacyCircles;
  final double height;
  final BorderRadius? borderRadius;
  final LatLng? initialCenterOverride;
  final double? initialZoomOverride;
  final void Function(LatLng point)? onTapMap;
  final MapController? mapController;
  final List<LatLng> waypointMarkers;

  const RouteMapWidget({
    super.key,
    required this.points,
    this.ghostPoints = const [],
    this.heatmapLines = const [],
    this.personalHeatmapLines = const [],
    this.segmentLines = const [],
    this.privacyZones = const [],
    this.colorMode = PolylineColorMode.volt,
    this.tileStyleOverride,
    this.highlightIndex,
    this.flybyIndex,
    this.interactive = false,
    this.showStartEndPins = true,
    this.showReadyPuck = false,
    this.showPrivacyCircles = false,
    this.height = 220,
    this.borderRadius,
    this.initialCenterOverride,
    this.initialZoomOverride,
    this.onTapMap,
    this.mapController,
    this.waypointMarkers = const [],
  });

  String _tileUrl(MapTileStyle style) {
    return switch (style) {
      MapTileStyle.dark || MapTileStyle.light =>
        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      MapTileStyle.topo => 'https://tile.opentopomap.org/{z}/{x}/{y}.png',
    };
  }

  @override
  Widget build(BuildContext context) {
    final p = VoltPalette.of(context);
    final style = tileStyleOverride ??
        (p.isDark ? MapTileStyle.dark : MapTileStyle.light);

    final latLngs = points.map((pt) => LatLng(pt.lat, pt.lng)).toList();
    final ghostLatLngs =
        ghostPoints.map((pt) => LatLng(pt.lat, pt.lng)).toList();

    final allFocus = <LatLng>[
      ...latLngs,
      ...ghostLatLngs,
      ...waypointMarkers,
    ];
    final center = initialCenterOverride ??
        (allFocus.isNotEmpty
            ? _centerOf(allFocus)
            : const LatLng(-6.2186, 106.8025));

    final hasMultiple = allFocus.length >= 2;
    CameraFit? initialFit;
    if (initialCenterOverride == null && hasMultiple) {
      final bounds = LatLngBounds.fromPoints(allFocus);
      initialFit = CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.all(28),
        maxZoom: 16.5,
      );
    }

    final mapContent = Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _TopoGridPainter(
              isDark: style == MapTileStyle.dark,
            ),
          ),
        ),
        FlutterMap(
          mapController: mapController,
          options: MapOptions(
            initialCenter: center,
            initialZoom: initialZoomOverride ?? 14.5,
            initialCameraFit: initialFit,
            backgroundColor: Colors.transparent,
            interactionOptions: InteractionOptions(
              flags: interactive ? InteractiveFlag.all : InteractiveFlag.none,
            ),
            onTap: onTapMap != null
                ? (tapPosition, point) => onTapMap!(point)
                : null,
          ),
          children: [
            if (enableNetworkTiles)
              TileLayer(
                urlTemplate: _tileUrl(style),
                userAgentPackageName: 'com.voltrun.app',
                maxNativeZoom: style == MapTileStyle.topo ? 17 : 19,
                errorTileCallback: (tile, error, stackTrace) {},
                tileBuilder: style == MapTileStyle.dark
                    ? (context, tileWidget, tile) => ColorFiltered(
                          colorFilter: const ColorFilter.matrix(<double>[
                            -0.215, -0.423, -0.082, 0, 196,
                            -0.227, -0.446, -0.087, 0, 209,
                            -0.251, -0.493, -0.096, 0, 234,
                            0, 0, 0, 1, 0,
                          ]),
                          child: tileWidget,
                        )
                    : style == MapTileStyle.light
                        // Subtle calm desaturation like Strava's standard light map
                        ? (context, tileWidget, tile) => ColorFiltered(
                              colorFilter: const ColorFilter.matrix(<double>[
                                0.78, 0.16, 0.06, 0, 8,
                                0.12, 0.80, 0.08, 0, 8,
                                0.10, 0.14, 0.76, 0, 10,
                                0, 0, 0, 1, 0,
                              ]),
                              child: tileWidget,
                            )
                        : null,
              ),
            if (heatmapLines.isNotEmpty)
              PolylineLayer(
                polylines: [
                  for (final line in heatmapLines)
                    if (line.length >= 2)
                      Polyline(
                        points: line.map((e) => LatLng(e.lat, e.lng)).toList(),
                        color: const Color(0xFF00A8E8).withValues(alpha: 0.25),
                        strokeWidth: 9,
                      ),
                  for (final line in heatmapLines)
                    if (line.length >= 2)
                      Polyline(
                        points: line.map((e) => LatLng(e.lat, e.lng)).toList(),
                        color: const Color(0xFF00D4FF).withValues(alpha: 0.65),
                        strokeWidth: 3.0,
                      ),
                ],
              ),
            if (personalHeatmapLines.isNotEmpty)
              PolylineLayer(
                polylines: [
                  for (final line in personalHeatmapLines)
                    if (line.length >= 2)
                      Polyline(
                        points: line.map((e) => LatLng(e.lat, e.lng)).toList(),
                        color: AppColors.voltSport.withValues(alpha: 0.28),
                        strokeWidth: 8,
                      ),
                  for (final line in personalHeatmapLines)
                    if (line.length >= 2)
                      Polyline(
                        points: line.map((e) => LatLng(e.lat, e.lng)).toList(),
                        color: (style == MapTileStyle.dark
                                ? AppColors.voltSportDark
                                : AppColors.voltSport)
                            .withValues(alpha: 0.85),
                        strokeWidth: 2.5,
                      ),
                ],
              ),
            if (segmentLines.isNotEmpty)
              PolylineLayer(
                polylines: [
                  for (final line in segmentLines)
                    if (line.length >= 2)
                      Polyline(
                        points: line.map((e) => LatLng(e.lat, e.lng)).toList(),
                        color: AppColors.gold.withValues(alpha: 0.85),
                        strokeWidth: 3.5,
                      ),
                ],
              ),
            if (showPrivacyCircles && privacyZones.isNotEmpty)
              CircleLayer(
                circles: [
                  for (final z in privacyZones.where((e) => e.enabled))
                    CircleMarker(
                      point: LatLng(z.lat, z.lng),
                      radius: z.radiusMeters,
                      useRadiusInMeter: true,
                      color: AppColors.voltSport.withValues(alpha: 0.14),
                      borderColor: AppColors.voltSport.withValues(alpha: 0.5),
                      borderStrokeWidth: 1.5,
                    ),
                ],
              ),
            if (ghostLatLngs.length >= 2)
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: ghostLatLngs,
                    color: AppColors.cyan.withValues(alpha: 0.72),
                    strokeWidth: 3.5,
                    pattern: const StrokePattern.dotted(spacingFactor: 2.2),
                  ),
                ],
              ),
            if (latLngs.length >= 2) ...[
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: latLngs,
                    color: style == MapTileStyle.dark
                        ? Colors.black.withValues(alpha: 0.55)
                        : Colors.white.withValues(alpha: 0.85),
                    strokeWidth: 5.8,
                  ),
                ],
              ),
              PolylineLayer(
                polylines: _buildColoredPolylines(points, style),
              ),
            ],
            MarkerLayer(
              markers: [
                if (showReadyPuck && latLngs.isNotEmpty)
                  Marker(
                    point: latLngs.last,
                    width: 44,
                    height: 44,
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.voltSport.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.voltSport.withValues(alpha: 0.35),
                          width: 1,
                        ),
                      ),
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: const Color(0xFF007AFF),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2.8),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.25),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else if (showStartEndPins && latLngs.isNotEmpty) ...[
                  Marker(
                    point: latLngs.first,
                    width: 10,
                    height: 10,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.emerald,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.8),
                      ),
                    ),
                  ),
                  if (latLngs.length > 1)
                    Marker(
                      point: latLngs.last,
                      width: 11,
                      height: 11,
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF18181B),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.8),
                        ),
                      ),
                    ),
                ],
                for (int i = 0; i < waypointMarkers.length; i++)
                  Marker(
                    point: waypointMarkers[i],
                    width: 22,
                    height: 22,
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.voltSport,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Text(
                        '${i + 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                if (highlightIndex != null &&
                    highlightIndex! >= 0 &&
                    highlightIndex! < latLngs.length)
                  Marker(
                    point: latLngs[highlightIndex!],
                    width: 20,
                    height: 20,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.voltSport,
                          width: 3,
                        ),
                      ),
                    ),
                  ),
                if (flybyIndex != null &&
                    flybyIndex! >= 0 &&
                    flybyIndex! < latLngs.length)
                  Marker(
                    point: latLngs[flybyIndex!],
                    width: 28,
                    height: 28,
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.voltSport.withValues(alpha: 0.28),
                        shape: BoxShape.circle,
                      ),
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: AppColors.voltSport,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ],
    );

    final widget = SizedBox(height: height, width: double.infinity, child: mapContent);
    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: widget);
    }
    return widget;
  }

  LatLng _centerOf(List<LatLng> pts) {
    double lat = 0, lng = 0;
    for (final p in pts) {
      lat += p.latitude;
      lng += p.longitude;
    }
    return LatLng(lat / pts.length, lng / pts.length);
  }

  List<Polyline> _buildColoredPolylines(
    List<TrackPoint> pts,
    MapTileStyle style,
  ) {
    final baseColor = style == MapTileStyle.dark
        ? AppColors.voltSportDark
        : AppColors.voltSport;
    if (colorMode == PolylineColorMode.volt || pts.length < 3) {
      return [
        Polyline(
          points: pts.map((e) => LatLng(e.lat, e.lng)).toList(),
          color: baseColor,
          strokeWidth: 3.5,
        ),
      ];
    }

    final segs = <Polyline>[];
    double minEle = pts.first.elevationM;
    double maxEle = pts.first.elevationM;
    if (colorMode == PolylineColorMode.elevation) {
      for (final p in pts) {
        if (p.elevationM < minEle) minEle = p.elevationM;
        if (p.elevationM > maxEle) maxEle = p.elevationM;
      }
    }

    for (int i = 1; i < pts.length; i++) {
      final a = pts[i - 1];
      final b = pts[i];
      Color c = baseColor;
      if (colorMode == PolylineColorMode.heartRate) {
        final hr = b.heartRate > 0 ? b.heartRate : 155;
        final t = ((hr - 125) / 60.0).clamp(0.0, 1.0);
        c = Color.lerp(AppColors.cyan, AppColors.coral, t) ?? AppColors.coral;
      } else if (colorMode == PolylineColorMode.elevation) {
        final span = math.max(maxEle - minEle, 1.0);
        final t = ((b.elevationM - minEle) / span).clamp(0.0, 1.0);
        c = Color.lerp(AppColors.emerald, AppColors.gold, t) ?? AppColors.gold;
      } else if (colorMode == PolylineColorMode.pace) {
        final t = ((math.sin(i * 0.25) + 1) / 2).clamp(0.0, 1.0);
        c = Color.lerp(AppColors.emerald, baseColor, t) ?? baseColor;
      }
      segs.add(
        Polyline(
          points: [LatLng(a.lat, a.lng), LatLng(b.lat, b.lng)],
          color: c,
          strokeWidth: 3.8,
        ),
      );
    }
    return segs;
  }
}

class _TopoGridPainter extends CustomPainter {
  final bool isDark;
  const _TopoGridPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final bg = isDark ? const Color(0xFF14171D) : const Color(0xFFECEFF3);
    canvas.drawRect(Offset.zero & size, Paint()..color = bg);

    final gridPaint = Paint()
      ..color = (isDark ? Colors.white : Colors.black).withValues(alpha: 0.035)
      ..strokeWidth = 1;
    const step = 36.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _TopoGridPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

class MiniRoutePainter extends CustomPainter {
  final List<TrackPoint> points;
  final Color color;
  final double strokeWidth;

  const MiniRoutePainter({
    required this.points,
    this.color = AppColors.voltSport,
    this.strokeWidth = 3.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    double minLat = points.first.lat, maxLat = points.first.lat;
    double minLng = points.first.lng, maxLng = points.first.lng;
    for (final p in points) {
      if (p.lat < minLat) minLat = p.lat;
      if (p.lat > maxLat) maxLat = p.lat;
      if (p.lng < minLng) minLng = p.lng;
      if (p.lng > maxLng) maxLng = p.lng;
    }
    const pad = 10.0;
    final w = math.max(size.width - pad * 2, 1.0);
    final h = math.max(size.height - pad * 2, 1.0);
    final lngSpan = math.max(maxLng - minLng, 0.0001);
    final latSpan = math.max(maxLat - minLat, 0.0001);
    final scale = math.min(w / lngSpan, h / latSpan);
    final ox = (size.width - lngSpan * scale) / 2;
    final oy = (size.height - latSpan * scale) / 2;

    final path = Path();
    for (int i = 0; i < points.length; i++) {
      final x = ox + (points[i].lng - minLng) * scale;
      final y = oy + (maxLat - points[i].lat) * scale;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant MiniRoutePainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.color != color;
}
