import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../../services/formatters.dart';
import '../../services/gpx_tcx_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../widgets/route_map_widget.dart';
import 'activity_detail_screen.dart';

class ImportGpxScreen extends StatefulWidget {
  const ImportGpxScreen({super.key});

  @override
  State<ImportGpxScreen> createState() => _ImportGpxScreenState();
}

class _ImportGpxScreenState extends State<ImportGpxScreen> {
  ParsedTrackImport? _parsed;
  String? _error;
  bool _saving = false;
  final _titleCtrl = TextEditingController();

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['gpx', 'tcx', 'xml'],
      );
      if (files.isEmpty) return;
      final file = files.first;
      final bytes = await file.readAsBytes();
      final xml = utf8.decode(bytes);
      final parsed = GpxTcxService.parse(xml, fallbackName: file.name);
      setState(() {
        _parsed = parsed;
        _titleCtrl.text = parsed.title;
        _error = null;
      });
    } catch (e) {
      setState(() => _error = 'Parse failed: $e');
    }
  }

  void _loadSampleGpx() {
    final xml = GpxTcxService.buildSampleGbkTempoGpx();
    final parsed = GpxTcxService.parse(xml);
    setState(() {
      _parsed = parsed;
      _titleCtrl.text = parsed.title;
      _error = null;
    });
  }

  Future<void> _saveImport() async {
    final parsed = _parsed;
    if (parsed == null) return;
    setState(() => _saving = true);
    final state = VoltRunScope.of(context);
    final defaultGear = state.gear.where((g) => g.isDefault).firstOrNull;
    final act = parsed.toActivity(
      athlete: state.athlete,
      athleteMaxHr: state.settings.maxHr,
      titleOverride: _titleCtrl.text,
      gearId: defaultGear?.id,
    );
    final saved = await state.addActivity(act);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => ActivityDetailScreen(activityId: saved.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = VoltRunScope.of(context);
    final p = VoltPalette.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Import GPX / TCX')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border),
            ),
            child: Column(
              children: [
                Icon(Icons.upload_file_rounded, size: 42, color: p.accent),
                const SizedBox(height: 10),
                const Text(
                  'Import Watch or GPS Track',
                  style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  'Supports standard .gpx (Garmin/Strava/Coros) and .tcx files with full HR, cadence, GAP, splits & Relative Effort analysis.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: p.textSecondary, fontSize: 12.5),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _pickFile,
                        icon: const Icon(Icons.folder_open_rounded, size: 18),
                        label: const Text('Choose File'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _loadSampleGpx,
                        icon: Icon(Icons.bolt_rounded, size: 18, color: p.accent),
                        label: const Text('Sample GPX'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: AppColors.coral)),
          ],
          if (_parsed != null) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: RouteMapWidget(
                points: _parsed!.points,
                height: 210,
                interactive: false,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(labelText: 'Activity Title'),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.border),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _stat('DISTANCE', Formatters.distance(_parsed!.distanceM, state.units), p.accent),
                      _stat('TIME', Formatters.duration(_parsed!.movingTimeSec), p.textPrimary),
                      _stat('PACE', Formatters.pace(_parsed!.avgPaceSecPerKm, state.units, withUnit: false), p.textPrimary),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _stat('GAP', Formatters.pace(_parsed!.gapSecPerKm, state.units, withUnit: false), AppColors.cyan),
                      _stat('ELEV GAIN', '+${Formatters.elevation(_parsed!.elevationGainM, state.units)}', AppColors.emerald),
                      _stat('POINTS', '${_parsed!.points.length}', p.textSecondary),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _saving ? null : _saveImport,
              icon: const Icon(Icons.check_rounded),
              label: const Text('Save to Feed & Analyze'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _stat(String label, String val, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(
          val,
          style: AppTheme.tabular(
            TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: color),
          ),
        ),
      ],
    );
  }
}
