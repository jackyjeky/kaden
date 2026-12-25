import 'activity.dart';

/// A single visual/cue segment within a local structured interval workout.
class WorkoutIntervalStep {
  final String label;
  final int durationSec;
  final double intensity; // 0.25 (easy/recovery) .. 1.0 (sprint)
  final String cueText;

  const WorkoutIntervalStep({
    required this.label,
    required this.durationSec,
    required this.intensity,
    required this.cueText,
  });
}

/// Free local structured workout loaded into the live recorder cockpit.
class StructuredWorkout {
  final String id;
  final String title;
  final String subtitle;
  final ActivityType sport;
  final int totalDurationMin;
  final List<WorkoutIntervalStep> steps;

  const StructuredWorkout({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.sport,
    required this.totalDurationMin,
    required this.steps,
  });

  static const List<StructuredWorkout> presets = [
    StructuredWorkout(
      id: 'wk_easy_5k',
      title: 'Easy 5K Builder',
      subtitle: '30 min · Conversational pace',
      sport: ActivityType.run,
      totalDurationMin: 30,
      steps: [
        WorkoutIntervalStep(
          label: 'Warmup',
          durationSec: 300,
          intensity: 0.35,
          cueText: 'Easy jog to loosen up',
        ),
        WorkoutIntervalStep(
          label: 'Steady',
          durationSec: 1200,
          intensity: 0.58,
          cueText: 'Hold relaxed aerobic rhythm',
        ),
        WorkoutIntervalStep(
          label: 'Cooldown',
          durationSec: 300,
          intensity: 0.30,
          cueText: 'Smooth jog down',
        ),
      ],
    ),
    StructuredWorkout(
      id: 'wk_4x400',
      title: '4×400m Speed',
      subtitle: '24 min · VO2 intervals',
      sport: ActivityType.interval,
      totalDurationMin: 24,
      steps: [
        WorkoutIntervalStep(
          label: 'Warmup',
          durationSec: 360,
          intensity: 0.35,
          cueText: 'Easy warmup jog',
        ),
        WorkoutIntervalStep(
          label: 'Rep 1',
          durationSec: 100,
          intensity: 0.95,
          cueText: 'Fast 400m effort',
        ),
        WorkoutIntervalStep(
          label: 'Rec',
          durationSec: 90,
          intensity: 0.25,
          cueText: 'Easy walk or jog recovery',
        ),
        WorkoutIntervalStep(
          label: 'Rep 2',
          durationSec: 100,
          intensity: 0.95,
          cueText: 'Strong turnover',
        ),
        WorkoutIntervalStep(
          label: 'Rec',
          durationSec: 90,
          intensity: 0.25,
          cueText: 'Catch your breath',
        ),
        WorkoutIntervalStep(
          label: 'Rep 3',
          durationSec: 100,
          intensity: 0.95,
          cueText: 'Stay tall and fast',
        ),
        WorkoutIntervalStep(
          label: 'Rec',
          durationSec: 90,
          intensity: 0.25,
          cueText: 'Relax shoulders',
        ),
        WorkoutIntervalStep(
          label: 'Rep 4',
          durationSec: 100,
          intensity: 1.0,
          cueText: 'Final 400m push',
        ),
        WorkoutIntervalStep(
          label: 'Cooldown',
          durationSec: 300,
          intensity: 0.30,
          cueText: 'Easy cooldown jog',
        ),
      ],
    ),
    StructuredWorkout(
      id: 'wk_tempo_prog',
      title: 'Tempo Progression',
      subtitle: '35 min · Negative split',
      sport: ActivityType.run,
      totalDurationMin: 35,
      steps: [
        WorkoutIntervalStep(
          label: 'Warmup',
          durationSec: 480,
          intensity: 0.36,
          cueText: 'Easy opening miles',
        ),
        WorkoutIntervalStep(
          label: 'Cruise',
          durationSec: 480,
          intensity: 0.62,
          cueText: 'Settle into steady tempo',
        ),
        WorkoutIntervalStep(
          label: 'Threshold',
          durationSec: 480,
          intensity: 0.80,
          cueText: 'Comfortably hard pace',
        ),
        WorkoutIntervalStep(
          label: 'Strong',
          durationSec: 360,
          intensity: 0.90,
          cueText: 'Close strong with control',
        ),
        WorkoutIntervalStep(
          label: 'Cooldown',
          durationSec: 300,
          intensity: 0.30,
          cueText: 'Easy shakeout finish',
        ),
      ],
    ),
    StructuredWorkout(
      id: 'wk_hill_reps',
      title: 'Hill Surge 6×60s',
      subtitle: '28 min · Power & form',
      sport: ActivityType.trail,
      totalDurationMin: 28,
      steps: [
        WorkoutIntervalStep(
          label: 'Warmup',
          durationSec: 420,
          intensity: 0.36,
          cueText: 'Jog to the base of the hill',
        ),
        WorkoutIntervalStep(
          label: 'Climb',
          durationSec: 60,
          intensity: 0.92,
          cueText: 'Short quick uphill stride',
        ),
        WorkoutIntervalStep(
          label: 'Down',
          durationSec: 90,
          intensity: 0.25,
          cueText: 'Jog back down slowly',
        ),
        WorkoutIntervalStep(
          label: 'Climb',
          durationSec: 60,
          intensity: 0.92,
          cueText: 'Drive arms up the grade',
        ),
        WorkoutIntervalStep(
          label: 'Down',
          durationSec: 90,
          intensity: 0.25,
          cueText: 'Recover smoothly',
        ),
        WorkoutIntervalStep(
          label: 'Climb',
          durationSec: 60,
          intensity: 0.96,
          cueText: 'Steady power uphill',
        ),
        WorkoutIntervalStep(
          label: 'Cooldown',
          durationSec: 360,
          intensity: 0.32,
          cueText: 'Flat easy cooldown',
        ),
      ],
    ),
  ];
}
