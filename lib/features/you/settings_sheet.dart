import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/models/app_settings.dart';
import '../../core/providers/kaden_providers.dart';
import '../../core/providers/update_provider.dart';
import '../../core/services/gpx_service.dart';
import '../../core/theme/kaden_colors.dart';
import '../../core/theme/kaden_typography.dart';
import '../../core/widgets/app_update_sheet.dart';

class SettingsSheet extends ConsumerStatefulWidget {
  const SettingsSheet({super.key});

  @override
  ConsumerState<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends ConsumerState<SettingsSheet> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) ref.read(appUpdateProvider.notifier).loadInstalledInfo();
    });
  }

  Future<void> _checkForUpdates() async {
    final notifier = ref.read(appUpdateProvider.notifier);
    final current = ref.read(appUpdateProvider);
    if (current.hasUpdate && current.phase != UpdatePhase.error) {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => const AppUpdateSheet(),
      );
      return;
    }

    await notifier.checkForUpdate(manual: true);
    if (!mounted) return;
    final next = ref.read(appUpdateProvider);
    if (next.phase == UpdatePhase.available && next.info != null) {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => const AppUpdateSheet(),
      );
    } else if (next.message != null && next.message!.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(next.message!)),
      );
    }
  }

  Future<void> _loadSampleRun() async {
    setState(() => _busy = true);
    try {
      await KadenDataActions(ref).loadSampleDataset();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sample runs, routes & shoes loaded.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportJsonBackup() async {
    setState(() => _busy = true);
    try {
      final json = await KadenDataActions(ref).exportBackupJson();
      final bytes = utf8.encode(json);
      await SharePlus.instance.share(
        ShareParams(
          text: 'Kaden local JSON backup',
          files: [
            XFile.fromData(
              bytes,
              mimeType: 'application/json',
              name: 'kaden_backup.json',
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup export failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreJsonBackup() async {
    setState(() => _busy = true);
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (files.isEmpty) return;
      final bytes = await files.first.readAsBytes();
      final jsonStr = utf8.decode(bytes);
      await KadenDataActions(ref).restoreBackupJson(jsonStr);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup restored successfully.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Restore failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importGpxActivity() async {
    setState(() => _busy = true);
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['gpx', 'xml'],
      );
      if (files.isEmpty) return;
      final bytes = await files.first.readAsBytes();
      final xml = utf8.decode(bytes);
      final settings = ref.read(settingsProvider);
      final act = GpxService.importActivityGpx(
        xml,
        fallbackTitle: files.first.name.replaceAll('.gpx', ''),
        weightKg: settings.weightKg,
        shoeId: settings.defaultShoeId,
      );
      await ref.read(activitiesProvider.notifier).save(act);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Imported GPX run: ${act.title}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('GPX import failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = KadenPalette.of(context);
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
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
            Text('Settings', style: KadenTypography.cardTitle(p.textPrimary)),
            const SizedBox(height: 16),
            Text('APPEARANCE', style: KadenTypography.statLabel(p.textSecondary)),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<KadenThemeMode>(
                key: const Key('theme_mode_segment'),
                segments: const [
                  ButtonSegment(
                    value: KadenThemeMode.dark,
                    icon: Icon(Icons.dark_mode_outlined, size: 16),
                    label: Text('Dark'),
                  ),
                  ButtonSegment(
                    value: KadenThemeMode.light,
                    icon: Icon(Icons.light_mode_outlined, size: 16),
                    label: Text('Light'),
                  ),
                ],
                selected: {settings.themeMode},
                onSelectionChanged: (sel) => notifier.setThemeMode(sel.first),
              ),
            ),
            const SizedBox(height: 16),
            Text('UNITS', style: KadenTypography.statLabel(p.textSecondary)),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<DistanceUnit>(
                segments: const [
                  ButtonSegment(value: DistanceUnit.km, label: Text('Kilometers')),
                  ButtonSegment(value: DistanceUnit.mi, label: Text('Miles')),
                ],
                selected: {settings.unit},
                onSelectionChanged: (sel) => notifier.setUnit(sel.first),
              ),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Auto-Pause',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              subtitle: const Text('Pause moving time when stationary'),
              value: settings.autoPauseEnabled,
              onChanged: notifier.setAutoPause,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Audio Split Cues',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              subtitle: const Text('Speak pace at each kilometer or mile'),
              value: settings.audioCuesEnabled,
              onChanged: notifier.setAudioCues,
            ),
            const Divider(height: 24),
            Text('LOCAL DATA & PORTABILITY',
                style: KadenTypography.statLabel(p.textSecondary)),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                key: const Key('load_sample_run_button'),
                onPressed: _busy ? null : _loadSampleRun,
                icon: const Icon(Icons.auto_graph_rounded, size: 18),
                label: const Text('Load Sample Run'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _busy ? null : _importGpxActivity,
                icon: const Icon(Icons.upload_file_rounded, size: 18),
                label: const Text('Import .gpx Activity'),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _exportJsonBackup,
                    icon: const Icon(Icons.download_rounded, size: 16),
                    label: const Text('Export JSON'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _restoreJsonBackup,
                    icon: const Icon(Icons.restore_rounded, size: 16),
                    label: const Text('Restore JSON'),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Text(
              'APP UPDATES',
              style: KadenTypography.statLabel(p.textSecondary),
            ),
            const SizedBox(height: 8),
            Consumer(
              builder: (context, ref, _) {
                final update = ref.watch(appUpdateProvider);
                final isChecking = update.phase == UpdatePhase.checking;
                final hasUpdate =
                    update.hasUpdate && update.info != null;
                final statusText = switch (update.phase) {
                  UpdatePhase.checking => 'Checking GitHub Releases…',
                  UpdatePhase.available =>
                    'v${update.info!.latestVersion} is ready to install',
                  UpdatePhase.downloading =>
                    'Downloading v${update.info!.latestVersion}…',
                  UpdatePhase.readyToInstall => 'Installer launched',
                  UpdatePhase.needsInstallPermission =>
                    'Grant install permission to finish',
                  UpdatePhase.upToDate => 'Up to date',
                  UpdatePhase.error => update.message ?? 'Update check failed',
                  UpdatePhase.idle => 'Checks GitHub Releases daily',
                };
                final buttonLabel = hasUpdate
                    ? 'View Update v${update.info!.latestVersion}'
                    : (isChecking ? 'Checking…' : 'Check for Updates');

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'v${update.installedVersion}',
                          style: KadenTypography.tabular(
                            TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            statusText,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: hasUpdate
                                  ? KadenColors.primaryOrange
                                  : p.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: hasUpdate
                          ? ElevatedButton.icon(
                              key: const Key('check_for_updates_button'),
                              onPressed: isChecking ? null : _checkForUpdates,
                              icon: const Icon(
                                Icons.system_update_rounded,
                                size: 18,
                              ),
                              label: Text(buttonLabel),
                            )
                          : OutlinedButton.icon(
                              key: const Key('check_for_updates_button'),
                              onPressed: isChecking ? null : _checkForUpdates,
                              icon: isChecking
                                  ? const SizedBox(
                                      width: 15,
                                      height: 15,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.system_update_alt_rounded,
                                      size: 18,
                                    ),
                              label: Text(buttonLabel),
                            ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 14),
            Center(
              child: Text(
                'Kaden · 100% Free, Offline-First & Zero Cloud',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: KadenColors.mutedSlate.withValues(alpha: 0.9),
                ),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}
