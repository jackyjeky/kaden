import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/models/activity.dart';
import '../../core/models/analytics_models.dart';
import '../../core/models/app_settings.dart';
import '../../core/models/personal_segment.dart';
import '../../core/models/shoe.dart';
import '../../core/providers/kaden_providers.dart';
import '../../core/services/analytics_engine.dart';
import '../../core/services/formatters.dart';
import '../../core/theme/kaden_colors.dart';
import '../../core/theme/kaden_theme.dart';
import '../../core/theme/kaden_typography.dart';
import '../../core/widgets/share_card_widget.dart';
import '../../core/widgets/stat_block.dart';
import '../../core/widgets/year_in_sport_sheet.dart';
import '../activity_detail/activity_detail_screen.dart';
import 'settings_sheet.dart';

enum _YouSubTab { progress, activities, gallery, more }

class YouScreen extends ConsumerStatefulWidget {
  const YouScreen({super.key});

  @override
  ConsumerState<YouScreen> createState() => _YouScreenState();
}

class _YouScreenState extends ConsumerState<YouScreen> {
  _YouSubTab _subTab = _YouSubTab.progress;
  ActivityType? _chartSport = ActivityType.run;

  void _openSettings() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const SettingsSheet(),
    );
  }

  void _openYearInSport() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const YearInSportSheet(),
    );
  }

  void _openProAnalytics() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const _ProAnalyticsScreen(),
      ),
    );
  }

  Future<void> _openEditProfileDialog() async {
    final settings = ref.read(settingsProvider);
    final nameCtrl = TextEditingController(text: settings.displayName);
    final initCtrl = TextEditingController(text: settings.avatarInitials);
    int selectedColor = settings.avatarColorValue;
    const paletteOptions = [
      0xFFFC4C02,
      0xFF0A84FF,
      0xFF22C55E,
      0xFF8B5CF6,
      0xFFF59E0B,
      0xFFEC4899,
    ];

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Edit profile'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Display Name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: initCtrl,
                maxLength: 2,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(labelText: 'Avatar Initials'),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  for (final hex in paletteOptions)
                    GestureDetector(
                      onTap: () => setLocal(() => selectedColor = hex),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: Color(hex),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selectedColor == hex
                                ? Colors.white
                                : Colors.transparent,
                            width: 2.2,
                          ),
                        ),
                      ),
                    ),
                ],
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
      ),
    );

    if (saved == true) {
      await ref.read(settingsProvider.notifier).updateProfile(
            displayName: nameCtrl.text,
            avatarInitials: initCtrl.text,
            avatarColorValue: selectedColor,
          );
    }
    nameCtrl.dispose();
    initCtrl.dispose();
  }

  Future<void> _shareProfile(int count, double totalKm, DistanceUnit unit) async {
    final name = ref.read(settingsProvider).displayName;
    final dist = unit == DistanceUnit.mi ? totalKm * 0.621371 : totalKm;
    try {
      await SharePlus.instance.share(
        ShareParams(
          text:
              '$name on Kaden — $count activities · ${dist.toStringAsFixed(1)} ${unit.shortLabel} logged offline!',
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$name · $count activities')),
        );
      }
    }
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
    final segments = ref.watch(personalSegmentsProvider);
    final totalKm =
        acts.fold<double>(0.0, (sum, a) => sum + a.distanceM / 1000.0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('You'),
        actions: [
          IconButton(
            tooltip: 'Start Workout',
            onPressed: () => ref.read(selectedTabProvider.notifier).select(2),
            icon: const Icon(Icons.add_rounded, size: 25),
          ),
          IconButton(
            tooltip: 'Search Feed',
            onPressed: () => ref.read(selectedTabProvider.notifier).select(0),
            icon: const Icon(Icons.search_rounded),
          ),
          IconButton(
            key: const Key('settings_button'),
            tooltip: 'Settings',
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_outlined, size: 22),
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              KadenSpacing.screenH,
              14,
              KadenSpacing.screenH,
              0,
            ),
            sliver: SliverList.list(
              children: [
                // Top Year In Sport Banner Pill
                InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: _openYearInSport,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: p.isDark
                            ? const Color(0xFF52525B)
                            : p.buttonBorder,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.auto_awesome_rounded,
                          size: 16,
                          color: KadenColors.primaryOrange,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'See your Year In Sport',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: p.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                // Local Athlete Header
                Row(
                  children: [
                    GestureDetector(
                      onTap: _openEditProfileDialog,
                      child: Stack(
                        children: [
                          Container(
                            width: 66,
                            height: 66,
                            decoration: BoxDecoration(
                              color: Color(settings.avatarColorValue),
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              settings.avatarInitials.length > 2
                                  ? settings.avatarInitials.substring(0, 2)
                                  : settings.avatarInitials,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: p.surfaceElevated,
                                shape: BoxShape.circle,
                                border: Border.all(color: p.scaffold, width: 2),
                              ),
                              child: Icon(
                                Icons.edit_rounded,
                                size: 11,
                                color: p.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            settings.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                              color: p.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${acts.length} activities',
                            style: KadenTypography.tabular(
                              TextStyle(fontSize: 13, color: p.textSecondary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                // Side-by-side outlined pill buttons: Edit profile | Share profile
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        onPressed: _openEditProfileDialog,
                        child: const Text(
                          'Edit profile',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        onPressed: () =>
                            _shareProfile(acts.length, totalKm, settings.unit),
                        child: const Text(
                          'Share profile',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
          // 4-Column Sub-Tab Bar with #FC4C02 bottom indicator bar
          SliverToBoxAdapter(
            child: Container(
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: p.border, width: 1)),
              ),
              child: Row(
                children: [
                  _subTabItem(
                    label: 'Progress',
                    icon: Icons.show_chart_rounded,
                    tab: _YouSubTab.progress,
                    p: p,
                  ),
                  _subTabItem(
                    label: 'Activities',
                    icon: Icons.timeline_rounded,
                    tab: _YouSubTab.activities,
                    p: p,
                  ),
                  _subTabItem(
                    label: 'Gallery',
                    icon: Icons.grid_view_rounded,
                    tab: _YouSubTab.gallery,
                    p: p,
                  ),
                  _subTabItem(
                    label: 'More',
                    icon: Icons.menu_rounded,
                    tab: _YouSubTab.more,
                    p: p,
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
            sliver: SliverToBoxAdapter(
              child: switch (_subTab) {
                _YouSubTab.progress =>
                  _buildProgressTab(p, acts, settings.unit),
                _YouSubTab.activities =>
                  _buildActivitiesTab(p, acts, settings.unit),
                _YouSubTab.gallery => _buildGalleryTab(p, acts, settings.unit),
                _YouSubTab.more =>
                  _buildMoreTab(p, prs, shoeSummaries, segments, settings.unit),
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _subTabItem({
    required String label,
    required IconData icon,
    required _YouSubTab tab,
    required KadenPalette p,
  }) {
    final active = _subTab == tab;
    final color = active ? p.textPrimary : p.textSecondary;
    return Expanded(
      child: InkWell(
        key: Key('you_subtab_${tab.name}'),
        onTap: () => setState(() => _subTab = tab),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: active ? KadenColors.primaryOrange : Colors.transparent,
                width: 2.5,
              ),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 19,
                color: active ? KadenColors.primaryOrange : p.textSecondary,
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressTab(
    KadenPalette p,
    List<Activity> acts,
    DistanceUnit unit,
  ) {
    final weeks = AnalyticsEngine.computeWeeklyProgress12Weeks(
      acts,
      filterType: _chartSport,
    );
    final thisWeek = weeks.isNotEmpty
        ? weeks.last
        : WeeklyProgressPoint(
            weekStart: DateTime.now(),
            distanceKm: 0,
            movingTimeSec: 0,
            elevationGainM: 0,
            activityCount: 0,
          );
    final isMi = unit == DistanceUnit.mi;
    final factor = isMi ? 0.621371 : 1.0;
    final thisWeekDist = thisWeek.distanceKm * factor;

    final values = weeks.map((w) => w.distanceKm * factor).toList();
    final rawMax = values.isEmpty ? 0.0 : values.reduce(math.max);
    final chartMax = math.max((rawMax * 1.25).ceilToDouble(), 10.0);

    final spots = List<FlSpot>.generate(
      weeks.length,
      (i) => FlSpot(i.toDouble(), values[i]),
    );

    // Pick 3 evenly spaced uppercase month labels (e.g. OCT, NOV, DEC)
    final monthFormat = DateFormat('MMM');

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: KadenSpacing.flatCard(p),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: "This week" + sport dropdown
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'This week',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                  PopupMenuButton<ActivityType?>(
                    tooltip: 'Filter sport',
                    onSelected: (v) => setState(() => _chartSport = v),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: null, child: Text('All Sports')),
                      PopupMenuItem(value: ActivityType.run, child: Text('Run')),
                      PopupMenuItem(
                        value: ActivityType.trail,
                        child: Text('Trail Run'),
                      ),
                      PopupMenuItem(
                        value: ActivityType.ride,
                        child: Text('Ride'),
                      ),
                    ],
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: p.surfaceElevated,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: p.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _chartSport?.label ?? 'All',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 16,
                            color: p.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // 3-column summary: Distance, Time, Elev Gain
              Row(
                children: [
                  Expanded(
                    child: _weekMetric(
                      'Distance',
                      '${thisWeekDist.toStringAsFixed(1)} ${unit.shortLabel}',
                      p,
                    ),
                  ),
                  Expanded(
                    child: _weekMetric(
                      'Time',
                      KadenFormatters.compactDuration(thisWeek.movingTimeSec),
                      p,
                    ),
                  ),
                  Expanded(
                    child: _weekMetric(
                      'Elev Gain',
                      KadenFormatters.elevation(
                        thisWeek.elevationGainM,
                        unit,
                      ),
                      p,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                'Past 12 weeks',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              // Smooth orange line chart with circular nodes, dashed gridlines,
              // right-aligned Y-axis, vertical white highlight bar on latest week
              SizedBox(
                height: 165,
                child: LineChart(
                  LineChartData(
                    minX: 0,
                    maxX: 11,
                    minY: 0,
                    maxY: chartMax,
                    extraLinesData: ExtraLinesData(
                      verticalLines: [
                        VerticalLine(
                          x: 11,
                          color: (p.isDark ? Colors.white : p.textPrimary)
                              .withValues(alpha: 0.72),
                          strokeWidth: 2,
                        ),
                      ],
                    ),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: chartMax / 2,
                      getDrawingHorizontalLine: (_) => FlLine(
                        color: p.border,
                        strokeWidth: 1,
                        dashArray: [4, 4],
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      leftTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 44,
                          interval: chartMax / 2,
                          getTitlesWidget: (v, _) => Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: Text(
                              '${v.round()} ${unit.shortLabel}',
                              style: KadenTypography.tabular(
                                TextStyle(fontSize: 10, color: p.textSecondary),
                              ),
                            ),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 22,
                          interval: 1,
                          getTitlesWidget: (v, _) {
                            final idx = v.round();
                            if (idx != 1 && idx != 6 && idx != 10) {
                              return const SizedBox.shrink();
                            }
                            if (idx < 0 || idx >= weeks.length) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                monthFormat
                                    .format(weeks[idx].weekStart)
                                    .toUpperCase(),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: p.textSecondary,
                                ),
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
                                '${it.y.toStringAsFixed(1)} ${unit.shortLabel}',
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
                        curveSmoothness: 0.22,
                        color: KadenColors.primaryOrange,
                        barWidth: 2.5,
                        dotData: FlDotData(
                          show: true,
                          getDotPainter: (spot, _, _, idx) {
                            final isLatest = idx == weeks.length - 1;
                            return FlDotCirclePainter(
                              radius: isLatest ? 4.5 : 3.2,
                              color: isLatest
                                  ? KadenColors.primaryOrange
                                  : p.surface,
                              strokeWidth: 2,
                              strokeColor: KadenColors.primaryOrange,
                            );
                          },
                        ),
                        belowBarData: BarAreaData(
                          show: true,
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              KadenColors.primaryOrange.withValues(alpha: 0.22),
                              KadenColors.primaryOrange.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  key: const Key('see_more_progress_button'),
                  onPressed: _openProAnalytics,
                  child: const Text(
                    'See more of your progress',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _weekMetric(String label, String value, KadenPalette p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11, color: p.textSecondary),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: KadenTypography.tabular(
              TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: p.textPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActivitiesTab(
    KadenPalette p,
    List<Activity> acts,
    DistanceUnit unit,
  ) {
    if (acts.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: KadenSpacing.flatCard(p),
        child: Center(
          child: Text(
            'No activities recorded yet.',
            style: KadenTypography.bodyMuted(p.textSecondary),
          ),
        ),
      );
    }
    return Container(
      decoration: KadenSpacing.flatCard(p),
      child: Column(
        children: [
          for (int i = 0; i < acts.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        ActivityDetailScreen(activityId: acts[i].id),
                  ),
                );
              },
              leading: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: p.accentSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.directions_run_rounded,
                  color: KadenColors.primaryOrange,
                  size: 19,
                ),
              ),
              title: Text(
                acts[i].title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
              subtitle: Text(
                '${KadenFormatters.relativeDateTime(acts[i].startedAt)} · ${KadenFormatters.compactDuration(acts[i].movingTimeSec)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: p.textSecondary),
              ),
              trailing: Text(
                KadenFormatters.distanceWithUnit(acts[i].distanceM, unit),
                style: KadenTypography.compactStat(p.textPrimary),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGalleryTab(
    KadenPalette p,
    List<Activity> acts,
    DistanceUnit unit,
  ) {
    if (acts.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: KadenSpacing.flatCard(p),
        child: Center(
          child: Text(
            'Your share cards & route snapshots will appear here.',
            textAlign: TextAlign.center,
            style: KadenTypography.bodyMuted(p.textSecondary),
          ),
        ),
      );
    }
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.92,
      ),
      itemCount: acts.length,
      itemBuilder: (context, index) {
        final act = acts[index];
        return GestureDetector(
          onTap: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            builder: (_) => ShareCardSheet(activity: act, unit: unit),
          ),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: KadenSpacing.flatCard(p),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: ShareCardWidget(
                      activity: act,
                      unit: unit,
                      mode: ShareCardMode.darkCard,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  act.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMoreTab(
    KadenPalette p,
    List<PersonalRecord> prs,
    List<ShoeUsageSummary> shoeSummaries,
    List<PersonalSegment> segments,
    DistanceUnit unit,
  ) {
    final isMi = unit == DistanceUnit.mi;
    return Column(
      children: [
        // Shoe Mileage Tracker
        Container(
          padding: const EdgeInsets.all(16),
          decoration: KadenSpacing.flatCard(p),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Shoe Mileage Tracker',
                      style: KadenTypography.sectionTitle(p.textPrimary),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _openAddShoeDialog,
                    icon: const Icon(Icons.add_rounded, size: 17),
                    label: const Text('Add'),
                  ),
                ],
              ),
              if (shoeSummaries.isEmpty)
                Text(
                  'Add shoes to track cumulative mileage and get retirement alerts.',
                  style: KadenTypography.bodyMuted(p.textSecondary),
                )
              else
                Column(
                  children: [
                    for (int i = 0; i < shoeSummaries.length; i++) ...[
                      if (i > 0) const Divider(height: 18),
                      _shoeRow(p, shoeSummaries[i], isMi, unit),
                    ],
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Personal Records
        Container(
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
                      Text(
                        KadenFormatters.duration(prs[i].timeSec),
                        style: KadenTypography.compactStat(p.textPrimary),
                      ),
                    ],
                  ),
                ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Local Segments
        Container(
          padding: const EdgeInsets.all(16),
          decoration: KadenSpacing.flatCard(p),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Local Segments (${segments.length})',
                style: KadenTypography.sectionTitle(p.textPrimary),
              ),
              const SizedBox(height: 8),
              if (segments.isEmpty)
                Text(
                  'Load sample data or record repeating routes to compare personal segment efforts.',
                  style: KadenTypography.bodyMuted(p.textSecondary),
                )
              else
                for (int i = 0; i < segments.length; i++) ...[
                  if (i > 0) const Divider(height: 14),
                  Row(
                    children: [
                      const Icon(
                        Icons.flag_rounded,
                        size: 16,
                        color: KadenColors.primaryOrange,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          segments[i].name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                      Text(
                        KadenFormatters.distanceWithUnit(
                          segments[i].distanceM,
                          unit,
                        ),
                        style: KadenTypography.tabular(
                          TextStyle(fontSize: 12, color: p.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _openSettings,
            icon: const Icon(Icons.backup_rounded, size: 18),
            label: const Text('GPX Import & JSON Backup'),
          ),
        ),
      ],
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
                  fontSize: 14,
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
                    color: KadenColors.warning,
                  ),
                ),
              ),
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

/// Full unlocked Pro Analytics screen opened from "See more of your progress".
class _ProAnalyticsScreen extends ConsumerStatefulWidget {
  const _ProAnalyticsScreen();

  @override
  ConsumerState<_ProAnalyticsScreen> createState() => _ProAnalyticsScreenState();
}

class _ProAnalyticsScreenState extends ConsumerState<_ProAnalyticsScreen> {
  ProgressRange _range = ProgressRange.weekly;

  @override
  Widget build(BuildContext context) {
    final p = KadenPalette.of(context);
    final acts = ref.watch(activitiesProvider);
    final unit = ref.watch(settingsProvider).unit;
    final prs = ref.watch(personalRecordsProvider);
    final fitness = ref.watch(fitnessFreshnessProvider);
    final buckets = AnalyticsEngine.computePeriodBuckets(acts, _range);
    final totalRangeKm =
        buckets.fold<double>(0.0, (sum, b) => sum + b.distanceKm);
    final totalRangeDisplay =
        unit == DistanceUnit.mi ? totalRangeKm * 0.621371 : totalRangeKm;

    final maxVal = buckets.isEmpty
        ? 10.0
        : math.max(
            buckets
                .map((b) =>
                    unit == DistanceUnit.mi ? b.distanceKm * 0.621371 : b.distanceKm)
                .reduce(math.max),
            5.0,
          );
    final latest = fitness.isNotEmpty ? fitness.last : null;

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

    return Scaffold(
      appBar: AppBar(title: const Text('Pro Progress')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          KadenSpacing.screenH,
          14,
          KadenSpacing.screenH,
          28,
        ),
        children: [
          // Volume Bar Chart Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: KadenSpacing.flatCard(p),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Training Volume',
                  style: KadenTypography.sectionTitle(p.textPrimary),
                ),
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
                    onSelectionChanged: (sel) =>
                        setState(() => _range = sel.first),
                  ),
                ),
                const SizedBox(height: 14),
                StatBlock(
                  value: totalRangeDisplay.toStringAsFixed(1),
                  unit: unit.shortLabel,
                  label: '${_range.label} Window Total',
                  size: StatBlockSize.large,
                ),
                const SizedBox(height: 14),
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
                            getTitlesWidget: (v, _) {
                              final idx = v.toInt();
                              if (idx < 0 || idx >= buckets.length) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  buckets[idx].label,
                                  style: KadenTypography.tabular(
                                    TextStyle(
                                      fontSize: 10,
                                      color: p.textSecondary,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      barGroups: List.generate(buckets.length, (i) {
                        final rawKm = buckets[i].distanceKm;
                        final y =
                            unit == DistanceUnit.mi ? rawKm * 0.621371 : rawKm;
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
          ),
          const SizedBox(height: 12),
          // Fitness & Freshness Card
          Container(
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
                  height: 140,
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
                          spots: [
                            for (int i = 0; i < fitness.length; i++)
                              FlSpot(i.toDouble(), fitness[i].ctl),
                          ],
                          isCurved: true,
                          color: KadenColors.primaryOrange,
                          barWidth: 2.4,
                          dotData: const FlDotData(show: false),
                        ),
                        LineChartBarData(
                          spots: [
                            for (int i = 0; i < fitness.length; i++)
                              FlSpot(i.toDouble(), fitness[i].atl),
                          ],
                          isCurved: true,
                          color: KadenColors.secondaryCoral,
                          barWidth: 1.8,
                          dotData: const FlDotData(show: false),
                        ),
                        LineChartBarData(
                          spots: [
                            for (int i = 0; i < fitness.length; i++)
                              FlSpot(i.toDouble(), fitness[i].tsb),
                          ],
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
          ),
          const SizedBox(height: 12),
          // Training Calendar
          Container(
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
                        style: KadenTypography.sectionTitle(p.textPrimary),
                      ),
                    ),
                    Text(
                      DateFormat('MMM y').format(now),
                      style: KadenTypography.bodyMuted(p.textSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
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
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$day',
                          style: KadenTypography.tabular(
                            TextStyle(
                              fontSize: 10,
                              fontWeight:
                                  isToday ? FontWeight.w800 : FontWeight.w500,
                              color: isToday
                                  ? KadenColors.primaryOrange
                                  : p.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Container(
                          width: active ? 9 : 4,
                          height: active ? 9 : 4,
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
          ),
          if (prs.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: KadenSpacing.flatCard(p),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Personal Records',
                    style: KadenTypography.sectionTitle(p.textPrimary),
                  ),
                  const SizedBox(height: 8),
                  for (int i = 0; i < prs.length; i++) ...[
                    if (i > 0) const Divider(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            prs[i].label,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          KadenFormatters.duration(prs[i].timeSec),
                          style: KadenTypography.compactStat(p.textPrimary),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
