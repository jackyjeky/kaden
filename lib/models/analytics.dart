class FitnessDayPoint {
  final DateTime date;
  final double fitnessCtl; // 42-day EMA
  final double fatigueAtl; // 7-day EMA
  final double formTsb; // CTL - ATL
  final double dailyEffort;

  const FitnessDayPoint({
    required this.date,
    required this.fitnessCtl,
    required this.fatigueAtl,
    required this.formTsb,
    required this.dailyEffort,
  });
}

class WeeklySummary {
  final DateTime weekStart;
  final double distanceKm;
  final int movingTimeSec;
  final double elevationGainM;
  final int relativeEffort;
  final int activityCount;

  const WeeklySummary({
    required this.weekStart,
    required this.distanceKm,
    required this.movingTimeSec,
    required this.elevationGainM,
    required this.relativeEffort,
    required this.activityCount,
  });
}

class PersonalRecord {
  final String label; // 400m, 1K, 1 Mile, 5K, 10K, Half Marathon
  final double distanceM;
  final int timeSec;
  final double paceSecPerKm;
  final String activityId;
  final DateTime date;

  const PersonalRecord({
    required this.label,
    required this.distanceM,
    required this.timeSec,
    required this.paceSecPerKm,
    required this.activityId,
    required this.date,
  });
}

class ZoneBucket {
  final int zone; // 1..5
  final String label;
  final String rangeLabel;
  final int seconds;
  final double percentage; // 0..1

  const ZoneBucket({
    required this.zone,
    required this.label,
    required this.rangeLabel,
    required this.seconds,
    required this.percentage,
  });
}
