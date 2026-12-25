import 'package:flutter_test/flutter_test.dart';
import 'package:kaden/core/models/activity.dart';
import 'package:kaden/core/services/gps_filter.dart';

void main() {
  group('GpsFilter', () {
    test('haversineMeters computes ~1km north-south and 0m for identical points',
        () {
      expect(
        GpsFilter.haversineMeters(-6.2186, 106.8020, -6.2186, 106.8020),
        0.0,
      );
      // 0.008993 deg latitude ~= 1000 m
      final dist = GpsFilter.haversineMeters(-6.2100, 106.8020, -6.218993, 106.8020);
      expect(dist, closeTo(1000.0, 5.0));
    });

    test('isValidPoint rejects poor accuracy, teleport spikes, and tiny drift',
        () {
      const origin = TrackPoint(
        lat: -6.2180,
        lng: 106.8020,
        elevationM: 15,
        timestampSec: 0,
        accuracyM: 4.0,
      );

      // Poor accuracy (>35m)
      const noisy = TrackPoint(
        lat: -6.2181,
        lng: 106.8021,
        elevationM: 15,
        timestampSec: 3,
        accuracyM: 52.0,
      );
      expect(GpsFilter.isValidPoint(origin, noisy), isFalse);

      // Teleport spike (>12 m/s -> 1km in 5 seconds)
      const spike = TrackPoint(
        lat: -6.2270,
        lng: 106.8020,
        elevationM: 15,
        timestampSec: 5,
        accuracyM: 4.0,
      );
      expect(GpsFilter.isValidPoint(origin, spike), isFalse);

      // Stationary micro-jitter (<2m)
      const drift = TrackPoint(
        lat: -6.218005,
        lng: 106.802005,
        elevationM: 15,
        timestampSec: 3,
        accuracyM: 4.0,
      );
      expect(GpsFilter.isValidPoint(origin, drift), isFalse);

      // Valid running step (~16m in 4s = 4.0 m/s)
      const valid = TrackPoint(
        lat: -6.218144,
        lng: 106.8020,
        elevationM: 15.2,
        timestampSec: 4,
        accuracyM: 4.5,
      );
      expect(GpsFilter.isValidPoint(origin, valid), isTrue);
    });

    test('computeMovingAndElapsedTime excludes stationary pause interval', () {
      final pts = <TrackPoint>[];
      double lat = -6.2100;
      int t = 0;

      // 60s running at ~3.33 m/s (0.00003 deg lat/s)
      for (int i = 0; i <= 12; i++) {
        pts.add(TrackPoint(
          lat: lat,
          lng: 106.8020,
          elevationM: 16,
          timestampSec: t,
        ));
        if (i < 12) {
          lat += 0.00015; // ~16.7m per 5s = 3.33 m/s
          t += 5;
        }
      }

      // 40s stopped at a traffic light (same position)
      t += 40;
      pts.add(TrackPoint(
        lat: lat,
        lng: 106.8020,
        elevationM: 16,
        timestampSec: t,
      ));

      // 60s running again
      for (int i = 1; i <= 12; i++) {
        lat += 0.00015;
        t += 5;
        pts.add(TrackPoint(
          lat: lat,
          lng: 106.8020,
          elevationM: 16,
          timestampSec: t,
        ));
      }

      final result = GpsFilter.computeMovingAndElapsedTime(pts);
      expect(result.elapsedSec, 160);
      expect(result.movingSec, 120);
    });
  });
}
