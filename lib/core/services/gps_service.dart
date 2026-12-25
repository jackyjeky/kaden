import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'foreground_tracker.dart';

/// Real hardware GPS lifecycle states reported truthfully across Maps & Record.
enum GpsStatus {
  idle,
  searching,
  locked,
  permissionDenied,
  permissionDeniedForever,
  serviceDisabled,
}

/// Accuracy threshold (meters) required before declaring a true GPS lock.
const double kGpsLockAccuracyThresholdM = 30.0;

@immutable
class GpsLocationState {
  final GpsStatus status;
  final LiveLocationFix? position;
  final String? errorMessage;

  const GpsLocationState({
    this.status = GpsStatus.idle,
    this.position,
    this.errorMessage,
  });

  bool get hasFix => position != null;
  bool get isLocked => status == GpsStatus.locked && position != null;

  bool get needsAction =>
      status == GpsStatus.serviceDisabled ||
      status == GpsStatus.permissionDenied ||
      status == GpsStatus.permissionDeniedForever;

  /// Pure state transition helper when a new coordinate arrives.
  /// Cached last-known positions always stay [GpsStatus.searching] until a live fix < 30m arrives.
  GpsLocationState withFix(LiveLocationFix fix, {bool isLastKnown = false}) {
    final nextStatus =
        (!isLastKnown && fix.accuracyM < kGpsLockAccuracyThresholdM)
            ? GpsStatus.locked
            : GpsStatus.searching;
    return GpsLocationState(
      status: nextStatus,
      position: fix,
      errorMessage: null,
    );
  }

  String get statusLabel {
    return switch (status) {
      GpsStatus.serviceDisabled => 'GPS Off',
      GpsStatus.permissionDenied => 'Permission Needed',
      GpsStatus.permissionDeniedForever => 'Permission Needed',
      GpsStatus.locked =>
        'GPS Locked (±${(position?.accuracyM ?? 0).round()}m)',
      GpsStatus.searching => position != null
          ? 'Searching GPS (±${position!.accuracyM.round()}m)'
          : 'Locating GPS...',
      GpsStatus.idle => 'Locating GPS...',
    };
  }

  GpsLocationState copyWith({
    GpsStatus? status,
    LiveLocationFix? position,
    Object? errorMessage = _unset,
  }) {
    return GpsLocationState(
      status: status ?? this.status,
      position: position ?? this.position,
      errorMessage: identical(errorMessage, _unset)
          ? this.errorMessage
          : errorMessage as String?,
    );
  }
}

const Object _unset = Object();

/// Hardware abstraction allowing deterministic unit & widget tests.
abstract class GpsClient {
  Future<bool> isLocationServiceEnabled();
  Future<LocationPermission> checkPermission();
  Future<LocationPermission> requestPermission();
  Future<LiveLocationFix?> getLastKnownPosition();
  Stream<LiveLocationFix> getPositionStream();
  Future<bool> openLocationSettings();
  Future<bool> openAppSettings();
}

/// Production Geolocator implementation that immediately engages the real GPS chip.
class GeolocatorGpsClient implements GpsClient {
  const GeolocatorGpsClient();

  @override
  Future<bool> isLocationServiceEnabled() async {
    try {
      return await Geolocator.isLocationServiceEnabled();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<LocationPermission> checkPermission() async {
    try {
      return await Geolocator.checkPermission();
    } catch (_) {
      return LocationPermission.denied;
    }
  }

  @override
  Future<LocationPermission> requestPermission() async {
    try {
      return await Geolocator.requestPermission();
    } catch (_) {
      return LocationPermission.denied;
    }
  }

  @override
  Future<LiveLocationFix?> getLastKnownPosition() async {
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

  @override
  Stream<LiveLocationFix> getPositionStream() {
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

  @override
  Future<bool> openLocationSettings() async {
    try {
      return await Geolocator.openLocationSettings();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> openAppSettings() async {
    try {
      return await Geolocator.openAppSettings();
    } catch (_) {
      return false;
    }
  }
}

/// Orchestrates runtime GPS permission checks, instant last-known lookup, and
/// live high-accuracy streaming so Android activates the location pin immediately.
class GpsService {
  final GpsClient client;
  StreamSubscription<LiveLocationFix>? _sub;
  bool _starting = false;

  GpsService(this.client);

  bool get isStreaming => _sub != null;

  Future<GpsLocationState> start({
    required GpsLocationState current,
    required void Function(GpsLocationState next) onState,
  }) async {
    if (_starting || _sub != null) {
      return current;
    }
    _starting = true;
    try {
      final enabled = await client.isLocationServiceEnabled();
      if (!enabled) {
        final next = const GpsLocationState(
          status: GpsStatus.serviceDisabled,
          errorMessage: 'Turn on device GPS / Location Services to find you.',
        );
        onState(next);
        return next;
      }

      var perm = await client.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await client.requestPermission();
      }

      if (perm == LocationPermission.deniedForever) {
        final next = const GpsLocationState(
          status: GpsStatus.permissionDeniedForever,
          errorMessage:
              'Location permission is permanently denied. Enable it in App Settings.',
        );
        onState(next);
        return next;
      }

      if (perm != LocationPermission.whileInUse &&
          perm != LocationPermission.always) {
        final next = const GpsLocationState(
          status: GpsStatus.permissionDenied,
          errorMessage: 'Location permission is required for live GPS tracking.',
        );
        onState(next);
        return next;
      }

      // Immediately enter searching state so UI truthfully reports live lookup.
      var working = const GpsLocationState(status: GpsStatus.searching);
      onState(working);

      // Fetch last known position for instant initial positioning.
      final lastKnown = await client.getLastKnownPosition();
      if (lastKnown != null) {
        working = working.withFix(lastKnown, isLastKnown: true);
        onState(working);
      }

      // Subscribe to real hardware GPS stream so Android shows the GPS pin icon.
      await _sub?.cancel();
      _sub = client.getPositionStream().listen(
        (fix) {
          working = working.withFix(fix);
          onState(working);
        },
        onError: (Object err) {
          working = working.copyWith(
            status: working.hasFix ? working.status : GpsStatus.searching,
            errorMessage: 'GPS signal interrupted. Waiting for satellite fix...',
          );
          onState(working);
        },
      );

      return working;
    } finally {
      _starting = false;
    }
  }

  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
    _starting = false;
  }

  Future<bool> openLocationSettings() => client.openLocationSettings();
  Future<bool> openAppSettings() => client.openAppSettings();
}

/// Injectable GPS hardware client (override in unit/widget tests).
final gpsClientProvider = Provider<GpsClient>(
  (ref) => const GeolocatorGpsClient(),
);

/// Shared Riverpod live GPS location provider used by Maps and Workout/Record.
class LocationNotifier extends Notifier<GpsLocationState> {
  late GpsService _service;

  @override
  GpsLocationState build() {
    _service = GpsService(ref.watch(gpsClientProvider));
    ref.onDispose(() {
      _service.stop();
    });
    return const GpsLocationState();
  }

  Future<void> ensureStarted() async {
    if (_service.isStreaming) return;
    await _service.start(
      current: state,
      onState: (next) => state = next,
    );
  }

  Future<void> retry() async {
    await _service.stop();
    await _service.start(
      current: const GpsLocationState(status: GpsStatus.searching),
      onState: (next) => state = next,
    );
  }

  Future<void> openLocationSettings() async {
    await _service.openLocationSettings();
  }

  Future<void> openAppSettings() async {
    await _service.openAppSettings();
  }

  Future<void> stop() async {
    await _service.stop();
  }
}

final locationProvider =
    NotifierProvider<LocationNotifier, GpsLocationState>(LocationNotifier.new);
