import 'package:flutter_test/flutter_test.dart';
import 'package:voltrun/data/seed_data.dart';
import 'package:voltrun/models/activity.dart';
import 'package:voltrun/models/athlete.dart';
import 'package:voltrun/services/analytics_engine.dart';

void main() {
  group('AnalyticsEngine', () {
    test('distanceMeters computes accurate Haversine distance (~1km)', () {
      // ~0.009 deg latitude ≈ 1000m
      final d = AnalyticsEngine.distanceMeters(-6.2000, 106.8000, -6.2090, 106.8000);
      expect(d, greaterThan(980));
      expect(d, lessThan(1020));
    });

    test('computeElevation smooths jitter and accumulates real climbs', () {
      final pts = List.generate(
        20,
        (i) => TrackPoint(
          lat: -6.2 + i * 0.0005,
          lng: 106.8,
          elevationM: 10 + i * 3.0,
          timestampSec: i * 10,
        ),
      );
      final ele = AnalyticsEngine.computeElevation(pts);
      expect(ele.gain, greaterThan(45));
      expect(ele.loss, equals(0));
    });

    test('calculateGapSecPerKm makes uphill faster than raw pace and downhill slower', () {
      const rawPace = 300.0; // 5:00/km
      final uphillGap = AnalyticsEngine.calculateGapSecPerKm(rawPace, 0.06);
      final downhillGap = AnalyticsEngine.calculateGapSecPerKm(rawPace, -0.06);
      expect(uphillGap, lessThan(rawPace));
      expect(downhillGap, greaterThan(rawPace));
    });

    test('computeSplits generates kilometer splits and partial tail split', () {
      final pts = SeedData.buildActivities().first.routePoints;
      final splits = AnalyticsEngine.computeSplits(pts);
      expect(splits.length, greaterThanOrEqualTo(3));
      expect(splits.first.kmIndex, equals(1));
      expect(splits.first.paceSecPerKm, greaterThan(120));
    });

    test('computeHrZones and computeRelativeEffort produce normalized zones', () {
      final act = SeedData.buildActivities().first;
      final zones = AnalyticsEngine.computeHrZones(act, maxHr: 192);
      expect(zones.length, equals(5));
      final pctSum = zones.fold<double>(0, (s, z) => s + z.percentage);
      expect(pctSum, closeTo(1.0, 0.01));
      final re = AnalyticsEngine.computeRelativeEffort(zones);
      expect(re, greaterThan(0));
    });

    test('computeFitnessFreshness computes CTL/ATL/TSB series', () {
      final mine = SeedData.buildActivities().where((a) => a.isOwnActivity).toList();
      final series = AnalyticsEngine.computeFitnessFreshness(mine, days: 90);
      expect(series.length, equals(90));
      expect(series.last.fitnessCtl, greaterThan(0));
      expect(series.last.formTsb, closeTo(series.last.fitnessCtl - series.last.fatigueAtl, 0.2));
    });

    test('computePersonalRecords detects 1K, 5K, 10K and Half Marathon', () {
      final mine = SeedData.buildActivities().where((a) => a.isOwnActivity).toList();
      final prs = AnalyticsEngine.computePersonalRecords(mine);
      final labels = prs.map((e) => e.label).toSet();
      expect(labels, containsAll(['1K', '5K', '10K', 'Half Marathon']));
    });

    test('applyPrivacyZones masks points inside enabled zone', () {
      final pts = List.generate(
        15,
        (i) => TrackPoint(
          lat: -6.2245 + i * 0.001,
          lng: 106.7985,
          elevationM: 15,
          timestampSec: i * 10,
        ),
      );
      const zones = [
        PrivacyZone(
          id: 'z1',
          name: 'Home',
          lat: -6.2245,
          lng: 106.7985,
          radiusMeters: 400,
          enabled: true,
        ),
      ];
      final masked = AnalyticsEngine.applyPrivacyZones(
        pts,
        zones,
        hideStartEnd: true,
      );
      expect(masked.length, lessThan(pts.length));
      expect(masked.first.lat, greaterThan(pts.first.lat));
    });
  });
}
