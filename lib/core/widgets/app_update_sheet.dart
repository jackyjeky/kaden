import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../providers/update_provider.dart';
import '../theme/kaden_colors.dart';
import '../theme/kaden_typography.dart';

/// OLED dark/light bottom sheet showing update version diff, changelog,
/// live APK download progress, and native Android install actions.
class AppUpdateSheet extends ConsumerWidget {
  const AppUpdateSheet({super.key});

  String _sizeLabel(int bytes) {
    if (bytes <= 0) return '';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = KadenPalette.of(context);
    final update = ref.watch(appUpdateProvider);
    final notifier = ref.read(appUpdateProvider.notifier);
    final info = update.info;
    final downloading = update.phase == UpdatePhase.downloading;
    final pct = (update.downloadProgress * 100).round().clamp(0, 100);
    final hasApk = update.downloadedPath != null;

    final primaryLabel = switch (update.phase) {
      UpdatePhase.downloading => 'Downloading $pct%',
      UpdatePhase.needsInstallPermission => 'Install APK',
      UpdatePhase.readyToInstall => 'Install Again',
      _ => hasApk ? 'Install APK' : 'Download & Install',
    };

    return SafeArea(
      top: false,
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
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: p.accentSoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.system_update_rounded,
                    color: KadenColors.primaryOrange,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Update Available',
                        style: KadenTypography.cardTitle(p.textPrimary),
                      ),
                      if (info != null)
                        Text(
                          info.releaseName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: KadenTypography.bodyMuted(p.textSecondary),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Current -> Latest pill row
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _versionPill(
                  p,
                  'Current v${update.installedVersion}',
                  accent: false,
                ),
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: p.textSecondary,
                ),
                _versionPill(
                  p,
                  'Latest v${info?.latestVersion ?? '-'}',
                  accent: true,
                ),
              ],
            ),
            if (info?.apkFileName != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.android_rounded,
                    size: 16,
                    color: p.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      info!.apkFileName!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: p.textSecondary,
                      ),
                    ),
                  ),
                  if (info.apkSizeBytes > 0) ...[
                    const SizedBox(width: 8),
                    Text(
                      _sizeLabel(info.apkSizeBytes),
                      style: KadenTypography.tabular(
                        TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
            if (info != null && info.changelog.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxHeight: 160),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.border, width: 1),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    info.changelog,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: p.textPrimary,
                    ),
                  ),
                ),
              ),
            ],
            if (downloading) ...[
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: update.downloadProgress > 0
                      ? update.downloadProgress
                      : null,
                  minHeight: 7,
                  backgroundColor: p.surfaceElevated,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    KadenColors.primaryOrange,
                  ),
                ),
              ),
            ],
            if (update.message != null && update.message!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: update.phase == UpdatePhase.needsInstallPermission
                      ? p.accentSoft
                      : p.surfaceElevated,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: update.phase == UpdatePhase.needsInstallPermission
                        ? KadenColors.primaryOrange
                        : p.border,
                  ),
                ),
                child: Text(
                  update.message!,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                key: const Key('update_download_install_button'),
                onPressed: downloading ? null : notifier.downloadAndInstall,
                icon: downloading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.download_rounded, size: 18),
                label: Text(
                  primaryLabel,
                  style: KadenTypography.tabular(
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: notifier.openReleasePage,
                    child: const Text('View on GitHub'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: downloading
                        ? null
                        : () async {
                            await notifier.dismissCurrentUpdate();
                            if (context.mounted) Navigator.of(context).pop();
                          },
                    child: const Text('Later'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _versionPill(KadenPalette p, String label, {required bool accent}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: accent ? KadenColors.primaryOrange : p.surfaceElevated,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: accent ? KadenColors.primaryOrange : p.border,
          width: 1,
        ),
      ),
      child: Text(
        label,
        style: KadenTypography.tabular(
          TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: accent ? Colors.white : p.textPrimary,
          ),
        ),
      ),
    );
  }
}
