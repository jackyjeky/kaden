import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:kaden/core/services/foreground_tracker.dart';
import 'package:kaden/core/services/gps_service.dart';

class _FakeGpsClient implements GpsClient {
  bool serviceEnabled;
  LocationPermission initialPermission;
  LocationPermission requestedPermission;
  LiveLocationFix? lastKnown;
  final StreamController<LiveLocationFix> controller =
      StreamController<LiveLocationFix>.broadcast();

  bool calledCheckPermission = false;
  bool calledRequestPermission = false;
  bool calledLastKnown = false;
  bool calledStream = false;

  _FakeGpsClient({
    this.serviceEnabled = true,
    this.initialPermission = LocationPermission.whileInUse,
    this.requestedPermission = LocationPermission.whileInUse,
    this.lastKnown,
  });

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermission> checkPermission() async {
    calledCheckPermission = true;
    return initialPermission;
  }

  @override
  Future<LocationPermission> requestPermission() async {
    calledRequestPermission = true;
    return requestedPermission;
  }

  @override
  Future<LiveLocationFix?> getLastKnownPosition() async {
    calledLastKnown = true;
    return lastKnown;
  }

  @override
  Stream<LiveLocationFix> getPositionStream() {
    calledStream = true;
    return controller.stream;
  }

  @override
  Future<bool> openLocationSettings() async => true;

  @override
  Future<bool> openAppSettings() async => true;

  Future<void> dispose() => controller.close();
}

void main() {
  group('GpsLocationState & GpsService', () {
    test('reports serviceDisabled when device GPS is off', () async {
      final client = _FakeGpsClient(serviceEnabled: false);
      addTearDown(client.dispose);
      final service = GpsService(client);
      final states = <GpsLocationState>[];

      final result = await service.start(
        current: const GpsLocationState(),
        onState: states.add,
      );

      expect(result.status, GpsStatus.serviceDisabled);
      expect(result.statusLabel, 'GPS Off');
      expect(result.needsAction, isTrue);
      expect(client.calledStream, isFalse);
    });

    test('requests permission when denied and handles permanent denial',
        () async {
      final client = _FakeGpsClient(
        serviceEnabled: true,
        initialPermission: LocationPermission.denied,
        requestedPermission: LocationPermission.deniedForever,
      );
      addTearDown(client.dispose);
      final service = GpsService(client);

      final result = await service.start(
        current: const GpsLocationState(),
        onState: (_) {},
      );

      expect(client.calledCheckPermission, isTrue);
      expect(client.calledRequestPermission, isTrue);
      expect(result.status, GpsStatus.permissionDeniedForever);
      expect(result.statusLabel, 'Permission Needed');
      expect(result.needsAction, isTrue);
    });

    test('transitions searching -> locked strictly when accuracy < 30m',
        () async {
      final client = _FakeGpsClient(
        serviceEnabled: true,
        initialPermission: LocationPermission.whileInUse,
        lastKnown: const LiveLocationFix(
          lat: -7.2575,
          lng: 112.7521,
          elevationM: 12,
          accuracyM: 45, // too rough -> searching
        ),
      );
      addTearDown(client.dispose);
      final service = GpsService(client);
      final states = <GpsLocationState>[];

      await service.start(
        current: const GpsLocationState(),
        onState: states.add,
      );

      expect(client.calledLastKnown, isTrue);
      expect(client.calledStream, isTrue);
      expect(states.last.status, GpsStatus.searching);
      expect(states.last.isLocked, isFalse);
      expect(states.last.statusLabel, 'Searching GPS (±45m)');

      // Emit an accurate fix (< 30m)
      client.controller.add(
        const LiveLocationFix(
          lat: -7.2580,
          lng: 112.7525,
          elevationM: 14,
          accuracyM: 8.4,
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(states.last.status, GpsStatus.locked);
      expect(states.last.isLocked, isTrue);
      expect(states.last.statusLabel, 'GPS Locked (±8m)');
      expect(states.last.position!.lat, closeTo(-7.2580, 0.0001));
    });

    test('accurate lastKnown fix stays searching until live stream fix < 30m arrives',
        () async {
      final client = _FakeGpsClient(
        serviceEnabled: true,
        initialPermission: LocationPermission.whileInUse,
        lastKnown: const LiveLocationFix(
          lat: -7.2575,
          lng: 112.7521,
          elevationM: 12,
          accuracyM: 6, // accurate, but cached lastKnown
        ),
      );
      addTearDown(client.dispose);
      final service = GpsService(client);
      final states = <GpsLocationState>[];

      await service.start(
        current: const GpsLocationState(),
        onState: states.add,
      );

      expect(states.last.status, GpsStatus.searching);
      expect(states.last.isLocked, isFalse);
      expect(states.last.hasFix, isTrue);

      client.controller.add(
        const LiveLocationFix(
          lat: -7.2576,
          lng: 112.7522,
          elevationM: 12,
          accuracyM: 6,
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(states.last.status, GpsStatus.locked);
      expect(states.last.isLocked, isTrue);
      expect(states.last.statusLabel, 'GPS Locked (±6m)');
    });

    test('idle state truthfully shows Locating GPS...', () {
      const idle = GpsLocationState();
      expect(idle.status, GpsStatus.idle);
      expect(idle.hasFix, isFalse);
      expect(idle.isLocked, isFalse);
      expect(idle.statusLabel, 'Locating GPS...');
    });
  });
}
