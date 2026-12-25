import 'package:flutter_test/flutter_test.dart';
import 'package:kaden/core/models/activity.dart';
import 'package:kaden/core/services/analytics_engine.dart';

Activity _makeRun({
  required String id,
  required DateTime startedAt,
  required double km,
  ActivityType type = ActivityType.run,
  int movingSec = 1800,
  double elevM = 25,
}) {
  return Activity(
    id: id,
    title: 'Run $id',
    type: type,
    startedAt: startedAt,
    distanceM: km * 1000.0,
    movingTimeSec: movingSec,
    elapsedTimeSec: movingSec,
    elevationGainM: elevM,
    elevationLossM: elevM,
    avgPaceSecPerKm: km > 0 ? movingSec / km : 0,
    gapSecPerKm: km > 0 ? movingSec / km : 0,
    maxPaceSecPerKm: 260,
    estimatedCalories: (km * 65).round(),
    relativeEffort: 40,
  );
}

void main() {
  group('Streak, 12-week Progress & Year In Sport', () {
    test('computeStreakInfo counts consecutive active weeks and marks days', () {
      // Wednesday, Dec 23, 2026
      final now = DateTime(2026, 12, 23, 18, 0);
      final acts = [
        _makeRun(id: 'r1', startedAt: DateTime(2026, 12, 22, 7), km: 5), // Tue
        _makeRun(id: 'r2', startedAt: DateTime(2026, 12, 23, 6), km: 6), // Wed (today)
        _makeRun(id: 'r3', startedAt: DateTime(2026, 12, 16, 7), km: 8), // Last week
        _makeRun(id: 'r4', startedAt: DateTime(2026, 12, 9, 7), km: 4), // 2 wks ago
      ];

      final streak = AnalyticsEngine.computeStreakInfo(acts, now: now);

      expect(streak.currentStreakWeeks, 3);
      expect(streak.weekDays.length, 7);
      expect(streak.runsThisWeek, 2);
      expect(streak.weekDays[1].hasRun, isTrue); // Tue
      expect(streak.weekDays[2].hasRun, isTrue); // Wed
      expect(streak.weekDays[2].isToday, isTrue);
      expect(streak.weekDays[0].hasRun, isFalse); // Mon
    });

    test('computeWeeklyProgress12Weeks returns 12 buckets filtered by sport', () {
      final now = DateTime(2026, 12, 23);
      final acts = [
        _makeRun(id: 'r1', startedAt: now, km: 7.5, type: ActivityType.run, elevM: 40),
        _makeRun(
          id: 'r2',
          startedAt: now.subtract(const Duration(days: 7)),
          km: 10.0,
          type: ActivityType.run,
          elevM: 60,
        ),
        _makeRun(
          id: 'b1',
          startedAt: now,
          km: 25.0,
          type: ActivityType.ride,
          elevM: 200,
        ),
      ];

      final runWeeks = AnalyticsEngine.computeWeeklyProgress12Weeks(
        acts,
        filterType: ActivityType.run,
        now: now,
      );

      expect(runWeeks.length, 12);
      expect(runWeeks.last.distanceKm, closeTo(7.5, 0.01));
      expect(runWeeks.last.elevationGainM, closeTo(40.0, 0.01));
      expect(runWeeks[10].distanceKm, closeTo(10.0, 0.01));
    });

    test('computeYearInSport aggregates totals for requested year only', () {
      final acts = [
        _makeRun(id: 'y1', startedAt: DateTime(2026, 3, 10), km: 10, movingSec: 3000, elevM: 80),
        _makeRun(id: 'y2', startedAt: DateTime(2026, 6, 14), km: 5, movingSec: 1500, elevM: 20),
        _makeRun(id: 'old', startedAt: DateTime(2025, 11, 2), km: 42.2, movingSec: 14000, elevM: 300),
      ];

      final summary = AnalyticsEngine.computeYearInSport(acts, year: 2026);
      expect(summary.year, 2026);
      expect(summary.totalRuns, 2);
      expect(summary.totalDistanceKm, closeTo(15.0, 0.01));
      expect(summary.totalMovingTimeSec, 4500);
      expect(summary.totalElevationGainM, closeTo(100.0, 0.01));
      expect(summary.longestRunKm, closeTo(10.0, 0.01));
      expect(summary.activeDays, 2);
    });
  });
}
