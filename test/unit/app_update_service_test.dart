import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaden/core/providers/update_provider.dart';
import 'package:kaden/core/services/app_update_service.dart';

class _FakeUpdateClient implements UpdatePlatformClient {
  InstalledAppInfo installed = const InstalledAppInfo(
    versionName: '2.1.0',
    versionCode: 3,
    supportedAbis: ['arm64-v8a', 'armeabi-v7a'],
  );
  AppUpdateInfo? latest;
  Object? fetchError;
  DateTime? lastCheck;
  String? dismissedTag;
  int fetchCalls = 0;
  int downloadCalls = 0;
  int installCalls = 0;
  int openUrlCalls = 0;
  ApkInstallResult installResult = ApkInstallResult.launched;
  String downloadedPath = '/tmp/fake_kaden.apk';

  _FakeUpdateClient({
    this.latest,
    this.fetchError,
    this.lastCheck,
  });

  @override
  Future<InstalledAppInfo> getInstalledInfo() async => installed;

  @override
  Future<AppUpdateInfo?> fetchLatestRelease(List<String> supportedAbis) async {
    fetchCalls++;
    if (fetchError != null) throw fetchError!;
    return latest;
  }

  @override
  Future<String> downloadApk(
    AppUpdateInfo info,
    void Function(double progress) onProgress,
  ) async {
    downloadCalls++;
    onProgress(0.5);
    onProgress(1.0);
    return downloadedPath;
  }

  @override
  Future<ApkInstallResult> installApk(String filePath) async {
    installCalls++;
    return installResult;
  }

  @override
  Future<bool> openUrl(String url) async {
    openUrlCalls++;
    return true;
  }

  @override
  Future<DateTime?> getLastCheckTime() async => lastCheck;

  @override
  Future<void> setLastCheckTime(DateTime time) async {
    lastCheck = time;
  }

  @override
  Future<String?> getDismissedTag() async => dismissedTag;

  @override
  Future<void> setDismissedTag(String tag) async {
    dismissedTag = tag;
  }
}

AppUpdateInfo _sampleRelease({
  String tag = 'v2.2.0',
  String version = '2.2.0',
  String? apkUrl = 'https://example.com/Kaden-v2.2.0-arm64-v8a.apk',
}) {
  return AppUpdateInfo(
    latestVersion: version,
    tagName: tag,
    releaseName: 'Kaden $tag',
    changelog: '- Better GPS locking\n- Native in-app updates',
    apkDownloadUrl: apkUrl,
    apkFileName: 'Kaden-$tag-arm64-v8a.apk',
    apkSizeBytes: 21 * 1024 * 1024,
    releasePageUrl: 'https://github.com/jackyjeky/kaden/releases/tag/$tag',
  );
}

void main() {
  group('SemVer & ABI asset selection', () {
    test('SemVer.isNewer compares prefixes, build metadata, and prereleases', () {
      expect(SemVer.isNewer('v2.2.0', '2.1.0'), isTrue);
      expect(SemVer.isNewer('V3.0.0', '2.9.9'), isTrue);
      expect(SemVer.isNewer('2.1.1+5', '2.1.0+9'), isTrue);
      expect(SemVer.isNewer('2.1.0', '2.1.0'), isFalse);
      expect(SemVer.isNewer('2.0.0', '2.1.0'), isFalse);
      expect(SemVer.isNewer('2.2.0-rc.1', '2.1.0'), isTrue);
      expect(SemVer.isNewer('2.2.0', '2.2.0-rc.1'), isTrue);
      expect(SemVer.isNewer('2.2.0-rc.2', '2.2.0-rc.1'), isTrue);
      expect(SemVer.isNewer('2.2.0-rc.1', '2.2.0'), isFalse);
    });

    test('selectBestApkAsset prefers device ABI, then universal, then any apk', () {
      final assets = [
        {
          'name': 'SHA256SUMS.txt',
          'browser_download_url': 'https://example.com/SHA256SUMS.txt',
          'size': 256,
        },
        {
          'name': 'Kaden-v2.2.0-universal.apk',
          'browser_download_url': 'https://example.com/universal.apk',
          'size': 58000000,
        },
        {
          'name': 'Kaden-v2.2.0-arm64-v8a.apk',
          'browser_download_url': 'https://example.com/arm64.apk',
          'size': 21000000,
        },
        {
          'name': 'Kaden-v2.2.0-x86_64.apk',
          'browser_download_url': 'https://example.com/x86_64.apk',
          'size': 22000000,
        },
      ];

      expect(
        AppUpdateInfo.selectBestApkAsset(assets, ['arm64-v8a', 'armeabi-v7a'])
            ?.fileName,
        'Kaden-v2.2.0-arm64-v8a.apk',
      );
      expect(
        AppUpdateInfo.selectBestApkAsset(assets, ['mips64'])?.fileName,
        'Kaden-v2.2.0-universal.apk',
      );
      expect(
        AppUpdateInfo.selectBestApkAsset([
          {
            'name': 'Kaden-custom.apk',
            'browser_download_url': 'https://example.com/custom.apk',
            'size': 1000,
          }
        ], ['arm64-v8a'])?.fileName,
        'Kaden-custom.apk',
      );
      expect(
        AppUpdateInfo.selectBestApkAsset([assets.first], ['arm64-v8a']),
        isNull,
      );
    });
  });

  group('AppUpdateNotifier', () {
    test('silent check throttles within 24 hours; manual check bypasses throttle', () async {
      final client = _FakeUpdateClient(
        latest: _sampleRelease(),
        lastCheck: DateTime.now().subtract(const Duration(hours: 2)),
      );
      final container = ProviderContainer(
        overrides: [updateClientProvider.overrideWithValue(client)],
      );
      addTearDown(container.dispose);

      final notifier = container.read(appUpdateProvider.notifier);
      await notifier.checkForUpdate(manual: false);
      expect(client.fetchCalls, 0);
      expect(container.read(appUpdateProvider).phase, UpdatePhase.idle);

      await notifier.checkForUpdate(manual: true);
      expect(client.fetchCalls, 1);
      expect(container.read(appUpdateProvider).phase, UpdatePhase.available);
      expect(container.read(appUpdateProvider).showBanner, isTrue);
    });

    test('dismiss hides banner and downloadAndInstall handles permission retry', () async {
      final client = _FakeUpdateClient(latest: _sampleRelease())
        ..installResult = ApkInstallResult.needsPermission;
      final container = ProviderContainer(
        overrides: [updateClientProvider.overrideWithValue(client)],
      );
      addTearDown(container.dispose);

      final notifier = container.read(appUpdateProvider.notifier);
      await notifier.checkForUpdate(manual: true);
      expect(container.read(appUpdateProvider).showBanner, isTrue);

      await notifier.downloadAndInstall();
      expect(client.downloadCalls, 1);
      expect(client.installCalls, 1);
      expect(
        container.read(appUpdateProvider).phase,
        UpdatePhase.needsInstallPermission,
      );

      // Simulate user granting install permission and retrying
      client.installResult = ApkInstallResult.launched;
      await notifier.downloadAndInstall();
      expect(client.installCalls, 2);
      expect(
        container.read(appUpdateProvider).phase,
        UpdatePhase.readyToInstall,
      );

      await notifier.dismissCurrentUpdate();
      expect(container.read(appUpdateProvider).showBanner, isFalse);
    });

    test('offline and 403 rate-limit errors stay silent on background check', () async {
      final offlineClient = _FakeUpdateClient(
        fetchError: const UpdateOfflineException(),
      );
      final c1 = ProviderContainer(
        overrides: [updateClientProvider.overrideWithValue(offlineClient)],
      );
      addTearDown(c1.dispose);

      await c1.read(appUpdateProvider.notifier).checkForUpdate(manual: false);
      expect(c1.read(appUpdateProvider).phase, UpdatePhase.idle);
      expect(c1.read(appUpdateProvider).message, isNull);

      await c1.read(appUpdateProvider.notifier).checkForUpdate(manual: true);
      expect(c1.read(appUpdateProvider).phase, UpdatePhase.error);
      expect(c1.read(appUpdateProvider).message, contains('No internet'));

      final limitClient = _FakeUpdateClient(
        fetchError: const UpdateRateLimitedException(),
      );
      final c2 = ProviderContainer(
        overrides: [updateClientProvider.overrideWithValue(limitClient)],
      );
      addTearDown(c2.dispose);

      await c2.read(appUpdateProvider.notifier).checkForUpdate(manual: true);
      expect(c2.read(appUpdateProvider).phase, UpdatePhase.error);
      expect(c2.read(appUpdateProvider).message, contains('rate limit'));
    });
  });
}
