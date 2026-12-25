import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../../models/activity.dart';
import '../../models/social.dart';
import '../../services/formatters.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../widgets/fitness_chart.dart';
import '../../widgets/training_log_grid.dart';
import '../../widgets/voltrun_logo.dart';
import '../activity/activity_detail_screen.dart';
import '../activity/import_gpx_screen.dart';
import '../activity/manual_activity_screen.dart';
import 'gear_screen.dart';
import 'goals_screen.dart';
import 'settings_screen.dart';

class YouScreen extends StatefulWidget {
  final VoidCallback onOpenRecord;
  const YouScreen({super.key, required this.onOpenRecord});

  @override
  State<YouScreen> createState() => _YouScreenState();
}

class _YouScreenState extends State<YouScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  int _chartMetric = 0; // 0: Distance, 1: Time, 2: Elevation
  SportType? _actSportFilter;
  String _actSearch = '';

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _editProfile(VoltRunState state) {
    final nameCtrl = TextEditingController(text: state.athlete.name);
    final locCtrl = TextEditingController(text: state.athlete.location);
    final bioCtrl = TextEditingController(text: state.athlete.bio);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Name')),
            const SizedBox(height: 10),
            TextField(controller: locCtrl, decoration: const InputDecoration(labelText: 'Location')),
            const SizedBox(height: 10),
            TextField(controller: bioCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Bio')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final n = nameCtrl.text.trim();
              if (n.isNotEmpty) {
                final parts = n.split(RegExp(r'\s+'));
                final initials = parts.length >= 2
                    ? '${parts.first[0]}${parts.last[0]}'.toUpperCase()
                    : n.substring(0, math.min(2, n.length)).toUpperCase();
                await state.updateAthlete(
                  state.athlete.copyWith(
                    name: n,
                    initials: initials,
                    location: locCtrl.text.trim(),
                    bio: bioCtrl.text.trim(),
                  ),
                );
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = VoltRunScope.of(context);
    final p = VoltPalette.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('You'),
        actions: [
          IconButton(
            tooltip: 'Import GPX',
            icon: const Icon(Icons.upload_file_rounded),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const ImportGpxScreen()),
            ),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: AppColors.volt,
          labelColor: p.accent,
          unselectedLabelColor: p.textSecondary,
          labelStyle: const TextStyle(fontWeight: FontWeight.w800),
          tabs: const [
            Tab(text: 'Progress'),
            Tab(text: 'Activities'),
            Tab(text: 'Profile'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _buildProgressTab(state, p),
          _buildActivitiesTab(state, p),
          _buildProfileTab(state, p),
        ],
      ),
    );
  }

  Widget _buildProgressTab(VoltRunState state, VoltPalette p) {
    final wk = state.currentWeekSummary;
    final weeks = state.weeklySummaries;

    double valOf(int i) => switch (_chartMetric) {
          0 => weeks[i].distanceKm,
          1 => weeks[i].movingTimeSec / 60.0,
          _ => weeks[i].elevationGainM,
        };
    double maxV = 1;
    for (int i = 0; i < weeks.length; i++) {
      maxV = math.max(maxV, valOf(i));
    }

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // 12-week bar chart card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('This Week', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  ),
                  _metricPill('Dist', 0, p),
                  const SizedBox(width: 4),
                  _metricPill('Time', 1, p),
                  const SizedBox(width: 4),
                  _metricPill('Elev', 2, p),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                _chartMetric == 0
                    ? Formatters.distance(wk.distanceKm * 1000, state.units, decimals: 1)
                    : _chartMetric == 1
                        ? Formatters.durationCompact(wk.movingTimeSec)
                        : '+${Formatters.elevation(wk.elevationGainM, state.units)}',
                style: AppTheme.tabular(
                  TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: p.accent),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 92,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (int i = 0; i < weeks.length; i++)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2.5),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Container(
                                height: math.max(6, (valOf(i) / maxV) * 70),
                                decoration: BoxDecoration(
                                  color: i == weeks.length - 1
                                      ? AppColors.volt
                                      : p.accent.withValues(alpha: 0.3),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                DateFormat('d').format(weeks[i].weekStart),
                                style: TextStyle(fontSize: 8.5, color: p.textTertiary),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Fitness & Freshness Pro Chart
        FitnessFreshnessChart(series: state.fitnessSeries),

        const SizedBox(height: 12),

        // Relative Effort Target Band Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.border),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.coral.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.local_fire_department_rounded, color: AppColors.coral),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Weekly Relative Effort',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                    Text(
                      wk.relativeEffort >= 120
                          ? 'Building steadily inside your optimal band.'
                          : 'Room to push one more tempo or long run.',
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                  ],
                ),
              ),
              Text(
                '${wk.relativeEffort}',
                style: AppTheme.tabular(
                  const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.coral),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Training Log bubble grid
        TrainingLogGrid(
          ownActivities: state.ownActivities,
          units: state.units,
          onTapActivity: (a) => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => ActivityDetailScreen(activityId: a.id),
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Goals Progress Rings
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Pro Goals', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  ),
                  TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(builder: (_) => const GoalsScreen()),
                    ),
                    child: Text('Manage', style: TextStyle(color: p.accent, fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
              for (final g in state.goals) _goalRow(g, state, p),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Best Efforts / Personal Records
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Text('Best Efforts', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  SizedBox(width: 8),
                  VoltRunProBadge(compact: true, label: 'PRs'),
                ],
              ),
              const SizedBox(height: 8),
              for (final pr in state.personalRecords)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.military_tech_rounded, color: AppColors.gold),
                  title: Text(pr.label, style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text(
                    '${Formatters.pace(pr.paceSecPerKm, state.units)} · ${DateFormat('MMM d, y').format(pr.date)}',
                    style: TextStyle(fontSize: 11.5, color: p.textTertiary),
                  ),
                  trailing: Text(
                    Formatters.duration(pr.timeSec),
                    style: AppTheme.tabular(
                      TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: p.accent),
                    ),
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => ActivityDetailScreen(activityId: pr.activityId),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _goalRow(TrainingGoal g, VoltRunState state, VoltPalette p) {
    final prog = state.goalProgress(g);
    final ratio = g.targetValue > 0 ? (prog / g.targetValue).clamp(0.0, 1.0) : 0.0;
    final unit = switch (g.metric) {
      GoalMetric.distanceKm => 'km',
      GoalMetric.timeHours => 'h',
      GoalMetric.elevationM => 'm',
    };
    final metricLabel = switch (g.metric) {
      GoalMetric.distanceKm => 'Distance',
      GoalMetric.timeHours => 'Time',
      GoalMetric.elevationM => 'Elevation',
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          SizedBox(
            width: 38,
            height: 38,
            child: CircularProgressIndicator(
              value: ratio,
              strokeWidth: 4.5,
              backgroundColor: p.elevated,
              valueColor: AlwaysStoppedAnimation<Color>(p.accent),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${g.period == GoalPeriod.weekly ? 'Weekly' : 'Yearly'} ${g.sportType.label} $metricLabel',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
                Text(
                  '${prog.toStringAsFixed(1)} / ${g.targetValue.toStringAsFixed(g.targetValue % 1 == 0 ? 0 : 1)} $unit',
                  style: AppTheme.tabular(TextStyle(fontSize: 12, color: p.textSecondary)),
                ),
              ],
            ),
          ),
          Text(
            '${(ratio * 100).round()}%',
            style: AppTheme.tabular(
              TextStyle(fontWeight: FontWeight.w900, color: p.accent),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivitiesTab(VoltRunState state, VoltPalette p) {
    final filtered = state.ownActivities.where((a) {
      if (_actSportFilter != null && a.sportType != _actSportFilter) return false;
      if (_actSearch.isNotEmpty &&
          !a.title.toLowerCase().contains(_actSearch.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        TextField(
          onChanged: (v) => setState(() => _actSearch = v),
          decoration: const InputDecoration(
            hintText: 'Filter your activities...',
            prefixIcon: Icon(Icons.search_rounded),
            isDense: true,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(builder: (_) => const ManualActivityScreen()),
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Manual Log'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(builder: (_) => const ImportGpxScreen()),
                ),
                icon: const Icon(Icons.upload_file_rounded, size: 18),
                label: const Text('Import GPX'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _sportChip('All', null, p),
              _sportChip('Run', SportType.run, p),
              _sportChip('Trail', SportType.trailRun, p),
              _sportChip('Ride', SportType.ride, p),
            ],
          ),
        ),
        const SizedBox(height: 8),
        for (final a in filtered)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Icon(a.sportType.icon, color: p.accent),
              title: Text(a.title, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(
                '${Formatters.relativeDate(a.startedAt)}\n${Formatters.distance(a.distanceM, state.units)} · ${Formatters.pace(a.avgPaceSecPerKm, state.units)} · ${Formatters.duration(a.movingTimeSec)}',
                style: TextStyle(fontSize: 12, color: p.textSecondary),
              ),
              isThreeLine: true,
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => ActivityDetailScreen(activityId: a.id),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildProfileTab(VoltRunState state, VoltPalette p) {
    final ath = state.athlete;
    final completedChallenges =
        state.challenges.where((c) => c.isCompleted).toList();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.border),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  AthleteAvatar(
                    initials: ath.initials,
                    colorHex: ath.avatarColorHex,
                    size: 64,
                    showProRing: true,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                ath.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const VoltRunProBadge(compact: true),
                          ],
                        ),
                        Text('${ath.handle} · ${ath.location}',
                            style: TextStyle(color: p.textSecondary, fontSize: 12.5)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _editProfile(state),
                  ),
                ],
              ),
              if (ath.bio.isNotEmpty) ...[
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(ath.bio, style: TextStyle(color: p.textSecondary, fontSize: 13)),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _profileCounter('Following', '${ath.followingCount}', p),
                  _profileCounter('Followers', '${ath.followersCount}', p),
                  _profileCounter('Activities', '${state.ownActivities.length}', p),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // YTD & All-Time Stats
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Statistics', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _statBox('YTD Distance', Formatters.distance(state.ytdDistanceKm * 1000, state.units, decimals: 1), p.accent, p),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _statBox('All-Time', Formatters.distance(state.allTimeDistanceKm * 1000, state.units, decimals: 1), p.textPrimary, p),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _statBox('Total Elev', '+${Formatters.elevation(state.allTimeElevationM, state.units)}', AppColors.emerald, p),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _statBox('Total Time', Formatters.durationCompact(state.allTimeMovingSec), p.textPrimary, p),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Trophy Case
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Trophy Case (${completedChallenges.length})',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              if (completedChallenges.isEmpty)
                Text('Keep logging runs to unlock monthly shields!',
                    style: TextStyle(color: p.textSecondary))
              else
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final c in completedChallenges)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: Color(c.accentColorHex).withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Color(c.accentColorHex).withValues(alpha: 0.55)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.emoji_events_rounded, color: Color(c.accentColorHex), size: 18),
                            const SizedBox(width: 6),
                            Text(c.badgeLabel, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5)),
                          ],
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Gear shortcut card
        Card(
          child: ListTile(
            leading: Icon(Icons.directions_run_rounded, color: p.accent),
            title: const Text('Gear Tracker', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text('${state.gear.length} shoes & bikes tracked'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const GearScreen()),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: Icon(Icons.flag_rounded, color: p.accent),
            title: const Text('Training Goals', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text('${state.goals.length} active weekly & yearly goals'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const GoalsScreen()),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: Icon(Icons.settings_outlined, color: p.accent),
            title: const Text('Settings & Privacy Zones', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('Theme, Metric/Imperial, HR Zones, Export'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
          ),
        ),
      ],
    );
  }

  Widget _metricPill(String label, int idx, VoltPalette p) {
    final active = _chartMetric == idx;
    return InkWell(
      onTap: () => setState(() => _chartMetric = idx),
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: active ? p.accentFill : p.elevated,
          borderRadius: BorderRadius.circular(999),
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

  Widget _sportChip(String label, SportType? type, VoltPalette p) {
    final active = _actSportFilter == type;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: active,
        selectedColor: p.accentFill,
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: active ? p.onAccentFill : p.textSecondary,
        ),
        onSelected: (_) => setState(() => _actSportFilter = type),
      ),
    );
  }

  Widget _profileCounter(String label, String val, VoltPalette p) => Column(
        children: [
          Text(val, style: AppTheme.tabular(const TextStyle(fontSize: 18, fontWeight: FontWeight.w900))),
          Text(label, style: TextStyle(fontSize: 11.5, color: p.textSecondary)),
        ],
      );

  Widget _statBox(String label, String val, Color color, VoltPalette p) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: p.elevated,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: p.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 11, color: p.textTertiary)),
            const SizedBox(height: 2),
            Text(
              val,
              style: AppTheme.tabular(
                TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: color),
              ),
            ),
          ],
        ),
      );
}
