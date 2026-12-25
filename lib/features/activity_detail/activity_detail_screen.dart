import 'dart:convert';
import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/models/activity.dart';
import '../../core/models/app_settings.dart';
import '../../core/providers/kaden_providers.dart';
import '../../core/services/analytics_engine.dart';
import '../../core/services/formatters.dart';
import '../../core/services/gpx_service.dart';
import '../../core/services/gps_filter.dart';
import '../../core/theme/kaden_colors.dart';
import '../../core/theme/kaden_theme.dart';
import '../../core/theme/kaden_typography.dart';
import '../../core/widgets/kaden_map_view.dart';
import '../../core/widgets/share_card_widget.dart';
import '../../core/widgets/split_bar_row.dart';
import '../../core/widgets/stat_block.dart';

class ActivityDetailScreen extends ConsumerWidget {
  final String activityId;

  const ActivityDetailScreen({super.key, required this.activityId});

  Future<void> _exportGpx(BuildContext context, Activity act) async {
    try {
      final xml = GpxService.exportActivityGpx(act);
      await SharePlus.instance.share(
        ShareParams(
          text: act.title,
          files: [
            XFile.fromData(
              utf8.encode(xml),
              mimeType: 'application/gpx+xml',
              name: '${act.id}.gpx',
            ),
          ],
        ),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Activity act,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete activity?'),
        content: Text('Remove "${act.title}" from your local Kaden database?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: KadenColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(activitiesProvider.notifier).delete(act.id);
      if (context.mounted) Navigator.of(context).pop();
    }
  }

  void _openShareSheet(BuildContext context, Activity act, DistanceUnit unit) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ShareCardSheet(activity: act, unit: unit),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = KadenPalette.of(context);
    final acts = ref.watch(activitiesProvider);
    final shoes = ref.watch(shoesProvider);
    final unit = ref.watch(settingsProvider).unit;

    final matches = acts.where((a) => a.id == activityId).toList();
    if (matches.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Activity')),
        body: Center(
          child: Text(
            'Activity not found.',
            style: KadenTypography.bodyMuted(p.textSecondary),
          ),
        ),
      );
    }

    final act = matches.first;
    final shoeLabel = act.shoeId == null
        ? null
        : shoes
            .where((s) => s.id == act.shoeId)
            .map((s) => '${s.brand} ${s.name}'.trim())
            .firstOrNull;
    final paceSegments = AnalyticsEngine.computePaceColorSegments(act.trackPoints);

    return Scaffold(
      backgroundColor: p.scaffold,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: SizedBox(
              height: 276,
              width: double.infinity,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: KadenMapView(
                      paceSegments: paceSegments,
                      primaryRoute:
                          paceSegments.isEmpty ? act.trackPoints : const [],
                      interactive: true,
                      showEndpoints: true,
                      fitPadding: const EdgeInsets.fromLTRB(30, 68, 30, 26),
                    ),
                  ),
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          _floatingIcon(
                            icon: Icons.arrow_back_rounded,
                            tooltip: 'Back',
                            onTap: () => Navigator.of(context).pop(),
                            p: p,
                          ),
                          const Spacer(),
                          Material(
                            color: p.surface.withValues(alpha: 0.94),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999),
                              side: BorderSide(color: p.border, width: 1),
                            ),
                            child: InkWell(
                              key: const Key('open_share_card_button'),
                              borderRadius: BorderRadius.circular(999),
                              onTap: () => _openShareSheet(context, act, unit),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.share_rounded,
                                      size: 16,
                                      color: KadenColors.primaryOrange,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Share Card',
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
                          const SizedBox(width: 8),
                          Material(
                            color: p.surface.withValues(alpha: 0.94),
                            shape: CircleBorder(
                              side: BorderSide(color: p.border, width: 1),
                            ),
                            child: PopupMenuButton<String>(
                              icon: Icon(
                                Icons.more_vert_rounded,
                                size: 19,
                                color: p.textPrimary,
                              ),
                              onSelected: (v) {
                                if (v == 'gpx') _exportGpx(context, act);
                                if (v == 'delete') {
                                  _confirmDelete(context, ref, act);
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'gpx',
                                  child: Text('Export .gpx'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Delete run'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              KadenSpacing.screenH,
              14,
              KadenSpacing.screenH,
              28,
            ),
            sliver: SliverList.list(
              children: [
                // Header
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        act.title,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                    if (act.hasPr)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: KadenColors.primaryOrange,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'PR',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${act.type.label} · ${KadenFormatters.dateTime(act.startedAt)}'
                  '${shoeLabel != null ? ' · $shoeLabel' : ''}',
                  style: KadenTypography.bodyMuted(p.textSecondary),
                ),
                if (act.notes.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(act.notes, style: KadenTypography.body(p.textPrimary)),
                ],
                const SizedBox(height: 16),
                // 3x2 Telemetry grid
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: KadenSpacing.flatCard(p),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: StatBlock(
                              value: KadenFormatters.distanceValue(
                                act.distanceM,
                                unit,
                              ),
                              unit: unit.shortLabel,
                              label: 'Distance',
                              size: StatBlockSize.card,
                            ),
                          ),
                          Expanded(
                            child: StatBlock(
                              value: KadenFormatters.duration(act.movingTimeSec),
                              label: 'Moving Time',
                              size: StatBlockSize.card,
                            ),
                          ),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Divider(height: 1),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: StatBlock(
                              value: KadenFormatters.pace(
                                act.avgPaceSecPerKm,
                                unit,
                              ),
                              unit: '/${unit.shortLabel}',
                              label: 'Avg Pace',
                              size: StatBlockSize.card,
                            ),
                          ),
                          Expanded(
                            child: StatBlock(
                              value: KadenFormatters.pace(
                                act.gapSecPerKm,
                                unit,
                              ),
                              unit: '/${unit.shortLabel}',
                              label: 'GAP',
                              size: StatBlockSize.card,
                              valueColor: KadenColors.primaryOrange,
                            ),
                          ),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Divider(height: 1),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: StatBlock(
                              value: KadenFormatters.elevation(
                                act.elevationGainM,
                                unit,
                                signed: true,
                              ),
                              label: 'Elev Gain',
                              size: StatBlockSize.card,
                            ),
                          ),
                          Expanded(
                            child: StatBlock(
                              value: act.maxPaceSecPerKm > 0
                                  ? KadenFormatters.pace(
                                      act.maxPaceSecPerKm,
                                      unit,
                                    )
                                  : '${act.estimatedCalories}',
                              unit: act.maxPaceSecPerKm > 0
                                  ? '/${unit.shortLabel}'
                                  : 'kcal',
                              label: act.maxPaceSecPerKm > 0
                                  ? 'Max Pace'
                                  : 'Est. Calories',
                              size: StatBlockSize.card,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Per-Km Splits
                if (act.splits.isNotEmpty) ...[
                  const SizedBox(height: KadenSpacing.sectionGap),
                  _buildSplitsCard(p, act, unit),
                ],
                // Interactive fl_chart Elevation & Pace profiles
                if (act.trackPoints.length >= 3) ...[
                  const SizedBox(height: KadenSpacing.sectionGap),
                  _buildElevationChartCard(p, act, unit),
                  const SizedBox(height: KadenSpacing.sectionGap),
                  _buildPaceChartCard(p, act, unit),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _floatingIcon({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    required KadenPalette p,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: p.surface.withValues(alpha: 0.94),
        shape: CircleBorder(side: BorderSide(color: p.border, width: 1)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(icon, size: 19, color: p.textPrimary),
          ),
        ),
      ),
    );
  }

  Widget _buildSplitsCard(KadenPalette p, Activity act, DistanceUnit unit) {
    final validPaces =
        act.splits.map((s) => s.paceSecPerKm).where((v) => v > 0).toList();
    final fastest = validPaces.isEmpty ? 300.0 : validPaces.reduce(math.min);
    final slowest = validPaces.isEmpty ? 360.0 : validPaces.reduce(math.max);
    final span = math.max(slowest - fastest, 10.0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: KadenSpacing.flatCard(p),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Splits', style: KadenTypography.sectionTitle(p.textPrimary)),
              const Spacer(),
              Text(
                '${act.splits.length} · ${unit.shortLabel.toUpperCase()}',
                style: KadenTypography.statLabel(p.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              SizedBox(
                width: 34,
                child: Text('KM', style: KadenTypography.statLabel()),
              ),
              SizedBox(
                width: 50,
                child: Text('PACE', style: KadenTypography.statLabel()),
              ),
              const Expanded(child: SizedBox()),
              SizedBox(
                width: 48,
                child: Text(
                  'ELEV',
                  textAlign: TextAlign.right,
                  style: KadenTypography.statLabel(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Divider(height: 1),
          const SizedBox(height: 4),
          for (final s in act.splits)
            SplitBarRow(
              split: s,
              unit: unit,
              isFastest: (s.paceSecPerKm - fastest).abs() < 0.5 && !s.isPartial,
              barFraction:
                  1.0 - ((s.paceSecPerKm - fastest) / (span * 1.4)).clamp(0.0, 0.72),
            ),
        ],
      ),
    );
  }

  Widget _buildElevationChartCard(
    KadenPalette p,
    Activity act,
    DistanceUnit unit,
  ) {
    final spots = _buildElevationSpots(act.trackPoints, unit);
    final ys = spots.map((s) => s.y).toList();
    final minY = ys.reduce(math.min) - 4;
    final maxY = math.max(ys.reduce(math.max) + 4, minY + 10);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: KadenSpacing.flatCard(p),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Elevation Profile',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: KadenTypography.sectionTitle(p.textPrimary),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                KadenFormatters.elevation(act.elevationGainM, unit, signed: true),
                style: KadenTypography.compactStat(KadenColors.secondaryCoral),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 165,
            child: LineChart(
              LineChartData(
                minY: minY,
                maxY: maxY,
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 38,
                      getTitlesWidget: (v, meta) {
                        if (v == meta.min || v == meta.max) {
                          return const SizedBox.shrink();
                        }
                        return Text(
                          '${v.round()}',
                          style: KadenTypography.tabular(
                            TextStyle(fontSize: 10, color: p.textSecondary),
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 22,
                      getTitlesWidget: (v, meta) {
                        if (v == meta.min) return const SizedBox.shrink();
                        return Text(
                          '${v.toStringAsFixed(1)} ${unit.shortLabel}',
                          style: KadenTypography.tabular(
                            TextStyle(fontSize: 10, color: p.textSecondary),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => KadenColors.darkSurfaceElevated,
                    getTooltipItems: (items) => items
                        .map(
                          (it) => LineTooltipItem(
                            '${it.y.round()} ${unit == DistanceUnit.mi ? 'ft' : 'm'}\n${it.x.toStringAsFixed(2)} ${unit.shortLabel}',
                            KadenTypography.tabular(
                              const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    curveSmoothness: 0.25,
                    color: KadenColors.secondaryCoral,
                    barWidth: 2.2,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          KadenColors.secondaryCoral.withValues(alpha: 0.34),
                          KadenColors.secondaryCoral.withValues(alpha: 0.02),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaceChartCard(
    KadenPalette p,
    Activity act,
    DistanceUnit unit,
  ) {
    final spots = _buildPaceSpots(act.trackPoints, unit);
    if (spots.length < 2) return const SizedBox.shrink();
    final ys = spots.map((s) => s.y).toList();
    final minY = ys.reduce(math.min) - 10;
    final maxY = math.max(ys.reduce(math.max) + 10, minY + 30);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: KadenSpacing.flatCard(p),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Pace Curve',
                style: KadenTypography.sectionTitle(p.textPrimary),
              ),
              const Spacer(),
              Text(
                'Faster ↑',
                style: KadenTypography.statLabel(KadenColors.primaryOrange),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 165,
            child: LineChart(
              LineChartData(
                minY: minY,
                maxY: maxY,
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 42,
                      getTitlesWidget: (v, meta) {
                        if (v == meta.min || v == meta.max) {
                          return const SizedBox.shrink();
                        }
                        // Un-invert y value back to seconds/km
                        final sec = maxY + minY - v;
                        return Text(
                          KadenFormatters.pace(sec, unit),
                          style: KadenTypography.tabular(
                            TextStyle(fontSize: 10, color: p.textSecondary),
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 22,
                      getTitlesWidget: (v, meta) {
                        if (v == meta.min) return const SizedBox.shrink();
                        return Text(
                          '${v.toStringAsFixed(1)} ${unit.shortLabel}',
                          style: KadenTypography.tabular(
                            TextStyle(fontSize: 10, color: p.textSecondary),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => KadenColors.darkSurfaceElevated,
                    getTooltipItems: (items) => items.map((it) {
                      final sec = maxY + minY - it.y;
                      return LineTooltipItem(
                        '${KadenFormatters.pace(sec, unit, withUnit: true)}\n${it.x.toStringAsFixed(2)} ${unit.shortLabel}',
                        KadenTypography.tabular(
                          const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots
                        .map((s) => FlSpot(s.x, maxY + minY - s.y))
                        .toList(),
                    isCurved: true,
                    curveSmoothness: 0.3,
                    color: KadenColors.primaryOrange,
                    barWidth: 2.4,
                    dotData: const FlDotData(show: false),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<FlSpot> _buildElevationSpots(List<TrackPoint> pts, DistanceUnit unit) {
    final spots = <FlSpot>[];
    double cumDist = 0.0;
    final stride = math.max(1, pts.length ~/ 60);
    for (int i = 0; i < pts.length; i++) {
      if (i > 0) {
        cumDist += GpsFilter.haversineMeters(
          pts[i - 1].lat,
          pts[i - 1].lng,
          pts[i].lat,
          pts[i].lng,
        );
      }
      if (i % stride == 0 || i == pts.length - 1) {
        final x = KadenFormatters.distanceInUnit(cumDist, unit);
        final y = unit == DistanceUnit.mi
            ? pts[i].elevationM * 3.28084
            : pts[i].elevationM;
        spots.add(FlSpot(x, y));
      }
    }
    return spots;
  }

  List<FlSpot> _buildPaceSpots(List<TrackPoint> pts, DistanceUnit unit) {
    final raw = <FlSpot>[];
    double cumDist = 0.0;
    for (int i = 1; i < pts.length; i++) {
      final d = GpsFilter.haversineMeters(
        pts[i - 1].lat,
        pts[i - 1].lng,
        pts[i].lat,
        pts[i].lng,
      );
      cumDist += d;
      final dt = math.max(1, pts[i].timestampSec - pts[i - 1].timestampSec);
      if (d < 2.0) continue;
      final pace = ((dt / d) * 1000.0).clamp(180.0, 660.0);
      raw.add(FlSpot(KadenFormatters.distanceInUnit(cumDist, unit), pace));
    }
    if (raw.length < 3) return raw;
    // Smooth spikes with 5-point moving average, downsample to <= 60 points
    final smoothed = <FlSpot>[];
    for (int i = 0; i < raw.length; i++) {
      final s = math.max(0, i - 2);
      final e = math.min(raw.length - 1, i + 2);
      double sum = 0;
      for (int j = s; j <= e; j++) {
        sum += raw[j].y;
      }
      smoothed.add(FlSpot(raw[i].x, sum / (e - s + 1)));
    }
    final stride = math.max(1, smoothed.length ~/ 50);
    return [
      for (int i = 0; i < smoothed.length; i++)
        if (i % stride == 0 || i == smoothed.length - 1) smoothed[i],
    ];
  }
}
