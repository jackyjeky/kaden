import 'package:material_ui/material_ui.dart';
import '../../models/activity.dart';
import '../../services/analytics_engine.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';

class ManualActivityScreen extends StatefulWidget {
  final Activity? editingActivity;
  const ManualActivityScreen({super.key, this.editingActivity});

  @override
  State<ManualActivityScreen> createState() => _ManualActivityScreenState();
}

class _ManualActivityScreenState extends State<ManualActivityScreen> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _locCtrl = TextEditingController(text: 'Jakarta, ID');
  final _distCtrl = TextEditingController(text: '5.0');
  final _minsCtrl = TextEditingController(text: '26');
  final _elevCtrl = TextEditingController(text: '22');
  final _hrCtrl = TextEditingController(text: '156');

  SportType _sport = SportType.run;
  RunType _runType = RunType.none;
  ActivityVisibility _visibility = ActivityVisibility.everyone;
  double _exertion = 6;
  String? _gearId;
  bool _hideStartEnd = false;

  @override
  void initState() {
    super.initState();
    final e = widget.editingActivity;
    if (e != null) {
      _titleCtrl.text = e.title;
      _descCtrl.text = e.description;
      _locCtrl.text = e.location;
      _distCtrl.text = (e.distanceM / 1000.0).toStringAsFixed(2);
      _minsCtrl.text = (e.movingTimeSec / 60.0).round().toString();
      _elevCtrl.text = e.elevationGainM.round().toString();
      _hrCtrl.text = e.avgHr.toString();
      _sport = e.sportType;
      _runType = e.runType;
      _visibility = e.visibility;
      _exertion = e.perceivedExertion.toDouble();
      _gearId = e.gearId;
      _hideStartEnd = e.hideStartEnd;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _locCtrl.dispose();
    _distCtrl.dispose();
    _minsCtrl.dispose();
    _elevCtrl.dispose();
    _hrCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final state = VoltRunScope.of(context);
    final distKm = double.tryParse(_distCtrl.text.replaceAll(',', '.')) ?? 0;
    final mins = int.tryParse(_minsCtrl.text) ?? 0;
    if (distKm <= 0 || mins <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter valid distance and duration.')),
      );
      return;
    }
    final distM = distKm * 1000;
    final sec = mins * 60;
    final pace = (sec / distM) * 1000;
    final avgHr = (int.tryParse(_hrCtrl.text) ?? 155).clamp(80, 220);
    final elev = double.tryParse(_elevCtrl.text) ?? 0;
    final title = _titleCtrl.text.trim().isEmpty
        ? '${_sport.label} Session'
        : _titleCtrl.text.trim();

    if (widget.editingActivity != null) {
      final updated = widget.editingActivity!.copyWith(
        title: title,
        description: _descCtrl.text.trim(),
        location: _locCtrl.text.trim(),
        sportType: _sport,
        runType: _runType,
        distanceM: distM,
        movingTimeSec: sec,
        elevationGainM: elev,
        avgPaceSecPerKm: pace,
        avgHr: avgHr,
        perceivedExertion: _exertion.round(),
        visibility: _visibility,
        hideStartEnd: _hideStartEnd,
        gearId: _gearId,
        clearGear: _gearId == null,
      );
      await state.updateActivity(updated);
    } else {
      final effort = AnalyticsEngine.estimateRelativeEffort(
        movingTimeSec: sec,
        avgHr: avgHr,
        maxHr: state.settings.maxHr,
      );
      final act = Activity(
        id: 'act_man_${DateTime.now().microsecondsSinceEpoch}',
        athleteId: state.athlete.id,
        athleteName: state.athlete.name,
        athleteInitials: state.athlete.initials,
        athleteAvatarColorHex: state.athlete.avatarColorHex,
        isOwnActivity: true,
        title: title,
        description: _descCtrl.text.trim(),
        location: _locCtrl.text.trim().isEmpty ? 'Jakarta, ID' : _locCtrl.text.trim(),
        sportType: _sport,
        runType: _runType,
        startedAt: DateTime.now(),
        distanceM: distM,
        movingTimeSec: sec,
        elevationGainM: elev,
        avgPaceSecPerKm: pace,
        avgHr: avgHr,
        maxHr: (avgHr + 16).clamp(100, 220),
        relativeEffort: effort,
        perceivedExertion: _exertion.round(),
        gearId: _gearId,
        visibility: _visibility,
        hideStartEnd: _hideStartEnd,
      );
      await state.addActivity(act);
    }

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final state = VoltRunScope.of(context);
    final isEdit = widget.editingActivity != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Activity' : 'Log Manual Activity'),
        actions: [
          TextButton(
            onPressed: _save,
            child: Text(
              'SAVE',
              style: TextStyle(
                color: VoltPalette.of(context).accent,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _titleCtrl,
            decoration: const InputDecoration(labelText: 'Activity Title', hintText: 'e.g. Evening Tempo Run'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descCtrl,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Description / Notes'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<SportType>(
            initialValue: _sport,
            decoration: const InputDecoration(labelText: 'Sport'),
            items: SportType.values
                .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _sport = v);
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _distCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Distance (km)'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _minsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Duration (min)'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _elevCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Elev Gain (m)'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _hrCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Avg HR (bpm)'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _locCtrl,
            decoration: const InputDecoration(labelText: 'Location'),
          ),
          const SizedBox(height: 14),
          const Text('Run Type', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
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
          DropdownButtonFormField<String?>(
            initialValue: state.gear.any((g) => g.id == _gearId) ? _gearId : null,
            decoration: const InputDecoration(labelText: 'Gear'),
            items: [
              const DropdownMenuItem(value: null, child: Text('None')),
              for (final g in state.gear.where((e) => !e.isRetired))
                DropdownMenuItem(value: g.id, child: Text('${g.brand} ${g.model} (${g.nickname})')),
            ],
            onChanged: (v) => setState(() => _gearId = v),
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
          DropdownButtonFormField<ActivityVisibility>(
            initialValue: _visibility,
            decoration: const InputDecoration(labelText: 'Visibility'),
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
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _save,
            child: Text(isEdit ? 'Save Changes' : 'Add Activity'),
          ),
        ],
      ),
    );
  }
}
