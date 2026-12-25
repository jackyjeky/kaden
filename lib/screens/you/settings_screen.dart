import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import '../../models/athlete.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../activity/import_gpx_screen.dart';
import '../auth_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _editHrZones(BuildContext context, VoltRunState state) {
    final maxCtrl = TextEditingController(text: '${state.settings.maxHr}');
    final restCtrl = TextEditingController(text: '${state.settings.restingHr}');
    final thrCtrl = TextEditingController(
      text: '${state.settings.thresholdPaceSecPerKm}',
    );
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Heart Rate & Threshold'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: maxCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Max HR (bpm)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: restCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Resting HR (bpm)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: thrCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Threshold Pace (sec/km)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              await state.updateSettings(
                state.settings.copyWith(
                  maxHr: (int.tryParse(maxCtrl.text) ?? 192).clamp(140, 220),
                  restingHr: (int.tryParse(restCtrl.text) ?? 50).clamp(30, 100),
                  thresholdPaceSecPerKm:
                      (int.tryParse(thrCtrl.text) ?? 272).clamp(180, 500),
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _addPrivacyZone(BuildContext context, VoltRunState state) {
    final nameCtrl = TextEditingController(text: 'Office');
    double radius = 400;
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('Add Privacy Zone'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Zone Name'),
              ),
              const SizedBox(height: 12),
              Text('Masking Radius: ${radius.round()} m'),
              Slider(
                value: radius,
                min: 200,
                max: 1000,
                divisions: 8,
                activeColor: AppColors.volt,
                onChanged: (v) => setDialog(() => radius = v),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final next = [
                  ...state.settings.privacyZones,
                  PrivacyZone(
                    id: 'pz_${DateTime.now().microsecondsSinceEpoch}',
                    name: nameCtrl.text.trim().isEmpty ? 'Zone' : nameCtrl.text.trim(),
                    lat: -6.2186,
                    lng: 106.8020,
                    radiusMeters: radius,
                    enabled: true,
                  ),
                ];
                await state.updateSettings(state.settings.copyWith(privacyZones: next));
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Add'),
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
    final s = state.settings;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          _section('APPEARANCE & UNITS', p),
          Card(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Appearance', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      const SizedBox(height: 8),
                      SegmentedButton<AppThemeMode>(
                        segments: const [
                          ButtonSegment(value: AppThemeMode.dark, label: Text('Dark')),
                          ButtonSegment(value: AppThemeMode.light, label: Text('Light')),
                          ButtonSegment(value: AppThemeMode.system, label: Text('Auto')),
                        ],
                        selected: {s.themeMode},
                        onSelectionChanged: (sel) => state.updateSettings(
                          s.copyWith(themeMode: sel.first),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: p.border),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Measurement Units', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      const SizedBox(height: 8),
                      SegmentedButton<UnitSystem>(
                        segments: const [
                          ButtonSegment(value: UnitSystem.metric, label: Text('km')),
                          ButtonSegment(value: UnitSystem.imperial, label: Text('mi')),
                        ],
                        selected: {s.units},
                        onSelectionChanged: (sel) => state.updateSettings(
                          s.copyWith(units: sel.first),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          _section('TRAINING & RECORDING', p),
          Card(
            child: Column(
              children: [
                ListTile(
                  title: const Text('Heart Rate & Threshold Pace', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('Max ${s.maxHr} bpm · Rest ${s.restingHr} bpm · Threshold ${s.thresholdPaceSecPerKm}s/km'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _editHrZones(context, state),
                ),
                Divider(height: 1, color: p.border),
                SwitchListTile(
                  title: const Text('Auto-Pause', style: TextStyle(fontWeight: FontWeight.w700)),
                  value: s.autoPause,
                  activeThumbColor: AppColors.volt,
                  onChanged: (v) => state.updateSettings(s.copyWith(autoPause: v)),
                ),
                Divider(height: 1, color: p.border),
                SwitchListTile(
                  title: const Text('Audio Split Cues', style: TextStyle(fontWeight: FontWeight.w700)),
                  value: s.audioCues,
                  activeThumbColor: AppColors.volt,
                  onChanged: (v) => state.updateSettings(s.copyWith(audioCues: v)),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _section('PRIVACY ZONES', p)),
              TextButton.icon(
                onPressed: () => _addPrivacyZone(context, state),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Add'),
              ),
            ],
          ),
          Card(
            child: Column(
              children: [
                for (final z in s.privacyZones)
                  SwitchListTile(
                    title: Text(z.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('Hides ${z.radiusMeters.round()}m around start/end'),
                    value: z.enabled,
                    activeThumbColor: AppColors.volt,
                    onChanged: (v) {
                      final next = s.privacyZones
                          .map((item) => item.id == z.id ? item.copyWith(enabled: v) : item)
                          .toList();
                      state.updateSettings(s.copyWith(privacyZones: next));
                    },
                  ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          _section('DATA & ACCOUNT', p),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.upload_file_rounded, color: p.accent),
                  title: const Text('Import GPX / TCX'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(builder: (_) => const ImportGpxScreen()),
                  ),
                ),
                Divider(height: 1, color: p.border),
                ListTile(
                  leading: Icon(Icons.data_object_rounded, color: p.accent),
                  title: const Text('Export All Data (JSON)'),
                  trailing: const Icon(Icons.share_outlined),
                  onTap: () async {
                    await SharePlus.instance.share(
                      ShareParams(
                        text: state.exportAllJson(),
                        subject: 'voltrun_backup.json',
                      ),
                    );
                  },
                ),
                Divider(height: 1, color: p.border),
                ListTile(
                  leading: const Icon(Icons.refresh_rounded, color: AppColors.amber),
                  title: const Text('Reset Demo Data'),
                  onTap: () async {
                    await state.resetDemoData();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Demo dataset restored.')),
                      );
                    }
                  },
                ),
                Divider(height: 1, color: p.border),
                ListTile(
                  leading: const Icon(Icons.logout_rounded, color: AppColors.coral),
                  title: const Text('Sign Out / Switch Account',
                      style: TextStyle(color: AppColors.coral)),
                  onTap: () async {
                    await state.signOut();
                    if (!context.mounted) return;
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute<void>(builder: (_) => const AuthScreen()),
                      (_) => false,
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(String text, VoltPalette p) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 6),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.1,
            color: p.textTertiary,
          ),
        ),
      );
}
