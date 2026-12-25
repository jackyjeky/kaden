import 'dart:async';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import '../../models/activity.dart';
import '../../models/analytics.dart';
import '../../services/analytics_engine.dart';
import '../../services/formatters.dart';
import '../../services/gpx_tcx_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../widgets/comments_sheet.dart';
import '../../widgets/kudos_button.dart';
import '../../widgets/route_map_widget.dart';
import '../../widgets/share_card_sheet.dart';
import '../../widgets/synced_activity_chart.dart';
import '../../widgets/voltrun_logo.dart';
import '../maps/segment_detail_screen.dart';
import 'manual_activity_screen.dart';

class ActivityDetailScreen extends StatefulWidget {
  final String activityId;
  const ActivityDetailScreen({super.key, required this.activityId});

  @override
  State<ActivityDetailScreen> createState() => _ActivityDetailScreenState();
}

class _ActivityDetailScreenState extends State<ActivityDetailScreen> {
  PolylineColorMode _colorMode = PolylineColorMode.volt;
  int? _scrubIdx;
  bool _isPlaying = false;
  bool _showFlybyBar = false;
  int _flybyIdx = 0;
  int _speed = 2;
  Timer? _flybyTimer;
  int _zoneTab = 0; // 0: Heart Rate, 1: Pace

  @override
  void dispose() {
    _flybyTimer?.cancel();
    super.dispose();
  }

  void _toggleFlyby(int pointCount) {
    if (pointCount < 2) return;
    setState(() => _showFlybyBar = true);
    if (_isPlaying) {
      _flybyTimer?.cancel();
      setState(() => _isPlaying = false);
      return;
    }
    if (_flybyIdx >= pointCount - 1) _flybyIdx = 0;
    setState(() => _isPlaying = true);
    _flybyTimer = Timer.periodic(const Duration(milliseconds: 90), (_) {
      if (!mounted) return;
      setState(() {
        _flybyIdx += _speed;
        if (_flybyIdx >= pointCount - 1) {
          _flybyIdx = pointCount - 1;
          _isPlaying = false;
          _flybyTimer?.cancel();
        }
      });
    });
  }

  void _cycleColorMode() {
    final modes = PolylineColorMode.values;
    final next = modes[(modes.indexOf(_colorMode) + 1) % modes.length];
    setState(() => _colorMode = next);
  }

  String _colorModeLabel(PolylineColorMode m) => switch (m) {
        PolylineColorMode.volt => 'Route',
        PolylineColorMode.pace => 'Pace',
        PolylineColorMode.heartRate => 'HR',
        PolylineColorMode.elevation => 'Elev',
      };

  @override
  Widget build(BuildContext context) {
    final state = VoltRunScope.of(context);
    final p = VoltPalette.of(context);
    final a = state.getActivityById(widget.activityId);

    if (a == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Activity')),
        body: const Center(child: Text('Activity not found.')),
      );
    }

    final hrZones = AnalyticsEngine.computeHrZones(
      a,
      maxHr: state.settings.maxHr,
    );
    final paceZones = AnalyticsEngine.computePaceZones(
      a,
      thresholdPaceSecPerKm: state.settings.thresholdPaceSecPerKm,
    );
    final matchedRuns = AnalyticsEngine.findMatchedRuns(a, state.ownActivities);
    final gear = state.getGearById(a.gearId);
    final hasRoute = a.routePoints.length >= 2;
    final activeHighlight = _scrubIdx ?? (_isPlaying ? _flybyIdx : null);

    return Scaffold(
      appBar: AppBar(
        title: Text(a.sportType.label),
        actions: [
          if (a.isOwnActivity)
            IconButton(
              tooltip: 'Edit',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => ManualActivityScreen(editingActivity: a),
                ),
              ),
            ),
          IconButton(
            tooltip: 'Share',
            icon: const Icon(Icons.ios_share_rounded),
            onPressed: () => showShareCardSheet(context, a, state.units),
          ),
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'gpx') {
                final gpx = GpxTcxService.exportActivityGpx(a);
                await SharePlus.instance.share(
                  ShareParams(text: gpx, subject: '${a.title}.gpx'),
                );
              } else if (v == 'delete') {
                await state.deleteActivity(a.id);
                if (context.mounted) Navigator.pop(context);
              }
            },
            itemBuilder: (_) => [
              if (hasRoute)
                const PopupMenuItem(value: 'gpx', child: Text('Export GPX')),
              if (a.isOwnActivity)
                const PopupMenuItem(
                  value: 'delete',
                  child: Text('Delete', style: TextStyle(color: AppColors.coral)),
                ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 36),
        children: [
          // Header block
          Container(
            color: p.card,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AthleteAvatar(
                      initials: a.athleteInitials,
                      colorHex: a.athleteAvatarColorHex,
                      size: 40,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a.athleteName,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                          Text(
                            '${Formatters.relativeDate(a.startedAt)} · ${a.location}',
                            style: TextStyle(fontSize: 12, color: p.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    const VoltRunProBadge(compact: true, label: 'PRO'),
                  ],
                ),
                const SizedBox(height: 12),
                Text(a.title, style: Theme.of(context).textTheme.headlineMedium),
                if (a.description.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    a.description,
                    style: TextStyle(color: p.textPrimary.withValues(alpha: 0.85), height: 1.4, fontSize: 14.5),
                  ),
                ],
              ],
            ),
          ),

          // Full-bleed Map with subtle floating Flyby & Color Mode pills
          if (hasRoute) ...[
            Stack(
              children: [
                RouteMapWidget(
                  points: a.routePoints,
                  colorMode: _colorMode,
                  interactive: true,
                  height: 265,
                  highlightIndex: activeHighlight,
                  flybyIndex: (_isPlaying || _flybyIdx > 0) ? _flybyIdx : null,
                  privacyZones: state.settings.privacyZones,
                  showPrivacyCircles: a.hideStartEnd,
                ),
                Positioned(
                  left: 12,
                  bottom: 12,
                  child: Material(
                    color: p.card,
                    elevation: 2,
                    borderRadius: BorderRadius.circular(999),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => _toggleFlyby(a.routePoints.length),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                              size: 16,
                              color: p.accent,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _isPlaying ? 'Pause' : 'Flyby',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: Material(
                    color: p.card,
                    elevation: 2,
                    borderRadius: BorderRadius.circular(999),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: _cycleColorMode,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.palette_outlined, size: 15, color: p.accent),
                            const SizedBox(width: 5),
                            Text(
                              _colorModeLabel(_colorMode),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (_showFlybyBar)
              Container(
                color: p.card,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Row(
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: Icon(_isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded, color: p.accent),
                      onPressed: () => _toggleFlyby(a.routePoints.length),
                    ),
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 3,
                          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                          activeTrackColor: p.accent,
                          thumbColor: p.accent,
                        ),
                        child: Slider(
                          value: _flybyIdx.toDouble().clamp(0, (a.routePoints.length - 1).toDouble()),
                          max: math.max(1, a.routePoints.length - 1).toDouble(),
                          onChanged: (v) => setState(() {
                            _flybyIdx = v.round();
                            _scrubIdx = _flybyIdx;
                          }),
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        _speed = switch (_speed) { 1 => 2, 2 => 5, 5 => 10, _ => 1 };
                      }),
                      child: Text('${_speed}x', style: TextStyle(color: p.accent, fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
          ],

          // Kudos + Comments bar
          Container(
            color: p.card,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: [
                KudosButton(
                  liked: a.likedByMe,
                  count: a.kudosCount,
                  onTap: () => state.toggleKudos(a.id),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: () => showCommentsSheet(context, a.id),
                  icon: Icon(Icons.chat_bubble_outline_rounded, size: 18, color: p.textSecondary),
                  label: Text('${a.comments.length}', style: TextStyle(color: p.textSecondary)),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Authentic Strava 2-column hairline Performance Overview Table
          Container(
            color: p.card,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Performance Overview',
                  style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                _pairRow('Distance', Formatters.distance(a.distanceM, state.units), 'Moving Time', Formatters.duration(a.movingTimeSec), p),
                _pairRow('Avg Pace', Formatters.pace(a.avgPaceSecPerKm, state.units), 'GAP', Formatters.pace(a.gapSecPerKm, state.units), p),
                _pairRow('Elevation Gain', '+${Formatters.elevation(a.elevationGainM, state.units)}', 'Relative Effort', '${a.relativeEffort}', p),
                _pairRow('Avg Heart Rate', '${a.avgHr} bpm', 'Max Heart Rate', '${a.maxHr} bpm', p),
                _pairRow('Cadence', '${a.avgCadence} spm', 'Calories', '${a.calories} kcal', p),
                if (gear != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        Icon(Icons.directions_run_rounded, color: p.textSecondary, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${gear.brand} ${gear.model} · ${gear.nickname}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${gear.currentKm.toStringAsFixed(0)} / ${gear.maxKm.round()} km',
                          style: TextStyle(fontSize: 12.5, color: p.textSecondary),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          if (hasRoute) ...[
            const SizedBox(height: 8),
            Container(
              color: p.card,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Interactive Analysis',
                    style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  SyncedActivityChart(
                    activity: a,
                    units: state.units,
                    activeIndex: _scrubIdx,
                    onScrubIndexChanged: (idx) => setState(() {
                      _scrubIdx = idx;
                      if (idx != null) _flybyIdx = idx;
                    }),
                  ),
                ],
              ),
            ),
          ],

          if (a.splits.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              color: p.card,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Splits',
                      style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  _buildSplitsTable(a.splits, state.units, p),
                ],
              ),
            ),
          ],

          const SizedBox(height: 8),
          Container(
            color: p.card,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('Zone Analysis',
                          style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
                    ),
                    _zoneToggle('Heart Rate', 0),
                    const SizedBox(width: 6),
                    _zoneToggle('Pace', 1),
                  ],
                ),
                const SizedBox(height: 12),
                for (final b in (_zoneTab == 0 ? hrZones : paceZones))
                  _zoneBar(b, p),
              ],
            ),
          ),

          if (a.matchedSegmentIds.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              color: p.card,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Segments (${a.matchedSegmentIds.length})',
                      style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  for (final sid in a.matchedSegmentIds)
                    if (state.getSegmentById(sid) case final seg?)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.flag_outlined, color: AppColors.gold, size: 22),
                        title: Text(seg.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                          '${Formatters.distance(seg.distanceM, state.units)} · ${seg.avgGradePct}% · Rank #${seg.myRank ?? '-'}',
                        ),
                        trailing: Icon(Icons.chevron_right_rounded, color: p.textTertiary),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => SegmentDetailScreen(segmentId: seg.id),
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ],

          if (matchedRuns.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              color: p.card,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Matched Runs',
                      style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  for (final mr in [...matchedRuns, a])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              mr.id == a.id ? '${mr.title} (This Run)' : mr.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: mr.id == a.id ? FontWeight.w700 : FontWeight.w400,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                          Text(
                            Formatters.pace(mr.avgPaceSecPerKm, state.units),
                            style: AppTheme.tabular(
                              TextStyle(
                                fontWeight: FontWeight.w700,
                                color: mr.id == a.id ? p.accent : p.textSecondary,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _pairRow(
    String lLabel,
    String lVal,
    String rLabel,
    String rVal,
    VoltPalette p,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.border, width: 0.75)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(lLabel, style: TextStyle(fontSize: 12, color: p.textSecondary)),
                const SizedBox(height: 2),
                Text(
                  lVal,
                  style: AppTheme.tabular(
                    TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: p.textPrimary),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(rLabel, style: TextStyle(fontSize: 12, color: p.textSecondary)),
                const SizedBox(height: 2),
                Text(
                  rVal,
                  style: AppTheme.tabular(
                    TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: p.textPrimary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSplitsTable(List<ActivitySplit> splits, dynamic units, VoltPalette p) {
    final minPace = splits.map((s) => s.paceSecPerKm).reduce(math.min);
    final maxPace = math.max(splits.map((s) => s.paceSecPerKm).reduce(math.max), minPace + 25);

    return Column(
      children: [
        for (final s in splits)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                SizedBox(
                  width: 26,
                  child: Text(
                    '${s.kmIndex}',
                    style: AppTheme.tabular(
                      TextStyle(fontWeight: FontWeight.w600, color: p.textSecondary, fontSize: 12.5),
                    ),
                  ),
                ),
                SizedBox(
                  width: 52,
                  child: Text(
                    Formatters.pace(s.paceSecPerKm, units, withUnit: false),
                    style: AppTheme.tabular(
                      TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: p.textPrimary),
                    ),
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (_, c) {
                      final fastNorm = 1.0 - ((s.paceSecPerKm - minPace) / (maxPace - minPace)).clamp(0.0, 1.0);
                      final barW = math.max(24.0, c.maxWidth * (0.45 + fastNorm * 0.55));
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          height: 12,
                          width: barW,
                          decoration: BoxDecoration(
                            color: s.paceSecPerKm == minPace
                                ? p.accent
                                : p.accent.withValues(alpha: 0.45 + fastNorm * 0.35),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 42,
                  child: Text(
                    '${s.elevationDeltaM >= 0 ? '+' : ''}${s.elevationDeltaM.round()}m',
                    textAlign: TextAlign.right,
                    style: AppTheme.tabular(TextStyle(fontSize: 11.5, color: p.textSecondary)),
                  ),
                ),
                SizedBox(
                  width: 38,
                  child: Text(
                    s.avgHr > 0 ? '${s.avgHr}' : '-',
                    textAlign: TextAlign.right,
                    style: AppTheme.tabular(
                      TextStyle(fontSize: 11.5, color: p.textPrimary, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _zoneToggle(String label, int idx) {
    final p = VoltPalette.of(context);
    final active = _zoneTab == idx;
    return InkWell(
      onTap: () => setState(() => _zoneTab = idx),
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? p.accentSoft : p.elevated,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: active ? p.accentText : p.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _zoneBar(ZoneBucket b, VoltPalette p) {
    final color = AppColors.zoneColor(b.zone - 1);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                'Z${b.zone} ${b.label}',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  b.rangeLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: p.textTertiary),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${Formatters.duration(b.seconds)} (${(b.percentage * 100).round()}%)',
                style: AppTheme.tabular(
                  TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: p.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: b.percentage.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: p.elevated,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }
}
