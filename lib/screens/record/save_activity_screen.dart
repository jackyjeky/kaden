import 'package:material_ui/material_ui.dart';
import '../../models/activity.dart';
import '../../services/analytics_engine.dart';
import '../../services/formatters.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/route_map_widget.dart';

class SaveActivityScreen extends StatefulWidget {
  final SportType sportType;
  final List<TrackPoint> points;
  final double distanceM;
  final int movingTimeSec;
  final int avgHr;
  final int avgCadence;

  const SaveActivityScreen({
    super.key,
    required this.sportType,
    required this.points,
    required this.distanceM,
    required this.movingTimeSec,
    required this.avgHr,
    required this.avgCadence,
  });

  @override
  State<SaveActivityScreen> createState() => _SaveActivityScreenState();
}

class _SaveActivityScreenState extends State<SaveActivityScreen> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  RunType _runType = RunType.none;
  double _exertion = 6;
  String? _gearId;
  ActivityVisibility _visibility = ActivityVisibility.everyone;
  bool _hideStartEnd = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final hour = DateTime.now().hour;
    final tod = hour < 11
        ? 'Morning'
        : hour < 15
            ? 'Lunch'
            : hour < 19
                ? 'Afternoon'
                : 'Night';
    _titleCtrl.text = '$tod ${widget.sportType.label}';
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final state = VoltRunScope.of(context);
    final ele = AnalyticsEngine.computeElevation(widget.points);
    final dist = widget.distanceM > 0
        ? widget.distanceM
        : AnalyticsEngine.totalDistance(widget.points);
    final pace = dist > 0 ? (widget.movingTimeSec / dist) * 1000.0 : 300.0;
    final gap = AnalyticsEngine.averageGapFromPoints(widget.points, pace);
    final splits = AnalyticsEngine.computeSplits(widget.points);
    final effort = AnalyticsEngine.estimateRelativeEffort(
      movingTimeSec: widget.movingTimeSec,
      avgHr: widget.avgHr,
      maxHr: state.settings.maxHr,
    );
    final act = Activity(
      id: 'act_rec_${DateTime.now().microsecondsSinceEpoch}',
      athleteId: state.athlete.id,
      athleteName: state.athlete.name,
      athleteInitials: state.athlete.initials,
      athleteAvatarColorHex: state.athlete.avatarColorHex,
      isOwnActivity: true,
      title: _titleCtrl.text.trim().isEmpty
          ? '${widget.sportType.label} Session'
          : _titleCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      sportType: widget.sportType,
      runType: _runType,
      startedAt: DateTime.now(),
      location: state.athlete.location,
      distanceM: dist,
      movingTimeSec: widget.movingTimeSec,
      elevationGainM: ele.gain,
      elevationLossM: ele.loss,
      avgPaceSecPerKm: pace,
      gapSecPerKm: gap,
      avgHr: widget.avgHr,
      maxHr: (widget.avgHr + 18).clamp(110, 210),
      avgCadence: widget.avgCadence,
      relativeEffort: effort,
      perceivedExertion: _exertion.round(),
      gearId: _gearId ?? state.gear.where((g) => g.isDefault).firstOrNull?.id,
      visibility: _visibility,
      hideStartEnd: _hideStartEnd,
      routePoints: widget.points,
      splits: splits,
      prCount: dist >= 1000 ? 1 : 0,
      clubId: state.clubs.where((c) => c.isJoined).firstOrNull?.id,
    );
    await state.addActivity(act);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Saved "${act.title}" (${Formatters.distance(dist, state.units)}) ⚡',
        ),
      ),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final state = VoltRunScope.of(context);
    final p = VoltPalette.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Save Activity'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: Text(
              'SAVE',
              style: TextStyle(color: p.accent, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: RouteMapWidget(
              points: widget.points,
              height: 185,
              interactive: false,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Text(
                  Formatters.distance(widget.distanceM, state.units),
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                    color: p.accent,
                  ),
                ),
                Text(
                  Formatters.duration(widget.movingTimeSec),
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
                Text(
                  Formatters.pace(
                    widget.distanceM > 0
                        ? (widget.movingTimeSec / widget.distanceM) * 1000
                        : 0,
                    state.units,
                  ),
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _titleCtrl,
            decoration: const InputDecoration(labelText: 'Title'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'How did it go? Share some notes...',
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final rt in RunType.values)
                ChoiceChip(
                  label: Text(rt.label),
                  selected: _runType == rt,
                  onSelected: (_) => setState(() => _runType = rt),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text('Perceived Exertion: ${_exertion.round()}/10',
              style: const TextStyle(fontWeight: FontWeight.w700)),
          Slider(
            value: _exertion,
            min: 1,
            max: 10,
            divisions: 9,
            activeColor: AppColors.volt,
            onChanged: (v) => setState(() => _exertion = v),
          ),
          DropdownButtonFormField<String?>(
            initialValue: _gearId ?? state.gear.where((g) => g.isDefault).firstOrNull?.id,
            decoration: const InputDecoration(labelText: 'Shoes / Gear'),
            items: [
              const DropdownMenuItem(value: null, child: Text('None')),
              for (final g in state.gear.where((e) => !e.isRetired))
                DropdownMenuItem(value: g.id, child: Text('${g.brand} ${g.model}')),
            ],
            onChanged: (v) => setState(() => _gearId = v),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<ActivityVisibility>(
            initialValue: _visibility,
            decoration: const InputDecoration(labelText: 'Who can see'),
            items: ActivityVisibility.values
                .map((v) => DropdownMenuItem(value: v, child: Text(v.label)))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _visibility = v);
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Hide Start/End (Privacy Zone)'),
            value: _hideStartEnd,
            activeThumbColor: AppColors.volt,
            onChanged: (v) => setState(() => _hideStartEnd = v),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            key: const Key('save_activity_btn'),
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.check_rounded),
            label: const Text('Save Activity'),
          ),
        ],
      ),
    );
  }
}
