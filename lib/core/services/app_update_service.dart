import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String kKadenFallbackVersion = '2.1.2';
const String kKadenLatestReleaseApiUrl =
    'https://api.github.com/repos/jackyjeky/kaden/releases/latest';
const String kKadenReleasesPageUrl =
    'https://github.com/jackyjeky/kaden/releases/latest';

class UpdateRateLimitedException implements Exception {
  const UpdateRateLimitedException();
}

class UpdateOfflineException implements Exception {
  const UpdateOfflineException();
}

/// Numeric SemVer comparison supporting optional leading `v`/`V`, `+build`
/// metadata, and `-prerelease` suffixes (`2.2.0 > 2.2.0-rc.1 > 2.1.0`).
class SemVer {
  SemVer._();

  static bool isNewer(String latest, String installed) {
    final l = _ParsedVersion.parse(latest);
    final c = _ParsedVersion.parse(installed);
    if (l == null || c == null) return false;
    return l.compareTo(c) > 0;
  }
}

class _ParsedVersion implements Comparable<_ParsedVersion> {
  final int major;
  final int minor;
  final int patch;
  final List<String> prerelease;

  const _ParsedVersion(this.major, this.minor, this.patch, this.prerelease);

  static _ParsedVersion? parse(String raw) {
    var s = raw.trim();
    if (s.startsWith('v') || s.startsWith('V')) s = s.substring(1);
    final plusIdx = s.indexOf('+');
    if (plusIdx >= 0) s = s.substring(0, plusIdx);
    if (s.isEmpty) return null;

    final dashIdx = s.indexOf('-');
    final core = dashIdx >= 0 ? s.substring(0, dashIdx) : s;
    final pre = dashIdx >= 0
        ? s
            .substring(dashIdx + 1)
            .split('.')
            .where((part) => part.isNotEmpty)
            .toList()
        : const <String>[];

    final parts = core.split('.');
    if (parts.isEmpty) return null;
    final maj = int.tryParse(parts[0]);
    final min = parts.length > 1 ? int.tryParse(parts[1]) : 0;
    final pat = parts.length > 2 ? int.tryParse(parts[2]) : 0;
    if (maj == null || min == null || pat == null) return null;
    return _ParsedVersion(maj, min, pat, pre);
  }

  @override
  int compareTo(_ParsedVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    if (patch != other.patch) return patch.compareTo(other.patch);
    if (prerelease.isEmpty && other.prerelease.isEmpty) return 0;
    if (prerelease.isEmpty) return 1; // stable > prerelease
    if (other.prerelease.isEmpty) return -1;

    final len = prerelease.length < other.prerelease.length
        ? prerelease.length
        : other.prerelease.length;
    for (int i = 0; i < len; i++) {
      final a = prerelease[i];
      final b = other.prerelease[i];
      if (a == b) continue;
      final ai = int.tryParse(a);
      final bi = int.tryParse(b);
      if (ai != null && bi != null) return ai.compareTo(bi);
      if (ai != null) return -1; // numeric < non-numeric per SemVer 11
      if (bi != null) return 1;
      return a.compareTo(b);
    }
    return prerelease.length.compareTo(other.prerelease.length);
  }
}

class InstalledAppInfo {
  final String versionName;
  final int versionCode;
  final List<String> supportedAbis;

  const InstalledAppInfo({
    required this.versionName,
    this.versionCode = 1,
    this.supportedAbis = const [],
  });
}

class ReleaseAssetPick {
  final String url;
  final String fileName;
  final int sizeBytes;

  const ReleaseAssetPick({
    required this.url,
    required this.fileName,
    this.sizeBytes = 0,
  });
}

class AppUpdateInfo {
  final String latestVersion;
  final String tagName;
  final String releaseName;
  final String changelog;
  final String? apkDownloadUrl;
  final String? apkFileName;
  final int apkSizeBytes;
  final String releasePageUrl;
  final DateTime? publishedAt;

  const AppUpdateInfo({
    required this.latestVersion,
    required this.tagName,
    required this.releaseName,
    required this.changelog,
    this.apkDownloadUrl,
    this.apkFileName,
    this.apkSizeBytes = 0,
    required this.releasePageUrl,
    this.publishedAt,
  });

  /// Selects the best APK asset for the device's supported ABIs:
  /// first matching ABI (`arm64-v8a`, `armeabi-v7a`, `x86_64`), then
  /// `universal`, then any `.apk`.
  static ReleaseAssetPick? selectBestApkAsset(
    List<Map<String, dynamic>> assets,
    List<String> supportedAbis,
  ) {
    final apks = <ReleaseAssetPick>[];
    for (final raw in assets) {
      final url = raw['browser_download_url'] as String?;
      final name = raw['name'] as String?;
      if (url == null || url.isEmpty || name == null || name.isEmpty) continue;
      if (!name.toLowerCase().endsWith('.apk')) continue;
      final size = (raw['size'] as num?)?.toInt() ?? 0;
      apks.add(ReleaseAssetPick(url: url, fileName: name, sizeBytes: size));
    }
    if (apks.isEmpty) return null;

    for (final abi in supportedAbis) {
      final needle = abi.toLowerCase();
      for (final asset in apks) {
        if (asset.fileName.toLowerCase().contains(needle)) return asset;
      }
    }
    for (final asset in apks) {
      if (asset.fileName.toLowerCase().contains('universal')) return asset;
    }
    return apks.first;
  }

  static AppUpdateInfo? fromGitHubJson(
    Map<String, dynamic> json,
    List<String> supportedAbis,
  ) {
    final rawTag = (json['tag_name'] as String?)?.trim() ?? '';
    if (rawTag.isEmpty) return null;
    final cleanVersion =
        rawTag.replaceFirst(RegExp(r'^[vV]'), '').trim();
    final releaseName = ((json['name'] as String?)?.trim().isNotEmpty ?? false)
        ? (json['name'] as String).trim()
        : 'Kaden $rawTag';
    final pageUrl =
        ((json['html_url'] as String?)?.trim().isNotEmpty ?? false)
            ? (json['html_url'] as String).trim()
            : kKadenReleasesPageUrl;
    final rawBody = (json['body'] as String?) ?? '';
    final lines = rawBody.split('\n').take(10).join('\n').trim();
    final changelog = lines.length > 600 ? '${lines.substring(0, 600)}…' : lines;

    final rawAssets = json['assets'];
    final assetMaps = <Map<String, dynamic>>[];
    if (rawAssets is List) {
      for (final item in rawAssets) {
        if (item is Map) {
          assetMaps.add(Map<String, dynamic>.from(item));
        }
      }
    }
    final picked = selectBestApkAsset(assetMaps, supportedAbis);
    final publishedRaw = json['published_at'] as String?;

    return AppUpdateInfo(
      latestVersion: cleanVersion,
      tagName: rawTag,
      releaseName: releaseName,
      changelog: changelog,
      apkDownloadUrl: picked?.url,
      apkFileName: picked?.fileName,
      apkSizeBytes: picked?.sizeBytes ?? 0,
      releasePageUrl: pageUrl,
      publishedAt:
          publishedRaw != null ? DateTime.tryParse(publishedRaw) : null,
    );
  }
}

enum ApkInstallResult { launched, needsPermission, unsupported, failed }

abstract class UpdatePlatformClient {
  Future<InstalledAppInfo> getInstalledInfo();
  Future<AppUpdateInfo?> fetchLatestRelease(List<String> supportedAbis);
  Future<String> downloadApk(
    AppUpdateInfo info,
    void Function(double progress) onProgress,
  );
  Future<ApkInstallResult> installApk(String filePath);
  Future<bool> openUrl(String url);
  Future<DateTime?> getLastCheckTime();
  Future<void> setLastCheckTime(DateTime time);
  Future<String?> getDismissedTag();
  Future<void> setDismissedTag(String tag);
}

class DefaultUpdatePlatformClient implements UpdatePlatformClient {
  static const MethodChannel _channel = MethodChannel('com.kaden.app/updater');
  static const String _lastCheckKey = 'kaden_update_last_check_ms';
  static const String _dismissedTagKey = 'kaden_update_dismissed_tag';

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<InstalledAppInfo> getInstalledInfo() async {
    // Primary source is PackageInfo (works on every platform, no native
    // channel to fail). The method channel only backfills the ABI list and
    // versionCode on Android. The static fallback version is a last resort
    // only: comparing against it when the real one is older silently hides
    // every update, which is how this check used to dead-end.
    String? versionName;
    try {
      final pkg = await PackageInfo.fromPlatform();
      if (pkg.version.trim().isNotEmpty) versionName = pkg.version.trim();
    } catch (_) {
      // Fall through to the native channel / last-resort fallback below.
    }

    var versionCode = 1;
    var abis = const <String>[];
    if (_isAndroid) {
      try {
        final raw = await _channel.invokeMapMethod<String, dynamic>(
          'getInstalledInfo',
        );
        if (raw != null) {
          versionName ??= (raw['versionName'] as String?)?.trim();
          versionCode = (raw['versionCode'] as num?)?.toInt() ?? 1;
          abis = (raw['supportedAbis'] as List?)
                  ?.map((e) => e.toString())
                  .toList() ??
              const <String>[];
        }
      } catch (_) {
        // Keep whatever PackageInfo gave us; ABIs stay empty and the asset
        // picker falls back to universal.
      }
    }

    return InstalledAppInfo(
      versionName:
          (versionName != null && versionName.isNotEmpty)
              ? versionName
              : kKadenFallbackVersion,
      versionCode: versionCode,
      supportedAbis: abis,
    );
  }

  @override
  Future<AppUpdateInfo?> fetchLatestRelease(List<String> supportedAbis) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await client
          .getUrl(Uri.parse(kKadenLatestReleaseApiUrl))
          .timeout(const Duration(seconds: 8));
      req.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      req.headers.set(HttpHeaders.userAgentHeader, 'Kaden-Android');
      final res = await req.close().timeout(const Duration(seconds: 8));
      if (res.statusCode == 403 || res.statusCode == 429) {
        throw const UpdateRateLimitedException();
      }
      if (res.statusCode < 200 || res.statusCode >= 300) return null;
      // The body read needs its own timeout (AirBridge's HttpURLConnection
      // readTimeout covers this): without it a stalled chunk leaves the
      // manual check spinning forever instead of reporting offline.
      final body = await utf8.decoder
          .bind(res)
          .join()
          .timeout(const Duration(seconds: 8));
      final decoded = jsonDecode(body);
      if (decoded is! Map) return null;
      return AppUpdateInfo.fromGitHubJson(
        Map<String, dynamic>.from(decoded),
        supportedAbis,
      );
    } on UpdateRateLimitedException {
      rethrow;
    } on SocketException {
      throw const UpdateOfflineException();
    } on TimeoutException {
      throw const UpdateOfflineException();
    } on HttpException {
      throw const UpdateOfflineException();
    } finally {
      client.close(force: true);
    }
  }

  @override
  Future<String> downloadApk(
    AppUpdateInfo info,
    void Function(double progress) onProgress,
  ) async {
    final url = info.apkDownloadUrl;
    if (url == null || url.isEmpty) {
      throw const HttpException('No APK asset found in latest release.');
    }
    final tempDir = await getTemporaryDirectory();
    final updatesDir = Directory(p.join(tempDir.path, 'updates'));
    if (!await updatesDir.exists()) {
      await updatesDir.create(recursive: true);
    }
    final safeName = (info.apkFileName ?? 'kaden-${info.tagName}.apk')
        .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final targetPath = p.join(updatesDir.path, safeName);
    final partPath = '$targetPath.part';
    final partFile = File(partPath);
    if (await partFile.exists()) {
      await partFile.delete();
    }

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    IOSink? sink;
    try {
      final req = await client.getUrl(Uri.parse(url));
      req.headers.set(HttpHeaders.userAgentHeader, 'Kaden-Android');
      req.followRedirects = true;
      req.maxRedirects = 8;
      final res = await req.close();
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw HttpException('Download failed (HTTP ${res.statusCode}).');
      }
      final total = res.contentLength;
      var received = 0;
      sink = partFile.openWrite();
      await for (final chunk in res) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) {
          onProgress((received / total).clamp(0.0, 1.0));
        }
      }
      await sink.flush();
      await sink.close();
      sink = null;
      final targetFile = File(targetPath);
      if (await targetFile.exists()) {
        await targetFile.delete();
      }
      await partFile.rename(targetPath);
      onProgress(1.0);
      return targetPath;
    } catch (_) {
      if (sink != null) await sink.close();
      if (await partFile.exists()) await partFile.delete();
      rethrow;
    } finally {
      client.close(force: true);
    }
  }

  @override
  Future<ApkInstallResult> installApk(String filePath) async {
    if (!_isAndroid) return ApkInstallResult.unsupported;
    try {
      final res = await _channel.invokeMethod<String>(
        'installApk',
        <String, dynamic>{'path': filePath},
      );
      return switch (res) {
        'launched' => ApkInstallResult.launched,
        'needs_permission' => ApkInstallResult.needsPermission,
        _ => ApkInstallResult.failed,
      };
    } catch (_) {
      return ApkInstallResult.failed;
    }
  }

  @override
  Future<bool> openUrl(String url) async {
    if (!_isAndroid) return false;
    try {
      final ok = await _channel.invokeMethod<bool>(
        'openUrl',
        <String, dynamic>{'url': url},
      );
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<DateTime?> getLastCheckTime() async {
    final prefs = await SharedPreferences.getInstance();
    final ms = prefs.getInt(_lastCheckKey);
    if (ms == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms);
  }

  @override
  Future<void> setLastCheckTime(DateTime time) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_lastCheckKey, time.millisecondsSinceEpoch);
  }

  @override
  Future<String?> getDismissedTag() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_dismissedTagKey);
  }

  @override
  Future<void> setDismissedTag(String tag) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_dismissedTagKey, tag);
  }
}
