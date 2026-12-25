import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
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
  int _sheetTab = 0;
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
                    width: 36,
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
                    _styleOption('Standard', MapTileStyle.light, setModalState),
                    const SizedBox(width: 8),
                    _styleOption('Dark', MapTileStyle.dark, setModalState),
                    const SizedBox(width: 8),
                    _styleOption('Topo', MapTileStyle.topo, setModalState),
                  ],
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Global Heatmap', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('Popular running & cycling corridors'),
                  value: _showGlobalHeatmap,
                  activeThumbColor: p.accent,
                  onChanged: (v) {
                    setModalState(() => _showGlobalHeatmap = v);
                    setState(() => _showGlobalHeatmap = v);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Personal Heatmap', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('All your recorded VoltRun tracks'),
                  value: _showPersonalHeatmap,
                  activeThumbColor: p.accent,
                  onChanged: (v) {
                    setModalState(() => _showPersonalHeatmap = v);
                    setState(() => _showPersonalHeatmap = v);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Segments Overlay', style: TextStyle(fontWeight: FontWeight.w600)),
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
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? p.accentFill : p.elevated,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: active ? p.accentFill : p.border),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w700,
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
              initialZoomOverride: 13.5,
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

          // Clean floating Strava search pill & sport chips
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                  child: Material(
                    color: p.card,
                    elevation: 2,
                    shadowColor: Colors.black.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                    child: TextField(
                      onChanged: (v) => setState(() => _search = v),
                      decoration: const InputDecoration(
                        hintText: 'Search location or routes',
                        prefixIcon: Icon(Icons.search_rounded),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        contentPadding: EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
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

          // Floating Strava circular map buttons
          Positioned(
            right: 14,
            top: 152,
            child: Column(
              children: [
                _floatCircle(Icons.layers_outlined, 'Layers', _openLayersSheet, p),
                const SizedBox(height: 10),
                _floatCircle(
                  Icons.my_location_rounded,
                  'Center',
                  () => _mapCtrl.move(const LatLng(-6.2186, 106.8050), 14.0),
                  p,
                ),
                const SizedBox(height: 10),
                _floatCircle(
                  Icons.add_rounded,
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

          // Flat Strava draggable bottom sheet
          DraggableScrollableSheet(
            initialChildSize: 0.36,
            minChildSize: 0.16,
            maxChildSize: 0.85,
            builder: (_, scrollCtrl) => Container(
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: p.isDark ? 0.5 : 0.12),
                    blurRadius: 16,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.fromLTRB(0, 10, 0, 24),
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: p.border,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        _tabBtn('Routes', 0, p),
                        _tabBtn('Segments', 1, p),
                        _tabBtn('Saved', 2, p),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: p.border),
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
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      decoration: BoxDecoration(
        color: p.card,
        border: Border(bottom: BorderSide(color: p.border, width: 0.75)),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: p.elevated,
              borderRadius: BorderRadius.circular(8),
            ),
            child: CustomPaint(
              painter: MiniRoutePainter(
                points: r.points,
                color: p.accent,
                strokeWidth: 2.4,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                const SizedBox(height: 2),
                Text(
                  '${Formatters.distance(r.distanceM, state.units, decimals: 1)} · +${Formatters.elevation(r.elevationGainM, state.units)} · ${r.difficulty}',
                  style: TextStyle(fontSize: 12, color: p.textSecondary),
                ),
                const SizedBox(height: 2),
                Text(
                  'Est ${Formatters.durationCompact(r.estimatedTimeSec)} · ${r.surfacePavedPct}% paved',
                  style: TextStyle(fontSize: 11.5, color: p.textTertiary),
                ),
              ],
            ),
          ),
          Column(
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  r.isStarred ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                  color: r.isStarred ? p.accent : p.textTertiary,
                ),
                onPressed: () => state.toggleRouteStar(r.id),
              ),
              InkWell(
                onTap: () => widget.onStartRouteRun(r),
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: p.accentFill,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Use',
                    style: TextStyle(
                      color: p.onAccentFill,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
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
    return Material(
      color: p.card,
      child: Container(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: p.border, width: 0.75)),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          leading: const Icon(Icons.flag_outlined, color: AppColors.gold, size: 22),
          title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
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
      child: Material(
        color: active ? p.accentFill : p.card,
        elevation: 1.5,
        shadowColor: Colors.black.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () => setState(() => _sportFilter = type),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: active ? p.onAccentFill : p.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _floatCircle(
    IconData icon,
    String tooltip,
    VoidCallback onTap,
    VoltPalette p, {
    bool accent = false,
  }) {
    return Material(
      color: accent ? p.accentFill : p.card,
      elevation: 2.5,
      shadowColor: Colors.black.withValues(alpha: 0.16),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(
              icon,
              color: accent ? p.onAccentFill : p.textPrimary,
              size: 22,
            ),
          ),
        ),
      ),
    );
  }

  Widget _tabBtn(String label, int idx, VoltPalette p) {
    final active = _sheetTab == idx;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _sheetTab = idx),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: active ? p.accent : Colors.transparent,
                width: 2.2,
              ),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: active ? FontWeight.w800 : FontWeight.w600,
              color: active ? p.textPrimary : p.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
