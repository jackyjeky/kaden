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

  /// Real outer ring road coordinates around Gelora Bung Karno Main Stadium (Senayan).
  static const List<(double, double)> gbkRingRoadAnchors = [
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

  /// Generates smooth street-following GBK Ring Road waypoints for indoor simulation.
  static List<TrackPoint> buildGbkSimulatorTrack() {
    final pts = <TrackPoint>[];
    const loops = 5;
    const stepsPerSeg = 4;
    int t = 0;
    int idx = 0;
    for (int l = 0; l < loops; l++) {
      for (int i = 0; i < gbkRingRoadAnchors.length - 1; i++) {
        final a = gbkRingRoadAnchors[i];
        final b = gbkRingRoadAnchors[i + 1];
        for (int s = 0; s < stepsPerSeg; s++) {
          final f = s / stepsPerSeg;
          final lat = a.$1 + (b.$1 - a.$1) * f;
          final lng = a.$2 + (b.$2 - a.$2) * f;
          final ele = 15.0 + math.sin(idx * 0.18) * 2.2;
          final hr = (146 + (idx / 240) * 26 + math.sin(idx * 0.25) * 4)
              .round()
              .clamp(124, 186);
          final cad = (176 + math.sin(idx * 0.2) * 3).round().clamp(165, 192);
          pts.add(
            TrackPoint(
              lat: lat,
              lng: lng,
              elevationM: double.parse(ele.toStringAsFixed(1)),
              timestampSec: t,
              heartRate: hr,
              cadence: cad,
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
