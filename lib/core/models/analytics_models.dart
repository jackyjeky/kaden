import 'activity.dart';
import 'shoe.dart';

enum ProgressRange {
  weekly,
  monthly,
  yearly;

  String get label => switch (this) {
        ProgressRange.weekly => 'Weekly',
        ProgressRange.monthly => 'Monthly',
        ProgressRange.yearly => 'Yearly',
      };
}

class PersonalRecord {
  final String label;
  final double distanceM;
  final int timeSec;
  final double paceSecPerKm;
  final String activityId;
  final DateTime achievedAt;

  const PersonalRecord({
    required this.label,
    required this.distanceM,
    required this.timeSec,
    required this.paceSecPerKm,
    required this.activityId,
    required this.achievedAt,
  });
}

class PeriodDistanceBucket {
  final String label;
  final double distanceKm;
  final int activityCount;
  final DateTime periodStart;

  const PeriodDistanceBucket({
    required this.label,
    required this.distanceKm,
    required this.activityCount,
    required this.periodStart,
  });
}

class WeeklyProgressPoint {
  final DateTime weekStart;
  final double distanceKm;
  final int movingTimeSec;
  final double elevationGainM;
  final int activityCount;

  const WeeklyProgressPoint({
    required this.weekStart,
    required this.distanceKm,
    required this.movingTimeSec,
    required this.elevationGainM,
    required this.activityCount,
  });
}

class StreakDayInfo {
  final DateTime date;
  final String dayLetter; // M, T, W, T, F, S, S
  final int dayNumber;
  final bool hasRun;
  final bool isToday;

  const StreakDayInfo({
    required this.date,
    required this.dayLetter,
    required this.dayNumber,
    required this.hasRun,
    required this.isToday,
  });
}

class StreakInfo {
  final int currentStreakWeeks;
  final List<StreakDayInfo> weekDays;
  final int runsThisWeek;

  const StreakInfo({
    required this.currentStreakWeeks,
    required this.weekDays,
    required this.runsThisWeek,
  });
}

class YearInSportSummary {
  final int year;
  final double totalDistanceKm;
  final int totalRuns;
  final int totalMovingTimeSec;
  final double totalElevationGainM;
  final double longestRunKm;
  final String longestRunTitle;
  final double fastestPaceSecPerKm;
  final int activeDays;
  final ActivityType topSport;
  final List<PersonalRecord> prs;

  const YearInSportSummary({
    required this.year,
    required this.totalDistanceKm,
    required this.totalRuns,
    required this.totalMovingTimeSec,
    required this.totalElevationGainM,
    required this.longestRunKm,
    required this.longestRunTitle,
    required this.fastestPaceSecPerKm,
    required this.activeDays,
    required this.topSport,
    required this.prs,
  });
}

class FitnessDayPoint {
  final DateTime date;
  final double ctl;
  final double atl;
  final double tsb;
  final double dailyEffort;

  const FitnessDayPoint({
    required this.date,
    required this.ctl,
    required this.atl,
    required this.tsb,
    required this.dailyEffort,
  });
}

class ShoeUsageSummary {
  final RunningShoe shoe;
  final double loggedKm;
  final double totalKm;
  final double usageRatio;
  final bool needsRetirementAlert;

  const ShoeUsageSummary({
    required this.shoe,
    required this.loggedKm,
    required this.totalKm,
    required this.usageRatio,
    required this.needsRetirementAlert,
  });
}
