import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../models/activity.dart';
import '../models/athlete.dart';
import '../services/formatters.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Strava's iconic Training Log weekly proportional circle-bubble calendar.
class TrainingLogGrid extends StatelessWidget {
  final List<Activity> ownActivities;
  final UnitSystem units;
  final int weeks;
  final ValueChanged<Activity>? onTapActivity;

  const TrainingLogGrid({
    super.key,
    required this.ownActivities,
    required this.units,
    this.weeks = 6,
    this.onTapActivity,
  });

  @override
  Widget build(BuildContext context) {
    final p = VoltPalette.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final thisMonday = today.subtract(Duration(days: today.weekday - 1));
    final dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Training Log',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  _legendDot('Race', AppColors.gold),
                  _legendDot('Workout', p.accent),
                  _legendDot('Long', AppColors.cyan),
                  _legendDot('Commute', AppColors.emerald),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const SizedBox(width: 68),
              for (final d in dayLabels)
                Expanded(
                  child: Center(
                    child: Text(
                      d,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: p.textTertiary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          for (int w = 0; w < weeks; w++) ...[
            _buildWeekRow(context, thisMonday.subtract(Duration(days: w * 7))),
            if (w < weeks - 1) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  Widget _buildWeekRow(BuildContext context, DateTime weekStart) {
    final p = VoltPalette.of(context);
    final weekEnd = weekStart.add(const Duration(days: 7));
    final weekActs = ownActivities
        .where((a) => !a.startedAt.isBefore(weekStart) && a.startedAt.isBefore(weekEnd))
        .toList();
    final weekDistM = weekActs.fold<double>(0, (s, a) => s + a.distanceM);

    return Row(
      children: [
        SizedBox(
          width: 68,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                DateFormat('MMM d').format(weekStart),
                style: TextStyle(fontSize: 10.5, color: p.textTertiary),
              ),
              Text(
                Formatters.distance(weekDistM, units, decimals: 1),
                style: AppTheme.tabular(
                  TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: p.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
        for (int dayIdx = 0; dayIdx < 7; dayIdx++)
          Expanded(
            child: _dayBubble(
              context,
              weekStart.add(Duration(days: dayIdx)),
              weekActs,
            ),
          ),
      ],
    );
  }

  Widget _dayBubble(
    BuildContext context,
    DateTime day,
    List<Activity> weekActs,
  ) {
    final p = VoltPalette.of(context);
    final matches = weekActs
        .where((a) =>
            a.startedAt.year == day.year &&
            a.startedAt.month == day.month &&
            a.startedAt.day == day.day)
        .toList();

    if (matches.isEmpty) {
      return Center(
        child: Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: p.border,
            shape: BoxShape.circle,
          ),
        ),
      );
    }

    final primary = matches.first;
    final totalKm = matches.fold<double>(0, (s, a) => s + a.distanceM / 1000.0);
    final diameter = (14.0 + math.sqrt(totalKm) * 3.4).clamp(16.0, 32.0);
    final bubbleColor = switch (primary.runType) {
      RunType.race => AppColors.gold,
      RunType.workout => p.accent,
      RunType.longRun => AppColors.cyan,
      RunType.commute => AppColors.emerald,
      RunType.none => p.accent.withValues(alpha: 0.72),
    };

    return GestureDetector(
      onTap: onTapActivity != null ? () => onTapActivity!(primary) : null,
      child: Center(
        child: Container(
          width: diameter,
          height: diameter,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bubbleColor,
            shape: BoxShape.circle,
          ),
          child: Text(
            totalKm.round().toString(),
            style: const TextStyle(
              color: Color(0xFF0B0D10),
              fontSize: 9.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }

  Widget _legendDot(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 3),
        Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
