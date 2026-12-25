import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaden/core/database/kaden_database.dart';
import 'package:kaden/core/models/activity.dart';
import 'package:kaden/core/models/analytics_models.dart';
import 'package:kaden/core/providers/kaden_providers.dart';
import 'package:kaden/core/services/analytics_engine.dart';
import 'package:kaden/core/services/gpx_service.dart';
import 'package:kaden/core/services/gps_filter.dart';
import 'package:kaden/features/record/record_controller.dart';

void main() {
  group('Edge Cases & Resilience', () {
    test('zero-distance and single-trackpoint runs never throw', () {
      const single = [
        TrackPoint(lat: -6.2186, lng: 106.8020, elevationM: 15, timestampSec: 0),
      ];
      expect(AnalyticsEngine.totalDistanceMeters(const []), 0.0);
      expect(AnalyticsEngine.totalDistanceMeters(single), 0.0);
      expect(AnalyticsEngine.computeSplits(const []), isEmpty);
      expect(AnalyticsEngine.computeSplits(single), isEmpty);
      expect(AnalyticsEngine.computeElevation(single), (gain: 0.0, loss: 0.0));
      expect(AnalyticsEngine.computeMaxPaceSecPerKm(single), 0.0);
      expect(
        GpsFilter.computeMovingAndElapsedTime(single),
        (movingSec: 0, elapsedSec: 0),
      );
      expect(
        AnalyticsEngine.estimateRelativeEffort(
          movingTimeSec: 0,
          avgPaceSecPerKm: 0,
          elevationGainM: 0,
        ),
        0,
      );

      final zeroRun = Activity(
        id: 'zero_1',
        title: 'Zero Run',
        type: ActivityType.run,
        startedAt: DateTime.now(),
        distanceM: 0,
        movingTimeSec: 0,
        elapsedTimeSec: 0,
        elevationGainM: 0,
        elevationLossM: 0,
        avgPaceSecPerKm: 0,
        gapSecPerKm: 0,
        maxPaceSecPerKm: 0,
        estimatedCalories: 0,
        relativeEffort: 0,
        trackPoints: single,
      );
      final xml = GpxService.exportActivityGpx(zeroRun);
      final reimported = GpxService.importActivityGpx(xml);
      expect(reimported.distanceM, 0.0);
      expect(reimported.trackPoints.length, 1);
      expect(AnalyticsEngine.detectPersonalRecords([zeroRun]), isEmpty);
    });

    test('empty database returns safe analytics defaults', () async {
      final repo = InMemoryKadenRepository();
      await repo.init();
      expect(await repo.loadActivities(), isEmpty);
      expect(await repo.loadShoes(), isEmpty);
      expect(await repo.loadRoutes(), isEmpty);
      expect(await repo.loadDraftSession(), isNull);
      expect(
        AnalyticsEngine.computePeriodBuckets(const [], ProgressRange.weekly)
            .length,
        8,
      );
      expect(
        AnalyticsEngine.computeFitnessFreshness(const [], days: 30).length,
        30,
      );
      expect(AnalyticsEngine.detectPersonalRecords(const []), isEmpty);
    });

    test('rapid pause/resume cycles in RecordController stay consistent',
        () async {
      final repo = InMemoryKadenRepository();
      await repo.init();
      final container = ProviderContainer(
        overrides: [
          repositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      final ctrl = container.read(recordControllerProvider.notifier);
      ctrl.setIndoorSim(true);
      await ctrl.start();
      expect(
        container.read(recordControllerProvider).phase,
        RecordingPhase.recording,
      );

      for (int i = 0; i < 6; i++) {
        ctrl.pause();
        expect(
          container.read(recordControllerProvider).phase,
          RecordingPhase.paused,
        );
        ctrl.resume();
        expect(
          container.read(recordControllerProvider).phase,
          RecordingPhase.recording,
        );
      }

      ctrl.recordLap();
      expect(container.read(recordControllerProvider).laps.length, 1);
      await ctrl.finishAndReset();
      expect(
        container.read(recordControllerProvider).phase,
        RecordingPhase.idle,
      );
    });
  });
}
