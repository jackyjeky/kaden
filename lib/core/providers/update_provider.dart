import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/app_update_service.dart';

final updateClientProvider = Provider<UpdatePlatformClient>(
  (ref) => DefaultUpdatePlatformClient(),
);

enum UpdatePhase {
  idle,
  checking,
  upToDate,
  available,
  downloading,
  readyToInstall,
  needsInstallPermission,
  error,
}

class AppUpdateState {
  final UpdatePhase phase;
  final String installedVersion;
  final AppUpdateInfo? info;
  final double downloadProgress;
  final String? downloadedPath;
  final String? message;
  final String? dismissedTag;

  const AppUpdateState({
    this.phase = UpdatePhase.idle,
    this.installedVersion = kKadenFallbackVersion,
    this.info,
    this.downloadProgress = 0.0,
    this.downloadedPath,
    this.message,
    this.dismissedTag,
  });

  bool get showBanner =>
      info != null &&
      dismissedTag != info!.tagName &&
      (phase == UpdatePhase.available ||
          phase == UpdatePhase.downloading ||
          phase == UpdatePhase.needsInstallPermission);

  bool get hasUpdate => info != null && phase != UpdatePhase.upToDate;

  AppUpdateState copyWith({
    UpdatePhase? phase,
    String? installedVersion,
    Object? info = _unset,
    double? downloadProgress,
    Object? downloadedPath = _unset,
    Object? message = _unset,
    Object? dismissedTag = _unset,
  }) {
    return AppUpdateState(
      phase: phase ?? this.phase,
      installedVersion: installedVersion ?? this.installedVersion,
      info: identical(info, _unset) ? this.info : info as AppUpdateInfo?,
      downloadProgress: downloadProgress ?? this.downloadProgress,
      downloadedPath: identical(downloadedPath, _unset)
          ? this.downloadedPath
          : downloadedPath as String?,
      message: identical(message, _unset) ? this.message : message as String?,
      dismissedTag: identical(dismissedTag, _unset)
          ? this.dismissedTag
          : dismissedTag as String?,
    );
  }
}

const Object _unset = Object();

class AppUpdateNotifier extends Notifier<AppUpdateState> {
  static const Duration _silentThrottle = Duration(hours: 24);
  bool _checking = false;

  @override
  AppUpdateState build() => const AppUpdateState();

  UpdatePlatformClient get _client => ref.read(updateClientProvider);

  Future<void> loadInstalledInfo() async {
    try {
      final info = await _client.getInstalledInfo();
      final dismissed = await _client.getDismissedTag();
      state = state.copyWith(
        installedVersion: info.versionName,
        dismissedTag: dismissed,
      );
    } catch (_) {
      // Keep fallback version when platform channel is unavailable.
    }
  }

  Future<void> checkForUpdate({bool manual = false}) async {
    if (_checking) return;
    _checking = true;
    try {
      final installed = await _client.getInstalledInfo();
      final dismissed = await _client.getDismissedTag();

      if (!manual) {
        final last = await _client.getLastCheckTime();
        if (last != null &&
            DateTime.now().difference(last) < _silentThrottle) {
          state = state.copyWith(
            installedVersion: installed.versionName,
            dismissedTag: dismissed,
          );
          return;
        }
      } else {
        state = state.copyWith(
          phase: UpdatePhase.checking,
          installedVersion: installed.versionName,
          dismissedTag: dismissed,
          message: null,
        );
      }

      final latest = await _client.fetchLatestRelease(installed.supportedAbis);
      await _client.setLastCheckTime(DateTime.now());

      if (latest == null) {
        state = state.copyWith(
          phase: manual ? UpdatePhase.error : UpdatePhase.idle,
          installedVersion: installed.versionName,
          dismissedTag: dismissed,
          message: manual ? 'Could not read latest release from GitHub.' : null,
        );
        return;
      }

      if (SemVer.isNewer(latest.latestVersion, installed.versionName)) {
        state = state.copyWith(
          phase: UpdatePhase.available,
          installedVersion: installed.versionName,
          dismissedTag: dismissed,
          info: latest,
          downloadedPath:
              state.info?.tagName == latest.tagName ? state.downloadedPath : null,
          downloadProgress: 0.0,
          message: null,
        );
      } else {
        state = state.copyWith(
          phase: UpdatePhase.upToDate,
          installedVersion: installed.versionName,
          dismissedTag: dismissed,
          info: null,
          downloadedPath: null,
          message: manual ? 'You are on the latest version.' : null,
        );
      }
    } on UpdateRateLimitedException {
      if (manual) {
        state = state.copyWith(
          phase: UpdatePhase.error,
          message: 'GitHub API rate limit reached. Try again later.',
        );
      }
    } on UpdateOfflineException {
      if (manual) {
        state = state.copyWith(
          phase: UpdatePhase.error,
          message: 'No internet connection. Check updates when online.',
        );
      } else {
        state = state.copyWith(phase: UpdatePhase.idle, message: null);
      }
    } catch (_) {
      if (manual) {
        state = state.copyWith(
          phase: UpdatePhase.error,
          message: 'Update check failed. Try again later.',
        );
      }
    } finally {
      _checking = false;
    }
  }

  Future<void> downloadAndInstall() async {
    final info = state.info;
    if (info == null) return;
    if (info.apkDownloadUrl == null || info.apkDownloadUrl!.isEmpty) {
      await _client.openUrl(info.releasePageUrl);
      return;
    }

    try {
      String? filePath = state.downloadedPath;
      final alreadyExists =
          filePath != null && await File(filePath).exists();

      if (!alreadyExists) {
        state = state.copyWith(
          phase: UpdatePhase.downloading,
          downloadProgress: 0.0,
          message: null,
        );
        filePath = await _client.downloadApk(info, (progress) {
          state = state.copyWith(
            phase: UpdatePhase.downloading,
            downloadProgress: progress,
          );
        });
      }

      final result = await _client.installApk(filePath);
      switch (result) {
        case ApkInstallResult.launched:
          state = state.copyWith(
            phase: UpdatePhase.readyToInstall,
            downloadedPath: filePath,
            downloadProgress: 1.0,
            message: 'Installer opened. Follow Android prompts to finish.',
          );
        case ApkInstallResult.needsPermission:
          state = state.copyWith(
            phase: UpdatePhase.needsInstallPermission,
            downloadedPath: filePath,
            downloadProgress: 1.0,
            message:
                "Allow 'Install unknown apps' for Kaden in Android Settings, then tap Install APK.",
          );
        case ApkInstallResult.unsupported:
          await _client.openUrl(info.releasePageUrl);
          state = state.copyWith(
            phase: UpdatePhase.available,
            downloadedPath: filePath,
            message: 'Opened GitHub Release page in browser.',
          );
        case ApkInstallResult.failed:
          state = state.copyWith(
            phase: UpdatePhase.error,
            downloadedPath: filePath,
            message: 'Could not launch APK installer. Try View on GitHub.',
          );
      }
    } catch (_) {
      state = state.copyWith(
        phase: UpdatePhase.error,
        message: 'APK download failed. Check your connection or view on GitHub.',
      );
    }
  }

  Future<void> dismissCurrentUpdate() async {
    final tag = state.info?.tagName;
    if (tag == null) return;
    await _client.setDismissedTag(tag);
    state = state.copyWith(dismissedTag: tag);
  }

  Future<void> openReleasePage() async {
    await _client.openUrl(state.info?.releasePageUrl ?? kKadenReleasesPageUrl);
  }
}

final appUpdateProvider =
    NotifierProvider<AppUpdateNotifier, AppUpdateState>(AppUpdateNotifier.new);
