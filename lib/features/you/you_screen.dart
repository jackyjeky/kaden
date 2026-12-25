import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/models/activity.dart';
import '../../core/models/analytics_models.dart';
import '../../core/models/app_settings.dart';
import '../../core/models/shoe.dart';
import '../../core/providers/kaden_providers.dart';
import '../../core/services/analytics_engine.dart';
import '../../core/services/formatters.dart';
import '../../core/theme/kaden_colors.dart';
import '../../core/theme/kaden_theme.dart';
import '../../core/theme/kaden_typography.dart';
import '../../core/widgets/stat_block.dart';
import 'settings_sheet.dart';

class YouScreen extends ConsumerStatefulWidget {
  const YouScreen({super.key});

  @override
  ConsumerState<YouScreen> createState() => _YouScreenState();
}

class _YouScreenState extends ConsumerState<YouScreen> {
  ProgressRange _range = ProgressRange.weekly;

  void _openSettings() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const SettingsSheet(),
    );
  }

  Future<void> _openAddShoeDialog() async {
    final nameCtrl = TextEditingController();
    final brandCtrl = TextEditingController();
    final maxCtrl = TextEditingController(text: '650');

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Running Shoe'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: brandCtrl,
              decoration: const InputDecoration(labelText: 'Brand'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Model Name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: maxCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Retirement Threshold (km)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (created == true && nameCtrl.text.trim().isNotEmpty) {
      final shoe = RunningShoe(
        id: 'shoe_${DateTime.now().microsecondsSinceEpoch}',
        brand: brandCtrl.text.trim(),
        name: nameCtrl.text.trim(),
        maxDistanceKm: double.tryParse(maxCtrl.text.trim()) ?? 650.0,
        createdAt: DateTime.now(),
      );
      await ref.read(shoesProvider.notifier).save(shoe);
    }
    nameCtrl.dispose();
    brandCtrl.dispose();
    maxCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = KadenPalette.of(context);
    final acts = ref.watch(activitiesProvider);
    final settings = ref.watch(settingsProvider);
    final prs = ref.watch(personalRecordsProvider);
    final shoeSummaries = ref.watch(shoeSummariesProvider);
    final fitness = ref.watch(fitnessFreshnessProvider);
    final buckets = AnalyticsEngine.computePeriodBuckets(acts, _range);

    final totalRangeKm =
        buckets.fold<double>(0.0, (sum, b) => sum + b.distanceKm);
    final totalRangeDisplay = settings.unit == DistanceUnit.mi
        ? totalRangeKm * 0.621371
        : totalRangeKm;

    return Scaffold(
      appBar: AppBar(
        title: const Text('You'),
        actions: [
          IconButton(
            key: const Key('settings_button'),
            tooltip: 'Settings',
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          KadenSpacing.screenH,
          14,
          KadenSpacing.screenH,
          28,
        ),
        children: [
          _buildProgressCard(p, buckets, totalRangeDisplay, settings.unit),
          const SizedBox(height: KadenSpacing.sectionGap),
          _buildCalendarCard(p, acts),
          const SizedBox(height: KadenSpacing.sectionGap),
          _buildPrCard(p, prs, settings.unit),
          const SizedBox(height: KadenSpacing.sectionGap),
          _buildFitnessCard(p, fitness),
          const SizedBox(height: KadenSpacing.sectionGap),
          _buildShoesCard(p, shoeSummaries, settings.unit),
        ],
      ),
    );
  }

  Widget _buildProgressCard(
    KadenPalette p,
    List<PeriodDistanceBucket> buckets,
    double totalDist,
    DistanceUnit unit,
  ) {
    final maxVal = buckets.isEmpty
        ? 10.0
        : math.max(
            buckets
                .map((b) =>
                    unit == DistanceUnit.mi ? b.distanceKm * 0.621371 : b.distanceKm)
                .reduce(math.max),
            5.0,
          );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: KadenSpacing.flatCard(p),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Progress', style: KadenTypography.sectionTitle(p.textPrimary)),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<ProgressRange>(
              segments: const [
                ButtonSegment(
                  value: ProgressRange.weekly,
                  label: Text('Weekly'),
                ),
                ButtonSegment(
                  value: ProgressRange.monthly,
                  label: Text('Monthly'),
                ),
                ButtonSegment(
                  value: ProgressRange.yearly,
                  label: Text('Yearly'),
                ),
              ],
              selected: {_range},
              onSelectionChanged: (sel) => setState(() => _range = sel.first),
            ),
          ),
          const SizedBox(height: 14),
          StatBlock(
            value: totalDist.toStringAsFixed(1),
            unit: unit.shortLabel,
            label: '${_range.label} Window Total',
            size: StatBlockSize.large,
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 155,
            child: BarChart(
              BarChartData(
                maxY: maxVal * 1.25,
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 22,
                      getTitlesWidget: (value, _) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= buckets.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            buckets[idx].label,
                            style: KadenTypography.tabular(
                              TextStyle(fontSize: 10, color: p.textSecondary),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => KadenColors.darkSurfaceElevated,
                    getTooltipItem: (group, _, rod, _) => BarTooltipItem(
                      '${rod.toY.toStringAsFixed(1)} ${unit.shortLabel}',
                      KadenTypography.tabular(
                        const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
                barGroups: List.generate(buckets.length, (i) {
                  final rawKm = buckets[i].distanceKm;
                  final y = unit == DistanceUnit.mi ? rawKm * 0.621371 : rawKm;
                  final isCurrent = i == buckets.length - 1;
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: y,
                        width: _range == ProgressRange.yearly ? 26 : 16,
                        color: isCurrent
                            ? KadenColors.primaryOrange
                            : KadenColors.secondaryCoral
                                .withValues(alpha: p.isDark ? 0.48 : 0.68),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(5),
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarCard(KadenPalette p, List<Activity> acts) {
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final leadingBlanks = monthStart.weekday - 1;
    final kmByDay = <int, double>{};
    for (final act in acts) {
      if (act.startedAt.year == now.year && act.startedAt.month == now.month) {
        kmByDay[act.startedAt.day] =
            (kmByDay[act.startedAt.day] ?? 0.0) + act.distanceM / 1000.0;
      }
    }
    const headers = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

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
                  'Training Calendar',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: KadenTypography.sectionTitle(p.textPrimary),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                DateFormat('MMM y').format(now),
                style: KadenTypography.bodyMuted(p.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final h in headers)
                Expanded(
                  child: Center(
                    child: Text(h, style: KadenTypography.statLabel()),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 4,
              childAspectRatio: 1.0,
            ),
            itemCount: leadingBlanks + daysInMonth,
            itemBuilder: (context, index) {
              if (index < leadingBlanks) return const SizedBox.shrink();
              final day = index - leadingBlanks + 1;
              final km = kmByDay[day] ?? 0.0;
              final active = km > 0;
              final isToday = day == now.day;
              final dotSize = active ? (8.0 + km.clamp(0.0, 20.0) * 0.25) : 0.0;

              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$day',
                    style: KadenTypography.tabular(
                      TextStyle(
                        fontSize: 10,
                        fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
                        color: isToday
                            ? KadenColors.primaryOrange
                            : p.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Container(
                    width: active ? dotSize : 4,
                    height: active ? dotSize : 4,
                    decoration: BoxDecoration(
                      color: active
                          ? KadenColors.primaryOrange
                          : p.border.withValues(alpha: 0.7),
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPrCard(
    KadenPalette p,
    List<PersonalRecord> prs,
    DistanceUnit unit,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: KadenSpacing.flatCard(p),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Personal Records',
            style: KadenTypography.sectionTitle(p.textPrimary),
          ),
          const SizedBox(height: 10),
          if (prs.isEmpty)
            Text(
              'Complete runs of 400m+ to unlock automatic PR detection.',
              style: KadenTypography.bodyMuted(p.textSecondary),
            )
          else
            Column(
              children: [
                for (int i = 0; i < prs.length; i++) ...[
                  if (i > 0) const Divider(height: 14),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: KadenColors.primaryOrange,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: const Text(
                          'PR',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          prs[i].label,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            KadenFormatters.duration(prs[i].timeSec),
                            style: KadenTypography.compactStat(p.textPrimary),
                          ),
                          Text(
                            KadenFormatters.pace(
                              prs[i].paceSecPerKm,
                              unit,
                              withUnit: true,
                            ),
                            style: KadenTypography.tabular(
                              TextStyle(fontSize: 11, color: p.textSecondary),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildFitnessCard(KadenPalette p, List<FitnessDayPoint> points) {
    final latest = points.isNotEmpty ? points.last : null;
    final ctlSpots = <FlSpot>[];
    final atlSpots = <FlSpot>[];
    final tsbSpots = <FlSpot>[];
    for (int i = 0; i < points.length; i++) {
      ctlSpots.add(FlSpot(i.toDouble(), points[i].ctl));
      atlSpots.add(FlSpot(i.toDouble(), points[i].atl));
      tsbSpots.add(FlSpot(i.toDouble(), points[i].tsb));
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: KadenSpacing.flatCard(p),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Fitness & Freshness',
            style: KadenTypography.sectionTitle(p.textPrimary),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: StatBlock(
                  value: (latest?.ctl ?? 0).round().toString(),
                  label: 'Fitness (CTL)',
                  size: StatBlockSize.card,
                  valueColor: KadenColors.primaryOrange,
                ),
              ),
              Expanded(
                child: StatBlock(
                  value: (latest?.atl ?? 0).round().toString(),
                  label: 'Fatigue (ATL)',
                  size: StatBlockSize.card,
                  valueColor: KadenColors.secondaryCoral,
                ),
              ),
              Expanded(
                child: StatBlock(
                  value: (latest?.tsb ?? 0).round().toString(),
                  label: 'Form (TSB)',
                  size: StatBlockSize.card,
                  valueColor: KadenColors.paceBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 145,
            child: LineChart(
              LineChartData(
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                titlesData: const FlTitlesData(
                  topTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: ctlSpots,
                    isCurved: true,
                    color: KadenColors.primaryOrange,
                    barWidth: 2.4,
                    dotData: const FlDotData(show: false),
                  ),
                  LineChartBarData(
                    spots: atlSpots,
                    isCurved: true,
                    color: KadenColors.secondaryCoral,
                    barWidth: 1.8,
                    dotData: const FlDotData(show: false),
                  ),
                  LineChartBarData(
                    spots: tsbSpots,
                    isCurved: true,
                    color: KadenColors.paceBlue,
                    barWidth: 1.8,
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

  Widget _buildShoesCard(
    KadenPalette p,
    List<ShoeUsageSummary> summaries,
    DistanceUnit unit,
  ) {
    final isMi = unit == DistanceUnit.mi;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: KadenSpacing.flatCard(p),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Running Shoes',
                style: KadenTypography.sectionTitle(p.textPrimary),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: _openAddShoeDialog,
                icon: const Icon(Icons.add_rounded, size: 17),
                label: const Text('Add'),
              ),
            ],
          ),
          if (summaries.isEmpty)
            Text(
              'Add shoes to track cumulative mileage and get retirement alerts.',
              style: KadenTypography.bodyMuted(p.textSecondary),
            )
          else
            Column(
              children: [
                for (int i = 0; i < summaries.length; i++) ...[
                  if (i > 0) const Divider(height: 18),
                  _shoeRow(p, summaries[i], isMi, unit),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _shoeRow(
    KadenPalette p,
    ShoeUsageSummary s,
    bool isMi,
    DistanceUnit unit,
  ) {
    final total = isMi ? s.totalKm * 0.621371 : s.totalKm;
    final limit = isMi ? s.shoe.maxDistanceKm * 0.621371 : s.shoe.maxDistanceKm;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${s.shoe.brand} ${s.shoe.name}'.trim(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: s.shoe.isRetired ? p.textSecondary : p.textPrimary,
                ),
              ),
            ),
            if (s.needsRetirementAlert)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: KadenColors.warning.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: KadenColors.warning),
                ),
                child: const Text(
                  'RETIRE SOON',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: KadenColors.warning,
                  ),
                ),
              ),
            if (s.shoe.isRetired)
              Text('RETIRED', style: KadenTypography.statLabel()),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: s.usageRatio.clamp(0.0, 1.0),
            minHeight: 7,
            backgroundColor: p.surfaceElevated,
            valueColor: AlwaysStoppedAnimation<Color>(
              s.needsRetirementAlert
                  ? KadenColors.warning
                  : KadenColors.primaryOrange,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Text(
              '${total.toStringAsFixed(0)} / ${limit.toStringAsFixed(0)} ${unit.shortLabel}',
              style: KadenTypography.tabular(
                TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: p.textSecondary,
                ),
              ),
            ),
            const Spacer(),
            InkWell(
              onTap: () => ref.read(shoesProvider.notifier).save(
                    s.shoe.copyWith(isRetired: !s.shoe.isRetired),
                  ),
              child: Text(
                s.shoe.isRetired ? 'Restore' : 'Retire',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: KadenColors.primaryOrange,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
