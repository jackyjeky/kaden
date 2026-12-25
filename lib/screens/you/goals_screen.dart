import 'package:material_ui/material_ui.dart';
import '../../models/activity.dart';
import '../../models/social.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  void _openAddGoal(BuildContext context, VoltRunState state) {
    GoalPeriod period = GoalPeriod.weekly;
    GoalMetric metric = GoalMetric.distanceKm;
    SportType sport = SportType.run;
    final targetCtrl = TextEditingController(text: '50');

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('New Pro Goal'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<GoalPeriod>(
                initialValue: period,
                decoration: const InputDecoration(labelText: 'Period'),
                items: const [
                  DropdownMenuItem(value: GoalPeriod.weekly, child: Text('Weekly')),
                  DropdownMenuItem(value: GoalPeriod.yearly, child: Text('Yearly')),
                ],
                onChanged: (v) {
                  if (v != null) setDialog(() => period = v);
                },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<GoalMetric>(
                initialValue: metric,
                decoration: const InputDecoration(labelText: 'Metric'),
                items: const [
                  DropdownMenuItem(value: GoalMetric.distanceKm, child: Text('Distance (km)')),
                  DropdownMenuItem(value: GoalMetric.timeHours, child: Text('Time (hours)')),
                  DropdownMenuItem(value: GoalMetric.elevationM, child: Text('Elevation (m)')),
                ],
                onChanged: (v) {
                  if (v != null) setDialog(() => metric = v);
                },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<SportType>(
                initialValue: sport,
                decoration: const InputDecoration(labelText: 'Sport'),
                items: SportType.values
                    .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialog(() => sport = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: targetCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Target Value'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final val = double.tryParse(targetCtrl.text) ?? 0;
                if (val <= 0) return;
                await state.saveGoal(
                  TrainingGoal(
                    id: 'goal_${DateTime.now().microsecondsSinceEpoch}',
                    period: period,
                    metric: metric,
                    targetValue: val,
                    sportType: sport,
                  ),
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save Goal'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = VoltRunScope.of(context);
    final p = VoltPalette.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Training Goals'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _openAddGoal(context, state),
          ),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(14),
        itemCount: state.goals.length,
        itemBuilder: (context, i) {
          final g = state.goals[i];
          final prog = state.goalProgress(g);
          final ratio = g.targetValue > 0 ? (prog / g.targetValue).clamp(0.0, 1.0) : 0.0;
          final unit = switch (g.metric) {
            GoalMetric.distanceKm => 'km',
            GoalMetric.timeHours => 'h',
            GoalMetric.elevationM => 'm',
          };
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: SizedBox(
                width: 40,
                height: 40,
                child: CircularProgressIndicator(
                  value: ratio,
                  strokeWidth: 4.5,
                  backgroundColor: p.elevated,
                  valueColor: AlwaysStoppedAnimation<Color>(p.accent),
                ),
              ),
              title: Text(
                '${g.period == GoalPeriod.weekly ? 'Weekly' : 'Yearly'} ${g.sportType.label} ${switch (g.metric) { GoalMetric.distanceKm => 'Distance', GoalMetric.timeHours => 'Time', GoalMetric.elevationM => 'Elevation' }}',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                '${prog.toStringAsFixed(1)} / ${g.targetValue.toStringAsFixed(g.targetValue % 1 == 0 ? 0 : 1)} $unit',
                style: AppTheme.tabular(TextStyle(color: p.textSecondary)),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.coral),
                onPressed: () => state.deleteGoal(g.id),
              ),
            ),
          );
        },
      ),
    );
  }
}
