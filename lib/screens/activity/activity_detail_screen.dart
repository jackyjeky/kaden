import 'dart:async';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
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
import 'package:share_plus/share_plus.dart';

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
  int _flybyIdx = 0;
  int _speed = 2; // 1x, 2x, 5x, 10x
  Timer? _flybyTimer;
  int _zoneTab = 0; // 0: Heart Rate, 1: Pace

  @override
  void dispose() {
    _flybyTimer?.cancel();
    super.dispose();
  }

  void _toggleFlyby(int pointCount) {
    if (pointCount < 2) return;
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
            icon: const Icon(Icons.share_outlined),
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
          // Interactive Map + Color Mode + Flyby Replay
          if (hasRoute) ...[
            Stack(
              children: [
                RouteMapWidget(
                  points: a.routePoints,
                  colorMode: _colorMode,
                  interactive: true,
                  height: 270,
                  highlightIndex: activeHighlight,
                  flybyIndex: (_isPlaying || _flybyIdx > 0) ? _flybyIdx : null,
                  privacyZones: state.settings.privacyZones,
                  showPrivacyCircles: a.hideStartEnd,
                ),
                Positioned(
                  left: 12,
                  bottom: 12,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _mapModePill('Volt', PolylineColorMode.volt),
                        _mapModePill('Pace', PolylineColorMode.pace),
                        _mapModePill('HR', PolylineColorMode.heartRate),
                        _mapModePill('Elev', PolylineColorMode.elevation),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            // Flyby Playback Bar
            Container(
              color: p.card,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                children: [
                  IconButton.filled(
                    onPressed: () => _toggleFlyby(a.routePoints.length),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.volt,
                      foregroundColor: AppColors.darkScaffold,
                      minimumSize: const Size(38, 38),
                    ),
                    icon: Icon(_isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 3,
                        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                        activeTrackColor: AppColors.volt,
                        thumbColor: AppColors.volt,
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
                  InkWell(
                    onTap: () => setState(() {
                      _speed = switch (_speed) { 1 => 2, 2 => 5, 5 => 10, _ => 1 };
                    }),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: p.elevated,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: p.border),
                      ),
                      child: Text(
                        '${_speed}x',
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'FLYBY',
                    style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, letterSpacing: 0.7),
                  ),
                ],
              ),
            ),
          ],

          // Header & Kudos bar
          Container(
            color: p.card,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AthleteAvatar(
                      initials: a.athleteInitials,
                      colorHex: a.athleteAvatarColorHex,
                      size: 40,
                      showProRing: a.athleteIsPro,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a.athleteName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                          Text(
                            '${Formatters.relativeDate(a.startedAt)} · ${a.location}',
                            style: TextStyle(fontSize: 12, color: p.textTertiary),
                          ),
                        ],
                      ),
                    ),
                    const VoltRunProBadge(compact: true, label: 'PRO DATA'),
                  ],
                ),
                const SizedBox(height: 12),
                Text(a.title, style: Theme.of(context).textTheme.headlineMedium),
                if (a.description.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(a.description, style: TextStyle(color: p.textSecondary, height: 1.4)),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    KudosButton(
                      liked: a.likedByMe,
                      count: a.kudosCount,
                      onTap: () => state.toggleKudos(a.id),
                    ),
                    const SizedBox(width: 8),
                    TextButton.icon(
                      onPressed: () => showCommentsSheet(context, a.id),
                      icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                      label: Text('${a.comments.length}'),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Pro Metrics Grid
          Container(
            color: p.card,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Performance Overview',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  childAspectRatio: 1.45,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  children: [
                    _gridStat('Distance', Formatters.distance(a.distanceM, state.units), p.accent),
                    _gridStat('Moving Time', Formatters.duration(a.movingTimeSec), p.textPrimary),
                    _gridStat('Avg Pace', Formatters.pace(a.avgPaceSecPerKm, state.units, withUnit: false), p.textPrimary),
                    _gridStat('GAP (Pro)', Formatters.pace(a.gapSecPerKm, state.units, withUnit: false), AppColors.cyan),
                    _gridStat('Elev Gain', '+${Formatters.elevation(a.elevationGainM, state.units)}', AppColors.emerald),
                    _gridStat('Relative Effort', '${a.relativeEffort}', AppColors.coral),
                    _gridStat('Avg HR', '${a.avgHr} bpm', AppColors.coral),
                    _gridStat('Max HR', '${a.maxHr} bpm', p.textPrimary),
                    _gridStat('Cadence', '${a.avgCadence} spm', p.textPrimary),
                    _gridStat('Stride', '${a.avgStrideMeters.toStringAsFixed(2)} m', p.textPrimary),
                    _gridStat('Calories', '${a.calories} kcal', AppColors.gold),
                    _gridStat('Exertion', '${a.perceivedExertion}/10', p.accent),
                  ],
                ),
                if (gear != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: p.elevated,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: p.border),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.directions_run_rounded, color: p.accent, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${gear.brand} ${gear.model} · ${gear.nickname}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${gear.currentKm.toStringAsFixed(0)} / ${gear.maxKm.round()} km',
                          style: TextStyle(fontSize: 12, color: p.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          if (hasRoute) ...[
            const SizedBox(height: 10),
            Container(
              color: p.card,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Text('Interactive Analysis',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      SizedBox(width: 8),
                      VoltRunProBadge(compact: true, label: 'SYNCED'),
                    ],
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

          // Splits Horizontal Bar Table
          if (a.splits.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              color: p.card,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Kilometer Splits',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  _buildSplitsTable(a.splits, state.units, p),
                ],
              ),
            ),
          ],

          // 5-Zone HR & Pace Distribution
          const SizedBox(height: 10),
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
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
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

          // Matched Segments
          if (a.matchedSegmentIds.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              color: p.card,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Segments (${a.matchedSegmentIds.length})',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  for (final sid in a.matchedSegmentIds)
                    if (state.getSegmentById(sid) case final seg?)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.gold.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.flag_rounded, color: AppColors.gold, size: 18),
                        ),
                        title: Text(seg.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                          '${Formatters.distance(seg.distanceM, state.units)} · ${seg.avgGradePct}% · Rank #${seg.myRank ?? '-'}',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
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

          // Matched Runs comparison
          if (matchedRuns.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              color: p.card,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Text('Matched Runs',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      SizedBox(width: 8),
                      VoltRunProBadge(compact: true, label: 'TREND'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (final mr in [...matchedRuns, a])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Icon(
                            mr.id == a.id ? Icons.bolt_rounded : Icons.history_rounded,
                            size: 16,
                            color: mr.id == a.id ? p.accent : p.textTertiary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              mr.id == a.id ? '${mr.title} (This Run)' : mr.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: mr.id == a.id ? FontWeight.w800 : FontWeight.w500,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          Text(
                            Formatters.pace(mr.avgPaceSecPerKm, state.units),
                            style: AppTheme.tabular(
                              TextStyle(
                                fontWeight: FontWeight.w800,
                                color: mr.id == a.id ? p.accent : p.textSecondary,
                                fontSize: 13,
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

  Widget _mapModePill(String label, PolylineColorMode mode) {
    final active = _colorMode == mode;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        onTap: () => setState(() => _colorMode = mode),
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: active ? AppColors.volt : Colors.black.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: active ? AppColors.volt : Colors.white.withValues(alpha: 0.2),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? AppColors.darkScaffold : Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }

  Widget _gridStat(String label, String value, Color color) {
    final p = VoltPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: p.elevated,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10, color: p.textTertiary, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.tabular(
              TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: color),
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
                  width: 28,
                  child: Text(
                    '${s.kmIndex}',
                    style: AppTheme.tabular(
                      TextStyle(fontWeight: FontWeight.w700, color: p.textSecondary, fontSize: 12.5),
                    ),
                  ),
                ),
                SizedBox(
                  width: 56,
                  child: Text(
                    Formatters.pace(s.paceSecPerKm, units, withUnit: false),
                    style: AppTheme.tabular(
                      TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: p.textPrimary),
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
                          height: 14,
                          width: barW,
                          decoration: BoxDecoration(
                            color: s.paceSecPerKm == minPace
                                ? AppColors.volt
                                : p.accent.withValues(alpha: 0.45 + fastNorm * 0.35),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 44,
                  child: Text(
                    '${s.elevationDeltaM >= 0 ? '+' : ''}${s.elevationDeltaM.round()}m',
                    textAlign: TextAlign.right,
                    style: AppTheme.tabular(TextStyle(fontSize: 11.5, color: p.textSecondary)),
                  ),
                ),
                SizedBox(
                  width: 40,
                  child: Text(
                    s.avgHr > 0 ? '${s.avgHr}' : '-',
                    textAlign: TextAlign.right,
                    style: AppTheme.tabular(
                      const TextStyle(fontSize: 11.5, color: AppColors.coral, fontWeight: FontWeight.w700),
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
          color: active ? p.accentFill : p.elevated,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? p.accentFill : p.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: active ? p.onAccentFill : p.textSecondary,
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
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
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
                  TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: color),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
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
