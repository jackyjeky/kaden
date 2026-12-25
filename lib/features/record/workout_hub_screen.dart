import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/models/activity.dart';
import '../../core/models/interval_workout.dart';
import '../../core/providers/kaden_providers.dart';
import '../../core/services/gps_service.dart';
import '../../core/theme/kaden_colors.dart';
import '../../core/theme/kaden_theme.dart';
import '../../core/theme/kaden_typography.dart';
import '../../core/widgets/gps_status_widgets.dart';
import 'record_screen.dart';

/// Modern Strava-inspired Workout Launch Hub.
/// Immediately warms up real hardware GPS on open so the Android GPS pin activates
/// before the user even taps Start.
class WorkoutHubScreen extends ConsumerStatefulWidget {
  const WorkoutHubScreen({super.key});

  @override
  ConsumerState<WorkoutHubScreen> createState() => _WorkoutHubScreenState();
}

class _WorkoutHubScreenState extends ConsumerState<WorkoutHubScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(locationProvider.notifier).ensureStarted();
      }
    });
  }

  void _launchCockpit(ActivityType sport, {StructuredWorkout? workout}) {
    ref.read(selectedSportProvider.notifier).select(sport);
    ref.read(activeWorkoutProvider.notifier).select(workout);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => const RecordScreen(),
      ),
    );
  }

  void _openMoreSportsSheet(KadenPalette p) {
    final extraSports = <(ActivityType, IconData, String)>[
      (ActivityType.ride, Icons.directions_bike_rounded, 'Road or city ride'),
      (ActivityType.walk, Icons.directions_walk_rounded, 'Easy walk'),
      (ActivityType.hike, Icons.hiking_rounded, 'Trail hike with elevation'),
      (ActivityType.interval, Icons.timer_rounded, 'Track or speed intervals'),
    ];
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        top: false,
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
              Text('More sports', style: KadenTypography.cardTitle(p.textPrimary)),
              const SizedBox(height: 10),
              for (final (sport, icon, subtitle) in extraSports)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: p.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: KadenColors.primaryOrange),
                  ),
                  title: Text(
                    sport.label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: p.textSecondary),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _launchCockpit(sport);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = KadenPalette.of(context);
    final gpsState = ref.watch(locationProvider);
    final breadcrumb = ref.watch(activeBreadcrumbRouteProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Workout',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 210),
                child: GpsStatusPill(
                  gpsState: gpsState,
                  onTap: () => ref.read(locationProvider.notifier).retry(),
                ),
              ),
            ),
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
          if (gpsState.needsAction) ...[
            GpsPermissionBanner(
              gpsState: gpsState,
              onOpenLocationSettings: () =>
                  ref.read(locationProvider.notifier).openLocationSettings(),
              onOpenAppSettings: () =>
                  ref.read(locationProvider.notifier).openAppSettings(),
              onRetry: () => ref.read(locationProvider.notifier).retry(),
            ),
            const SizedBox(height: 12),
          ],
          if (breadcrumb != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: KadenColors.routeGuide),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.alt_route_rounded,
                    color: KadenColors.routeGuide,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Route ready: ${breadcrumb.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: p.textSecondary,
                    ),
                    onPressed: () => ref
                        .read(activeBreadcrumbRouteProvider.notifier)
                        .select(null),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          // Primary Sport Launch Card: Run
          _SportLaunchCard(
            key: const Key('workout_start_run'),
            startButtonKey: const Key('workout_start_run_btn'),
            sport: ActivityType.run,
            title: 'Run',
            subtitle: 'Outdoor GPS · Pace, GAP & splits',
            icon: Icons.directions_run_rounded,
            p: p,
            onStart: () => _launchCockpit(ActivityType.run),
          ),
          const SizedBox(height: 12),
          // Secondary Sport Launch Card: Trail Run
          _SportLaunchCard(
            key: const Key('workout_start_trail'),
            sport: ActivityType.trail,
            title: 'Trail Run',
            subtitle: 'GPS elevation profile & breadcrumb routes',
            icon: Icons.terrain_rounded,
            p: p,
            onStart: () => _launchCockpit(ActivityType.trail),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              key: const Key('workout_more_sports'),
              onPressed: () => _openMoreSportsSheet(p),
              child: const Text('More sports'),
            ),
          ),
          const SizedBox(height: 22),
          // Free Local Structured Interval Workouts Section
          Row(
            children: [
              Expanded(
                child: Text(
                  'Structured Interval Workouts',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: KadenTypography.sectionTitle(p.textPrimary),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: KadenColors.workoutBlue.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'FREE',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: KadenColors.workoutLightBlue,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Tap any plan to load visual cues into your live GPS recorder.',
            style: KadenTypography.bodyMuted(p.textSecondary),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 180,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: StructuredWorkout.presets.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final wk = StructuredWorkout.presets[index];
                return _IntervalWorkoutCard(
                  workout: wk,
                  p: p,
                  onTap: () => _launchCockpit(wk.sport, workout: wk),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SportLaunchCard extends StatelessWidget {
  final ActivityType sport;
  final String title;
  final String subtitle;
  final IconData icon;
  final KadenPalette p;
  final VoidCallback onStart;
  final Key? startButtonKey;

  const _SportLaunchCard({
    super.key,
    required this.sport,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.p,
    required this.onStart,
    this.startButtonKey,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: KadenSpacing.flatCard(p),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onStart,
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: p.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: p.textPrimary, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: p.textPrimary,
                        ),
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: p.textSecondary),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: p.textSecondary),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              key: startButtonKey,
              onPressed: onStart,
              icon: const Icon(Icons.play_arrow_rounded, size: 22),
              label: const Text(
                'Start',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IntervalWorkoutCard extends StatelessWidget {
  final StructuredWorkout workout;
  final KadenPalette p;
  final VoidCallback onTap;

  const _IntervalWorkoutCard({
    required this.workout,
    required this.p,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final totalSec =
        workout.steps.fold<int>(0, (sum, s) => sum + s.durationSec);
    return Material(
      color: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: p.border, width: 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          width: 210,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Blue / light-blue visual interval bar graphic
              SizedBox(
                height: 58,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final step in workout.steps) ...[
                      Expanded(
                        flex: ((step.durationSec / totalSec) * 100)
                            .round()
                            .clamp(6, 50),
                        child: Container(
                          height: (step.intensity * 56).clamp(14.0, 56.0),
                          margin: const EdgeInsets.symmetric(horizontal: 1.5),
                          decoration: BoxDecoration(
                            color: step.intensity >= 0.75
                                ? KadenColors.workoutBlue
                                : KadenColors.workoutLightBlue
                                    .withValues(alpha: 0.72),
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                workout.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                workout.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: p.textSecondary),
              ),
              const Spacer(),
              Text(
                '${workout.sport.label} · ${workout.steps.length} steps',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: KadenColors.workoutLightBlue,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
