import 'dart:async';
import 'dart:math' as math;
import 'package:geolocator/geolocator.dart';
import '../models/activity.dart';

class LocationFix {
  final double lat;
  final double lng;
  final double elevationM;
  final double accuracyM;
  final int heartRate;
  final int cadence;

  const LocationFix({
    required this.lat,
    required this.lng,
    required this.elevationM,
    this.accuracyM = 4.0,
    this.heartRate = 0,
    this.cadence = 0,
  });
}

class LocationService {
  static Future<bool> ensurePermission() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return false;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      return permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always;
    } catch (_) {
      return false;
    }
  }

  static Stream<LocationFix> realPositionStream() {
    const settings = LocationSettings(
      accuracy: LocationAccuracy.bestForNavigation,
      distanceFilter: 4,
    );
    return Geolocator.getPositionStream(locationSettings: settings).map(
      (pos) => LocationFix(
        lat: pos.latitude,
        lng: pos.longitude,
        elevationM: pos.altitude,
        accuracyM: pos.accuracy,
      ),
    );
  }

  /// Generates realistic Jakarta GBK Senayan / CFD Sudirman simulation waypoints.
  static List<TrackPoint> buildGbkSimulatorTrack() {
    const centerLat = -6.2186;
    const centerLng = 106.8020;
    const count = 240;
    final pts = <TrackPoint>[];
    for (int i = 0; i < count; i++) {
      final angle = (i / count) * math.pi * 4;
      final lat =
          centerLat + math.sin(angle) * 0.0038 + math.sin(angle * 2) * 0.0005;
      final lng = centerLng + math.cos(angle) * 0.0044;
      final ele = 15.0 + math.sin(i * 0.14) * 5.0 + math.cos(i * 0.05) * 2.5;
      final hr = (142 + (i / count) * 30 + math.sin(i * 0.3) * 4).round();
      final cad = (174 + math.sin(i * 0.2) * 5).round();
      pts.add(
        TrackPoint(
          lat: lat,
          lng: lng,
          elevationM: ele,
          timestampSec: i * 4,
          heartRate: hr.clamp(120, 188),
          cadence: cad.clamp(160, 195),
        ),
      );
    }
    return pts;
  }
}
