import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../models/activity.dart';
import '../../models/route_model.dart';
import '../../services/formatters.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/route_map_widget.dart';
import 'route_builder_screen.dart';
import 'segment_detail_screen.dart';

class MapsScreen extends StatefulWidget {
  final ValueChanged<SavedRoute> onStartRouteRun;
  const MapsScreen({super.key, required this.onStartRouteRun});

  @override
  State<MapsScreen> createState() => _MapsScreenState();
}

class _MapsScreenState extends State<MapsScreen> {
  final _mapCtrl = MapController();
  MapTileStyle? _tileStyle;
  bool _showGlobalHeatmap = false;
  bool _showPersonalHeatmap = true;
  bool _showSegments = true;
  SportType? _sportFilter;
  int _sheetTab = 0; // 0: Routes, 1: Segments, 2: Saved
  String _search = '';

  void _openLayersSheet() {
    final p = VoltPalette.of(context);
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: p.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text('Map Style & Layers',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _styleOption('Dark', MapTileStyle.dark, setModalState),
                    const SizedBox(width: 8),
                    _styleOption('Light', MapTileStyle.light, setModalState),
                    const SizedBox(width: 8),
                    _styleOption('Topo', MapTileStyle.topo, setModalState),
                  ],
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Global Heatmap (Pro)'),
                  subtitle: const Text('Popular running & cycling corridors'),
                  value: _showGlobalHeatmap,
                  activeThumbColor: AppColors.cyan,
                  onChanged: (v) {
                    setModalState(() => _showGlobalHeatmap = v);
                    setState(() => _showGlobalHeatmap = v);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Personal Heatmap (Pro)'),
                  subtitle: const Text('All your recorded VoltRun tracks'),
                  value: _showPersonalHeatmap,
                  activeThumbColor: AppColors.volt,
                  onChanged: (v) {
                    setModalState(() => _showPersonalHeatmap = v);
                    setState(() => _showPersonalHeatmap = v);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Segments Overlay'),
                  subtitle: const Text('Show gold KOM/PR segment lines'),
                  value: _showSegments,
                  activeThumbColor: AppColors.gold,
                  onChanged: (v) {
                    setModalState(() => _showSegments = v);
                    setState(() => _showSegments = v);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _styleOption(
    String label,
    MapTileStyle style,
    StateSetter setModalState,
  ) {
    final p = VoltPalette.of(context);
    final curr = _tileStyle ?? (p.isDark ? MapTileStyle.dark : MapTileStyle.light);
    final active = curr == style;
    return Expanded(
      child: InkWell(
        onTap: () {
          setModalState(() => _tileStyle = style);
          setState(() => _tileStyle = style);
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? p.accentFill : p.elevated,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: active ? p.accentFill : p.border),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: active ? p.onAccentFill : p.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = VoltRunScope.of(context);
    final p = VoltPalette.of(context);

    final routes = state.routes.where((r) {
      if (_sportFilter != null && r.sportType != _sportFilter) return false;
      if (_search.isNotEmpty &&
          !r.name.toLowerCase().contains(_search.toLowerCase()) &&
          !r.location.toLowerCase().contains(_search.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();

    final segments = state.segments.where((s) {
      if (_sportFilter != null && s.sportType != _sportFilter) return false;
      if (_search.isNotEmpty &&
          !s.name.toLowerCase().contains(_search.toLowerCase()) &&
          !s.location.toLowerCase().contains(_search.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();

    final savedRoutes = routes.where((r) => r.isStarred).toList();
    final savedSegs = segments.where((s) => s.isStarred).toList();

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: RouteMapWidget(
              mapController: _mapCtrl,
              points: const [],
              tileStyleOverride: _tileStyle,
              interactive: true,
              showStartEndPins: false,
              height: MediaQuery.sizeOf(context).height,
              initialCenterOverride: const LatLng(-6.2186, 106.8050),
              initialZoomOverride: 13.0,
              heatmapLines: _showGlobalHeatmap
                  ? state.activities.map((a) => a.routePoints).toList()
                  : const [],
              personalHeatmapLines: _showPersonalHeatmap
                  ? state.ownActivities.map((a) => a.routePoints).toList()
                  : const [],
              segmentLines: _showSegments
                  ? segments.map((s) => s.points).toList()
                  : const [],
            ),
          ),

          // Top search + sport filter bar
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                  child: Container(
                    decoration: BoxDecoration(
                      color: p.card.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.border),
                    ),
                    child: TextField(
                      onChanged: (v) => setState(() => _search = v),
                      decoration: const InputDecoration(
                        hintText: 'Search routes or segments...',
                        prefixIcon: Icon(Icons.search_rounded),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                      ),
                    ),
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      _sportChip('All', null, p),
                      _sportChip('Run', SportType.run, p),
                      _sportChip('Trail', SportType.trailRun, p),
                      _sportChip('Ride', SportType.ride, p),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Floating Map Controls
          Positioned(
            right: 12,
            top: 150,
            child: Column(
              children: [
                _fabBtn(Icons.layers_rounded, 'Layers', _openLayersSheet, p),
                const SizedBox(height: 8),
                _fabBtn(
                  Icons.my_location_rounded,
                  'Center',
                  () => _mapCtrl.move(const LatLng(-6.2186, 106.8050), 13.5),
                  p,
                ),
                const SizedBox(height: 8),
                _fabBtn(
                  Icons.add_road_rounded,
                  'Build Route',
                  () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const RouteBuilderScreen(),
                    ),
                  ),
                  p,
                  accent: true,
                ),
              ],
            ),
          ),

          // Draggable Bottom Sheet (Routes / Segments / Saved)
          DraggableScrollableSheet(
            initialChildSize: 0.38,
            minChildSize: 0.16,
            maxChildSize: 0.85,
            builder: (_, scrollCtrl) => Container(
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
                border: Border(top: BorderSide(color: p.border)),
              ),
              child: ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: p.border,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _tabBtn('Routes', 0, p),
                      const SizedBox(width: 8),
                      _tabBtn('Segments', 1, p),
                      const SizedBox(width: 8),
                      _tabBtn('Saved', 2, p),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_sheetTab == 0)
                    for (final r in routes) _routeTile(r, state, p),
                  if (_sheetTab == 1)
                    for (final s in segments) _segmentTile(s.id, state, p),
                  if (_sheetTab == 2) ...[
                    if (savedRoutes.isEmpty && savedSegs.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        child: Center(
                          child: Text(
                            'Star any route or segment to pin it here.',
                            style: TextStyle(color: p.textSecondary),
                          ),
                        ),
                      ),
                    for (final r in savedRoutes) _routeTile(r, state, p),
                    for (final s in savedSegs) _segmentTile(s.id, state, p),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _routeTile(SavedRoute r, VoltRunState state, VoltPalette p) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.elevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: const Color(0xFF0E1217),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: p.border),
            ),
            child: CustomPaint(
              painter: MiniRoutePainter(points: r.points, strokeWidth: 2.6),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                const SizedBox(height: 2),
                Text(
                  '${Formatters.distance(r.distanceM, state.units, decimals: 1)} · +${Formatters.elevation(r.elevationGainM, state.units)} · ${r.difficulty}',
                  style: TextStyle(fontSize: 12, color: p.textSecondary),
                ),
                const SizedBox(height: 4),
                Text(
                  '${r.surfacePavedPct}% paved · Est ${Formatters.durationCompact(r.estimatedTimeSec)}',
                  style: TextStyle(fontSize: 11, color: p.textTertiary),
                ),
              ],
            ),
          ),
          Column(
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  r.isStarred ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: r.isStarred ? AppColors.gold : p.textTertiary,
                ),
                onPressed: () => state.toggleRouteStar(r.id),
              ),
              InkWell(
                onTap: () => widget.onStartRouteRun(r),
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.volt,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Run',
                    style: TextStyle(
                      color: AppColors.darkScaffold,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _segmentTile(String segId, VoltRunState state, VoltPalette p) {
    final s = state.getSegmentById(segId);
    if (s == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: p.elevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: p.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.gold.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.flag_rounded, color: AppColors.gold),
        ),
        title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
        subtitle: Text(
          '${Formatters.distance(s.distanceM, state.units, decimals: 1)} · ${s.avgGradePct}% · KOM ${Formatters.duration(s.komTimeSec)}',
          style: TextStyle(fontSize: 12, color: p.textSecondary),
        ),
        trailing: IconButton(
          icon: Icon(
            s.isStarred ? Icons.star_rounded : Icons.star_outline_rounded,
            color: s.isStarred ? AppColors.gold : p.textTertiary,
          ),
          onPressed: () => state.toggleSegmentStar(s.id),
        ),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => SegmentDetailScreen(segmentId: s.id),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sportChip(String label, SportType? type, VoltPalette p) {
    final active = _sportFilter == type;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: active,
        selectedColor: AppColors.volt,
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: active ? AppColors.darkScaffold : p.textPrimary,
        ),
        onSelected: (_) => setState(() => _sportFilter = type),
      ),
    );
  }

  Widget _fabBtn(
    IconData icon,
    String tooltip,
    VoidCallback onTap,
    VoltPalette p, {
    bool accent = false,
  }) {
    return FloatingActionButton.small(
      heroTag: 'maps_$tooltip',
      tooltip: tooltip,
      backgroundColor: accent ? AppColors.volt : p.card,
      foregroundColor: accent ? AppColors.darkScaffold : p.textPrimary,
      onPressed: onTap,
      child: Icon(icon),
    );
  }

  Widget _tabBtn(String label, int idx, VoltPalette p) {
    final active = _sheetTab == idx;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _sheetTab = idx),
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? p.accentFill : p.elevated,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: active ? p.accentFill : p.border),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: active ? p.onAccentFill : p.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
