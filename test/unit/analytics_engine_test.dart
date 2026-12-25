import 'package:flutter_test/flutter_test.dart';
import 'package:kaden/core/database/sample_data_factory.dart';
import 'package:kaden/core/models/activity.dart';
import 'package:kaden/core/models/shoe.dart';
import 'package:kaden/core/services/analytics_engine.dart';

List<TrackPoint> _straightTrack({
  required double totalMeters,
  required double paceSecPerKm,
  int stepMeters = 50,
  double baseEle = 15.0,
  double eleSlopePerMeter = 0.0,
}) {
  const degLatPerMeter = 1.0 / 111195.0;
  final steps = (totalMeters / stepMeters).round();
  final pts = <TrackPoint>[];
  for (int i = 0; i <= steps; i++) {
    final dist = (i * stepMeters).toDouble();
    final sec = ((dist / 1000.0) * paceSecPerKm).round();
    pts.add(
      TrackPoint(
        lat: -6.2100 + dist * degLatPerMeter,
        lng: 106.8020,
        elevationM: baseEle + dist * eleSlopePerMeter,
        timestampSec: sec,
        accuracyM: 3.5,
      ),
    );
  }
  return pts;
}

void main() {
  group('AnalyticsEngine', () {
    test('computeSplits generates full 1km splits plus partial final split', () {
      final pts = _straightTrack(totalMeters: 2450, paceSecPerKm: 300);
      final splits = AnalyticsEngine.computeSplits(pts);

      expect(splits.length, 3);
      expect(splits[0].isPartial, isFalse);
      expect(splits[0].distanceM, closeTo(1000.0, 5.0));
      expect(splits[1].isPartial, isFalse);
      expect(splits[1].distanceM, closeTo(1000.0, 5.0));
      expect(splits[2].isPartial, isTrue);
      expect(splits[2].distanceM, closeTo(450.0, 15.0));
      expect(splits[0].paceSecPerKm, closeTo(300.0, 3.0));
    });

    test('calculateGapSecPerKm adjusts uphill faster and downhill slower', () {
      const rawPace = 300.0; // 5:00 /km
      final flatGap = AnalyticsEngine.calculateGapSecPerKm(rawPace, 0.0);
      final uphillGap = AnalyticsEngine.calculateGapSecPerKm(rawPace, 0.08);
      final downhillGap = AnalyticsEngine.calculateGapSecPerKm(rawPace, -0.08);

      expect(flatGap, closeTo(rawPace, 0.5));
      expect(uphillGap, lessThan(rawPace));
      expect(downhillGap, greaterThan(rawPace));
    });

    test('detectPersonalRecords detects 400m, 1K, 5K, 10K, and Half Marathon', () {
      final dataset = SampleDataFactory.buildSampleDataset();
      final prs = AnalyticsEngine.detectPersonalRecords(dataset.activities);
      final labels = prs.map((p) => p.label).toSet();

      expect(labels.contains('400m'), isTrue);
      expect(labels.contains('1K'), isTrue);
      expect(labels.contains('5K'), isTrue);
      expect(labels.contains('10K'), isTrue);
      expect(labels.contains('Half Marathon'), isTrue);
    });

    test('computeShoeSummaries accumulates mileage and flags >=90% retirement', () {
      final now = DateTime.now();
      final wornShoe = RunningShoe(
        id: 's_worn',
        name: 'Daily Trainer',
        brand: 'Nike',
        initialDistanceKm: 580.0,
        maxDistanceKm: 650.0,
        createdAt: now,
      );
      final freshShoe = RunningShoe(
        id: 's_fresh',
        name: 'Tempo Shoe',
        brand: 'Adidas',
        initialDistanceKm: 100.0,
        maxDistanceKm: 500.0,
        createdAt: now,
      );
      final acts = [
        Activity(
          id: 'a1',
          title: 'Threshold Run',
          type: ActivityType.run,
          startedAt: now,
          distanceM: 12000, // 12 km -> total 592 / 650 = 91.1%
          movingTimeSec: 3600,
          elapsedTimeSec: 3600,
          elevationGainM: 20,
          elevationLossM: 20,
          avgPaceSecPerKm: 300,
          gapSecPerKm: 300,
          maxPaceSecPerKm: 265,
          estimatedCalories: 780,
          relativeEffort: 120,
          shoeId: 's_worn',
        ),
        Activity(
          id: 'a2',
          title: 'Easy Shakeout',
          type: ActivityType.run,
          startedAt: now,
          distanceM: 6000, // 6 km -> total 106 / 500 = 21.2%
          movingTimeSec: 2100,
          elapsedTimeSec: 2100,
          elevationGainM: 10,
          elevationLossM: 10,
          avgPaceSecPerKm: 350,
          gapSecPerKm: 350,
          maxPaceSecPerKm: 310,
          estimatedCalories: 390,
          relativeEffort: 60,
          shoeId: 's_fresh',
        ),
      ];

      final summaries = AnalyticsEngine.computeShoeSummaries(
        [wornShoe, freshShoe],
        acts,
      );

      expect(summaries[0].totalKm, closeTo(592.0, 0.01));
      expect(summaries[0].needsRetirementAlert, isTrue);
      expect(summaries[1].totalKm, closeTo(106.0, 0.01));
      expect(summaries[1].needsRetirementAlert, isFalse);
    });
  });
}
