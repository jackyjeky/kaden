import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:geolocator/geolocator.dart';
import '../models/activity.dart';

/// Top-level entry point for flutter_foreground_task background isolate.
@pragma('vm:entry-point')
void kadenStartForegroundCallback() {
  FlutterForegroundTask.setTaskHandler(_KadenLocationTaskHandler());
}

class _KadenLocationTaskHandler extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {}

  @override
  void onRepeatEvent(DateTime timestamp) {}

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {}
}

class LiveLocationFix {
  final double lat;
  final double lng;
  final double elevationM;
  final double accuracyM;

  const LiveLocationFix({
    required this.lat,
    required this.lng,
    required this.elevationM,
    this.accuracyM = 4.0,
  });
}

/// Manages Android foreground service lifecycle + Geolocator GPS stream
/// with safe fallback for tests/non-Android platforms and indoor simulation.
class ForegroundTrackerService {
  static const int _serviceId = 4021;
  static bool _initialized = false;

  static bool get _supportsForegroundTask =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static void initializeIfSupported() {
    if (!_supportsForegroundTask || _initialized) return;
    _initialized = true;
    try {
      FlutterForegroundTask.init(
        androidNotificationOptions: AndroidNotificationOptions(
          channelId: 'kaden_run_tracking',
          channelName: 'Kaden Run Tracking',
          channelDescription:
              'Keeps GPS tracking active reliably while your screen is locked.',
          channelImportance: NotificationChannelImportance.LOW,
          priority: NotificationPriority.LOW,
          onlyAlertOnce: true,
        ),
        iosNotificationOptions: const IOSNotificationOptions(
          showNotification: true,
          playSound: false,
        ),
        foregroundTaskOptions: ForegroundTaskOptions(
          eventAction: ForegroundTaskEventAction.repeat(5000),
          autoRunOnBoot: false,
          allowWakeLock: true,
          allowWifiLock: false,
        ),
      );
    } catch (_) {
      // Safe guard for unsupported platforms/test harnesses.
    }
  }

  static Future<void> startNotification({
    required String title,
    required String text,
  }) async {
    if (!_supportsForegroundTask) return;
    try {
      initializeIfSupported();
      final notifPerm =
          await FlutterForegroundTask.checkNotificationPermission();
      if (notifPerm != NotificationPermission.granted) {
        await FlutterForegroundTask.requestNotificationPermission();
      }
      if (await FlutterForegroundTask.isRunningService) {
        await FlutterForegroundTask.updateService(
          notificationTitle: title,
          notificationText: text,
        );
      } else {
        await FlutterForegroundTask.startService(
          serviceId: _serviceId,
          serviceTypes: const [ForegroundServiceTypes.location],
          notificationTitle: title,
          notificationText: text,
          callback: kadenStartForegroundCallback,
        );
      }
    } catch (_) {
      // Foreground notification failure must never crash recording.
    }
  }

  static Future<void> updateNotification({
    required String title,
    required String text,
  }) async {
    if (!_supportsForegroundTask) return;
    try {
      if (await FlutterForegroundTask.isRunningService) {
        await FlutterForegroundTask.updateService(
          notificationTitle: title,
          notificationText: text,
        );
      }
    } catch (_) {
      // Ignore transient notification update errors.
    }
  }

  static Future<void> stopNotification() async {
    if (!_supportsForegroundTask) return;
    try {
      if (await FlutterForegroundTask.isRunningService) {
        await FlutterForegroundTask.stopService();
      }
    } catch (_) {
      // Ignore teardown errors.
    }
  }

  static Future<bool> ensureLocationPermission() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return false;
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      return perm == LocationPermission.whileInUse ||
          perm == LocationPermission.always;
    } catch (_) {
      return false;
    }
  }

  static Future<LiveLocationFix?> getLastKnownPosition() async {
    try {
      final pos = await Geolocator.getLastKnownPosition();
      if (pos == null) return null;
      return LiveLocationFix(
        lat: pos.latitude,
        lng: pos.longitude,
        elevationM: pos.altitude,
        accuracyM: pos.accuracy,
      );
    } catch (_) {
      return null;
    }
  }

  static Stream<LiveLocationFix> positionStream() {
    final LocationSettings settings =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android
            ? AndroidSettings(
                accuracy: LocationAccuracy.bestForNavigation,
                distanceFilter: 2,
                intervalDuration: const Duration(seconds: 1),
              )
            : const LocationSettings(
                accuracy: LocationAccuracy.bestForNavigation,
                distanceFilter: 2,
              );
    return Geolocator.getPositionStream(locationSettings: settings).map(
      (pos) => LiveLocationFix(
        lat: pos.latitude,
        lng: pos.longitude,
        elevationM: pos.altitude,
        accuracyM: pos.accuracy,
      ),
    );
  }

  /// Real Gelora Bung Karno outer stadium ring road anchors (Jakarta).
  static const List<(double, double)> gbkRingAnchors = [
    (-6.21700, 106.80175),
    (-6.21695, 106.80255),
    (-6.21712, 106.80328),
    (-6.21768, 106.80388),
    (-6.21850, 106.80412),
    (-6.21932, 106.80395),
    (-6.21992, 106.80338),
    (-6.22020, 106.80255),
    (-6.22015, 106.80172),
    (-6.21968, 106.80112),
    (-6.21888, 106.80088),
    (-6.21802, 106.80098),
    (-6.21735, 106.80138),
    (-6.21700, 106.80175),
  ];

  /// Builds a realistic street-following GBK loop for indoor simulation testing.
  static List<TrackPoint> buildIndoorSimulatorTrack({int loops = 5}) {
    final pts = <TrackPoint>[];
    const stepsPerSeg = 4;
    int t = 0;
    int idx = 0;
    for (int l = 0; l < loops; l++) {
      for (int i = 0; i < gbkRingAnchors.length - 1; i++) {
        final a = gbkRingAnchors[i];
        final b = gbkRingAnchors[i + 1];
        for (int s = 0; s < stepsPerSeg; s++) {
          final f = s / stepsPerSeg;
          final lat = a.$1 + (b.$1 - a.$1) * f;
          final lng = a.$2 + (b.$2 - a.$2) * f;
          final ele = 16.0 + math.sin(idx * 0.22) * 2.4;
          pts.add(
            TrackPoint(
              lat: lat,
              lng: lng,
              elevationM: ele,
              timestampSec: t,
              accuracyM: 3.5,
            ),
          );
          t += 5;
          idx++;
        }
      }
    }
    return pts;
  }
}
