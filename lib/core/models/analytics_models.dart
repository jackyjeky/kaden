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
