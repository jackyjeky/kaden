import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:share_plus/share_plus.dart';
import '../../models/activity.dart';
import '../../models/route_model.dart';
import '../../services/analytics_engine.dart';
import '../../services/formatters.dart';
import '../../services/gpx_tcx_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../widgets/route_map_widget.dart';

class RouteBuilderScreen extends StatefulWidget {
  const RouteBuilderScreen({super.key});

  @override
  State<RouteBuilderScreen> createState() => _RouteBuilderScreenState();
}

class _RouteBuilderScreenState extends State<RouteBuilderScreen> {
  final List<LatLng> _waypoints = [
    const LatLng(-6.2186, 106.7985),
    const LatLng(-6.2156, 106.8025),
    const LatLng(-6.2195, 106.8060),
  ];
  final _nameCtrl = TextEditingController(text: 'Custom Senayan Route');
  final SportType _sport = SportType.run;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  List<TrackPoint> get _trackPoints {
    return List.generate(_waypoints.length, (i) {
      final ele = 15.0 + math.sin(i * 1.3) * 8.0 + (i % 3) * 3.0;
      return TrackPoint(
        lat: _waypoints[i].latitude,
        lng: _waypoints[i].longitude,
        elevationM: ele,
        timestampSec: i * 90,
      );
    });
  }

  void _makeOutAndBack() {
    if (_waypoints.length < 2) return;
    setState(() {
      final rev = _waypoints.reversed.skip(1).toList();
      _waypoints.addAll(rev);
    });
  }

  Future<SavedRoute> _buildAndSave(VoltRunState state) async {
    final pts = _trackPoints;
    final dist = AnalyticsEngine.totalDistance(pts);
    final ele = AnalyticsEngine.computeElevation(pts);
    final estSec = ((dist / 1000.0) * state.settings.thresholdPaceSecPerKm * 1.1)
        .round()
        .clamp(60, 86400);
    final route = SavedRoute(
      id: 'rt_custom_${DateTime.now().microsecondsSinceEpoch}',
      name: _nameCtrl.text.trim().isEmpty
          ? 'Custom VoltRun Route'
          : _nameCtrl.text.trim(),
      description: 'Built in VoltRun Route Builder',
      location: 'Jakarta, ID',
      sportType: _sport,
      points: pts,
      distanceM: dist,
      elevationGainM: ele.gain,
      estimatedTimeSec: estSec,
      surfacePavedPct: 95,
      difficulty: dist > 12000 ? 'Hard' : dist > 6000 ? 'Moderate' : 'Easy',
      isStarred: true,
      createdAt: DateTime.now(),
    );
    await state.saveRoute(route);
    return route;
  }

  @override
  Widget build(BuildContext context) {
    final state = VoltRunScope.of(context);
    final p = VoltPalette.of(context);
    final pts = _trackPoints;
    final dist = AnalyticsEngine.totalDistance(pts);
    final ele = AnalyticsEngine.computeElevation(pts);
    final estSec =
        ((dist / 1000.0) * state.settings.thresholdPaceSecPerKm * 1.1).round();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Route Builder'),
        actions: [
          IconButton(
            tooltip: 'Export GPX',
            icon: const Icon(Icons.download_rounded),
            onPressed: pts.length < 2
                ? null
                : () async {
                    final temp = SavedRoute(
                      id: 'tmp',
                      name: _nameCtrl.text,
                      description: '',
                      location: 'Jakarta',
                      sportType: _sport,
                      points: pts,
                      distanceM: dist,
                      elevationGainM: ele.gain,
                      estimatedTimeSec: estSec,
                      createdAt: DateTime.now(),
                    );
                    await SharePlus.instance.share(
                      ShareParams(
                        text: GpxTcxService.exportRouteGpx(temp),
                        subject: '${_nameCtrl.text}.gpx',
                      ),
                    );
                  },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                RouteMapWidget(
                  points: pts,
                  waypointMarkers: _waypoints,
                  interactive: true,
                  height: double.infinity,
                  initialCenterOverride: const LatLng(-6.2186, 106.8020),
                  initialZoomOverride: 14.5,
                  onTapMap: (pt) => setState(() => _waypoints.add(pt)),
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'Tap anywhere on map to add waypoints',
                      style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            color: p.card,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Route Name',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _stat('DISTANCE', Formatters.distance(dist, state.units), p.accent),
                      _stat('ELEV GAIN', '+${Formatters.elevation(ele.gain, state.units)}', AppColors.emerald),
                      _stat('EST TIME', Formatters.durationCompact(estSec), p.textPrimary),
                      _stat('POINTS', '${_waypoints.length}', p.textSecondary),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Compact elevation profile bar
                  if (pts.length >= 2)
                    SizedBox(
                      height: 38,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: _MiniElevPainter(points: pts, accent: p.accent),
                      ),
                    ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: _waypoints.isEmpty
                            ? null
                            : () => setState(() => _waypoints.removeLast()),
                        icon: const Icon(Icons.undo_rounded, size: 16),
                        label: const Text('Undo'),
                      ),
                      const SizedBox(width: 6),
                      OutlinedButton(
                        onPressed: _makeOutAndBack,
                        child: const Text('Loop'),
                      ),
                      const SizedBox(width: 6),
                      OutlinedButton(
                        onPressed: () => setState(() => _waypoints.clear()),
                        child: const Text('Clear'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _waypoints.length < 2
                              ? null
                              : () async {
                                  await _buildAndSave(state);
                                  if (context.mounted) Navigator.pop(context);
                                },
                          child: const Text('Save Route'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _waypoints.length < 2
                              ? null
                              : () async {
                                  final saved = await _buildAndSave(state);
                                  state.pendingTargetRoute = saved;
                                  if (context.mounted) Navigator.pop(context);
                                },
                          icon: const Icon(Icons.directions_run_rounded, size: 18),
                          label: const Text('Run This'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String val, Color color) => Column(
        children: [
          Text(label, style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700)),
          Text(
            val,
            style: AppTheme.tabular(
              TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: color),
            ),
          ),
        ],
      );
}

class _MiniElevPainter extends CustomPainter {
  final List<TrackPoint> points;
  final Color accent;
  const _MiniElevPainter({required this.points, required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    double minE = points.first.elevationM;
    double maxE = points.first.elevationM;
    for (final p in points) {
      minE = math.min(minE, p.elevationM);
      maxE = math.max(maxE, p.elevationM);
    }
    final span = math.max(maxE - minE, 4.0);
    final fill = ui.Path()..moveTo(0, size.height);
    final line = ui.Path();
    for (int i = 0; i < points.length; i++) {
      final x = (i / (points.length - 1)) * size.width;
      final y = size.height - ((points[i].elevationM - minE) / span) * (size.height - 6) - 2;
      fill.lineTo(x, y);
      if (i == 0) {
        line.moveTo(x, y);
      } else {
        line.lineTo(x, y);
      }
    }
    fill
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(fill, Paint()..color = accent.withValues(alpha: 0.2));
    canvas.drawPath(
      line,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _MiniElevPainter oldDelegate) =>
      oldDelegate.points != points;
}
