import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/activity.dart';
import '../models/analytics_models.dart';
import '../models/shoe.dart';
import '../theme/kaden_colors.dart';
import 'gps_filter.dart';

class PaceSegmentPolyline {
  final List<TrackPoint> points;
  final Color color;

  const PaceSegmentPolyline({required this.points, required this.color});
}

/// Pure local Pro analytics engine for Kaden.
class AnalyticsEngine {
  AnalyticsEngine._();

  static double totalDistanceMeters(List<TrackPoint> points) {
    if (points.length < 2) return 0.0;
    double sum = 0.0;
    for (int i = 1; i < points.length; i++) {
      sum += GpsFilter.haversineMeters(
        points[i - 1].lat,
        points[i - 1].lng,
        points[i].lat,
        points[i].lng,
      );
    }
    return sum;
  }

  /// Noise-smoothed cumulative elevation gain & loss using 3-point moving avg + 1.8m deadband.
  static ({double gain, double loss}) computeElevation(List<TrackPoint> points) {
    if (points.length < 2) return (gain: 0.0, loss: 0.0);
    final smoothed = List<double>.generate(points.length, (i) {
      if (i == 0 || i == points.length - 1) return points[i].elevationM;
      return (points[i - 1].elevationM +
              points[i].elevationM +
              points[i + 1].elevationM) /
          3.0;
    });

    double gain = 0.0;
    double loss = 0.0;
    double anchor = smoothed.first;
    const threshold = 1.8;

    for (int i = 1; i < smoothed.length; i++) {
      final delta = smoothed[i] - anchor;
      if (delta >= threshold) {
        gain += delta;
        anchor = smoothed[i];
      } else if (delta <= -threshold) {
        loss += -delta;
        anchor = smoothed[i];
      }
    }
    return (gain: gain, loss: loss);
  }

  /// Minetti (2002) metabolic energy cost polynomial for Grade Adjusted Pace (GAP).
  ///
  /// Uphill grades produce a lower (faster) equivalent flat sec/km than raw pace.
  static double calculateGapSecPerKm(double paceSecPerKm, double gradeRatio) {
    if (paceSecPerKm <= 0) return 0.0;
    final i = gradeRatio.clamp(-0.25, 0.25);
    final costGrade = 155.4 * math.pow(i, 5) -
        30.4 * math.pow(i, 4) -
        43.3 * math.pow(i, 3) +
        46.3 * math.pow(i, 2) +
        19.5 * i +
        3.6;
    const costFlat = 3.6;
    final factor = (costGrade / costFlat).clamp(0.75, 2.25);
    return paceSecPerKm / factor;
  }

  static double averageGapFromPoints(
    List<TrackPoint> points,
    double fallbackPaceSecPerKm,
  ) {
    if (points.length < 2) return fallbackPaceSecPerKm;
    double weightedGap = 0.0;
    double totalDist = 0.0;
    for (int i = 1; i < points.length; i++) {
      final dist = GpsFilter.haversineMeters(
        points[i - 1].lat,
        points[i - 1].lng,
        points[i].lat,
        points[i].lng,
      );
      final dt = points[i].timestampSec - points[i - 1].timestampSec;
      if (dist < 2.0 || dt <= 0) continue;
      final segPace = (dt / dist) * 1000.0;
      final grade = (points[i].elevationM - points[i - 1].elevationM) / dist;
      final gap = calculateGapSecPerKm(segPace.clamp(150.0, 900.0), grade);
      weightedGap += gap * dist;
      totalDist += dist;
    }
    if (totalDist <= 0) return fallbackPaceSecPerKm;
    return weightedGap / totalDist;
  }

  /// Computes 1 km splits plus any partial final split >= 50 m.
  static List<ActivitySplit> computeSplits(List<TrackPoint> points) {
    if (points.length < 2) return const [];
    final splits = <ActivitySplit>[];
    int kmIndex = 1;
    double accDist = 0.0;
    int splitStartSec = points.first.timestampSec;
    double splitStartEle = points.first.elevationM;

    for (int i = 1; i < points.length; i++) {
      final prev = points[i - 1];
      final curr = points[i];
      final segDist = GpsFilter.haversineMeters(
        prev.lat,
        prev.lng,
        curr.lat,
        curr.lng,
      );
      final prevDist = accDist;
      accDist += segDist;

      while (accDist >= 1000.0) {
        final needed = 1000.0 - prevDist;
        final segDt = math.max(0, curr.timestampSec - prev.timestampSec);
        final ratio = segDist > 0 ? (needed / segDist).clamp(0.0, 1.0) : 1.0;
        final crossTime = prev.timestampSec + (segDt * ratio).round();
        final crossEle = prev.elevationM + (curr.elevationM - prev.elevationM) * ratio;
        final duration = math.max(1, crossTime - splitStartSec);
        splits.add(
          ActivitySplit(
            index: kmIndex,
            distanceM: 1000.0,
            durationSec: duration,
            paceSecPerKm: duration.toDouble(),
            elevationDeltaM: crossEle - splitStartEle,
            isPartial: false,
          ),
        );
        kmIndex++;
        accDist -= 1000.0;
        splitStartSec = crossTime;
        splitStartEle = crossEle;
        // Stop repeating on micro steps
        if (accDist < 1000.0) break;
      }
    }

    if (accDist >= 50.0) {
      final duration = math.max(1, points.last.timestampSec - splitStartSec);
      final pace = (duration / accDist) * 1000.0;
      splits.add(
        ActivitySplit(
          index: kmIndex,
          distanceM: accDist,
          durationSec: duration,
          paceSecPerKm: pace,
          elevationDeltaM: points.last.elevationM - splitStartEle,
          isPartial: true,
        ),
      );
    }

    return splits;
  }

  /// Finds the fastest sustained ~150m rolling pace (lower sec/km = faster).
  static double computeMaxPaceSecPerKm(List<TrackPoint> points) {
    if (points.length < 2) return 0.0;
    double best = double.infinity;
    int start = 0;
    double windowDist = 0.0;

    for (int end = 1; end < points.length; end++) {
      windowDist += GpsFilter.haversineMeters(
        points[end - 1].lat,
        points[end - 1].lng,
        points[end].lat,
        points[end].lng,
      );
      while (windowDist > 220.0 && start < end - 1) {
        final drop = GpsFilter.haversineMeters(
          points[start].lat,
          points[start].lng,
          points[start + 1].lat,
          points[start + 1].lng,
        );
        if (windowDist - drop >= 120.0) {
          windowDist -= drop;
          start++;
        } else {
          break;
        }
      }
      if (windowDist >= 100.0) {
        final dt = points[end].timestampSec - points[start].timestampSec;
        if (dt > 0) {
          final pace = (dt / windowDist) * 1000.0;
          if (pace >= 120.0 && pace < best) {
            best = pace;
          }
        }
      }
    }

    if (best.isFinite) return best;
    final totalDist = totalDistanceMeters(points);
    final totalDt = points.last.timestampSec - points.first.timestampSec;
    if (totalDist > 0 && totalDt > 0) {
      return (totalDt / totalDist) * 1000.0;
    }
    return 0.0;
  }

  static int estimateCalories({
    required double distanceM,
    required double elevationGainM,
    double weightKg = 68.0,
  }) {
    final km = math.max(0.0, distanceM / 1000.0);
    final base = km * weightKg * 1.036;
    final climbBonus = math.max(0.0, elevationGainM) * 0.45;
    return (base + climbBonus).round();
  }

  /// Local effort score derived from duration, pace intensity, and climb.
  static int estimateRelativeEffort({
    required int movingTimeSec,
    required double avgPaceSecPerKm,
    required double elevationGainM,
  }) {
    if (movingTimeSec <= 0 || avgPaceSecPerKm <= 0) return 0;
    final minutes = movingTimeSec / 60.0;
    final intensity = (310.0 / avgPaceSecPerKm.clamp(160.0, 720.0)).clamp(0.55, 1.85);
    final climbBonus = math.max(0.0, elevationGainM) * 0.08;
    return (minutes * intensity * 1.9 + climbBonus).round().clamp(1, 500);
  }

  /// Detects fastest personal efforts across 400m, 1K, 5K, 10K, HM, and Marathon.
  static List<PersonalRecord> detectPersonalRecords(List<Activity> activities) {
    const targets = <(String, double)>[
      ('400m', 400.0),
      ('1K', 1000.0),
      ('5K', 5000.0),
      ('10K', 10000.0),
      ('Half Marathon', 21097.5),
      ('Marathon', 42195.0),
    ];

    final records = <PersonalRecord>[];
    for (final (label, targetDist) in targets) {
      PersonalRecord? best;
      for (final act in activities) {
        if (act.distanceM < targetDist * 0.99 || act.movingTimeSec <= 0) {
          continue;
        }
        final windowSec = _bestWindowTimeSec(act, targetDist);
        if (windowSec == null || windowSec <= 0) continue;
        final pace = windowSec / (targetDist / 1000.0);
        if (best == null || windowSec < best.timeSec) {
          best = PersonalRecord(
            label: label,
            distanceM: targetDist,
            timeSec: windowSec.round(),
            paceSecPerKm: pace,
            activityId: act.id,
            achievedAt: act.startedAt,
          );
        }
      }
      if (best != null) records.add(best);
    }
    return records;
  }

  static double? _bestWindowTimeSec(Activity act, double targetDist) {
    final pts = act.trackPoints;
    if (pts.length >= 2) {
      final cumDist = List<double>.filled(pts.length, 0.0);
      for (int i = 1; i < pts.length; i++) {
        cumDist[i] = cumDist[i - 1] +
            GpsFilter.haversineMeters(
              pts[i - 1].lat,
              pts[i - 1].lng,
              pts[i].lat,
              pts[i].lng,
            );
      }
      if (cumDist.last >= targetDist * 0.99) {
        double best = double.infinity;
        int j = 0;
        for (int i = 0; i < pts.length; i++) {
          final targetEnd = cumDist[i] + targetDist;
          while (j < pts.length - 1 && cumDist[j] < targetEnd) {
            j++;
          }
          final spanDist = cumDist[j] - cumDist[i];
          if (spanDist >= targetDist * 0.99) {
            final dt = (pts[j].timestampSec - pts[i].timestampSec).toDouble();
            if (dt > 0) {
              final scaled = dt * (targetDist / spanDist);
              if (scaled < best) best = scaled;
            }
          }
        }
        if (best.isFinite) return best;
      }
    }

    if (act.splits.isNotEmpty && targetDist >= 1000.0) {
      final needed = (targetDist / 1000.0).floor();
      if (act.splits.length >= needed && needed >= 1) {
        double best = double.infinity;
        for (int i = 0; i <= act.splits.length - needed; i++) {
          double sumD = 0;
          double sumT = 0;
          for (int k = i; k < i + needed; k++) {
            sumD += act.splits[k].distanceM;
            sumT += act.splits[k].durationSec;
          }
          if (sumD >= targetDist * 0.96 && sumT > 0) {
            final scaled = sumT * (targetDist / sumD);
            if (scaled < best) best = scaled;
          }
        }
        if (best.isFinite) return best;
      }
    }

    if (act.distanceM <= 0) return null;
    return (act.movingTimeSec / act.distanceM) * targetDist;
  }

  /// Accumulates total shoe distance and triggers retirement alert at >= 90%.
  static List<ShoeUsageSummary> computeShoeSummaries(
    List<RunningShoe> shoes,
    List<Activity> activities,
  ) {
    final loggedByShoe = <String, double>{};
    for (final act in activities) {
      final id = act.shoeId;
      if (id == null || id.isEmpty) continue;
      loggedByShoe[id] = (loggedByShoe[id] ?? 0.0) + (act.distanceM / 1000.0);
    }
    return shoes.map((shoe) {
      final loggedKm = loggedByShoe[shoe.id] ?? 0.0;
      final totalKm = shoe.initialDistanceKm + loggedKm;
      final maxKm = math.max(1.0, shoe.maxDistanceKm);
      final ratio = totalKm / maxKm;
      final needsAlert = !shoe.isRetired && ratio >= 0.90;
      return ShoeUsageSummary(
        shoe: shoe,
        loggedKm: loggedKm,
        totalKm: totalKm,
        usageRatio: ratio,
        needsRetirementAlert: needsAlert,
      );
    }).toList();
  }

  static List<PeriodDistanceBucket> computePeriodBuckets(
    List<Activity> activities,
    ProgressRange range, {
    DateTime? now,
  }) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final buckets = <PeriodDistanceBucket>[];

    if (range == ProgressRange.weekly) {
      final weekStart = today.subtract(Duration(days: today.weekday - 1));
      const months = ['J', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D'];
      for (int w = 7; w >= 0; w--) {
        final start = weekStart.subtract(Duration(days: w * 7));
        final end = start.add(const Duration(days: 7));
        double km = 0;
        int count = 0;
        for (final act in activities) {
          if (!act.startedAt.isBefore(start) && act.startedAt.isBefore(end)) {
            km += act.distanceM / 1000.0;
            count++;
          }
        }
        buckets.add(
          PeriodDistanceBucket(
            label: '${start.day}${months[start.month - 1]}',
            distanceKm: km,
            activityCount: count,
            periodStart: start,
          ),
        );
      }
      return buckets;
    }

    if (range == ProgressRange.monthly) {
      const monthNames = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];
      for (int m = 5; m >= 0; m--) {
        final start = DateTime(today.year, today.month - m, 1);
        final end = DateTime(start.year, start.month + 1, 1);
        double km = 0;
        int count = 0;
        for (final act in activities) {
          if (!act.startedAt.isBefore(start) && act.startedAt.isBefore(end)) {
            km += act.distanceM / 1000.0;
            count++;
          }
        }
        buckets.add(
          PeriodDistanceBucket(
            label: monthNames[start.month - 1],
            distanceKm: km,
            activityCount: count,
            periodStart: start,
          ),
        );
      }
      return buckets;
    }

    // Yearly (last 4 years)
    for (int y = 3; y >= 0; y--) {
      final year = today.year - y;
      final start = DateTime(year, 1, 1);
      final end = DateTime(year + 1, 1, 1);
      double km = 0;
      int count = 0;
      for (final act in activities) {
        if (!act.startedAt.isBefore(start) && act.startedAt.isBefore(end)) {
          km += act.distanceM / 1000.0;
          count++;
        }
      }
      buckets.add(
        PeriodDistanceBucket(
          label: '$year',
          distanceKm: km,
          activityCount: count,
          periodStart: start,
        ),
      );
    }
    return buckets;
  }

  static List<FitnessDayPoint> computeFitnessFreshness(
    List<Activity> activities, {
    int days = 60,
    DateTime? endDate,
  }) {
    final ref = endDate ?? DateTime.now();
    final end = DateTime(ref.year, ref.month, ref.day);
    final effortByDay = <DateTime, double>{};
    for (final act in activities) {
      final day = DateTime(act.startedAt.year, act.startedAt.month, act.startedAt.day);
      effortByDay[day] = (effortByDay[day] ?? 0.0) + act.relativeEffort.toDouble();
    }

    double ctl = activities.isEmpty ? 0.0 : 22.0;
    double atl = activities.isEmpty ? 0.0 : 20.0;
    const kCtl = 2.0 / (42.0 + 1.0);
    const kAtl = 2.0 / (7.0 + 1.0);

    final out = <FitnessDayPoint>[];
    for (int offset = days - 1; offset >= 0; offset--) {
      final day = end.subtract(Duration(days: offset));
      final effort = effortByDay[day] ?? 0.0;
      ctl += (effort - ctl) * kCtl;
      atl += (effort - atl) * kAtl;
      out.add(
        FitnessDayPoint(
          date: day,
          ctl: double.parse(ctl.toStringAsFixed(1)),
          atl: double.parse(atl.toStringAsFixed(1)),
          tsb: double.parse((ctl - atl).toStringAsFixed(1)),
          dailyEffort: effort,
        ),
      );
    }
    return out;
  }

  /// Buckets consecutive GPS segments into pace colors for Activity Detail maps.
  static List<PaceSegmentPolyline> computePaceColorSegments(
    List<TrackPoint> points,
  ) {
    if (points.length < 2) return const [];
    final rawPaces = <double>[];
    for (int i = 1; i < points.length; i++) {
      final d = GpsFilter.haversineMeters(
        points[i - 1].lat,
        points[i - 1].lng,
        points[i].lat,
        points[i].lng,
      );
      final dt = math.max(1, points[i].timestampSec - points[i - 1].timestampSec);
      rawPaces.add(d >= 1.5 ? ((dt / d) * 1000.0).clamp(180.0, 660.0) : 330.0);
    }
    final sorted = [...rawPaces]..sort();
    final fastCut = sorted[(sorted.length * 0.30).floor().clamp(0, sorted.length - 1)];
    final slowCut = sorted[(sorted.length * 0.72).floor().clamp(0, sorted.length - 1)];

    Color colorFor(double pace) {
      if (pace <= fastCut) return KadenColors.primaryOrange;
      if (pace <= slowCut) return KadenColors.secondaryCoral;
      return KadenColors.paceBlue;
    }

    final segments = <PaceSegmentPolyline>[];
    var currentColor = colorFor(rawPaces.first);
    var currentPts = <TrackPoint>[points.first, points[1]];

    for (int i = 1; i < rawPaces.length; i++) {
      final c = colorFor(rawPaces[i]);
      if (c == currentColor) {
        currentPts.add(points[i + 1]);
      } else {
        segments.add(PaceSegmentPolyline(points: currentPts, color: currentColor));
        currentColor = c;
        currentPts = <TrackPoint>[points[i], points[i + 1]];
      }
    }
    segments.add(PaceSegmentPolyline(points: currentPts, color: currentColor));
    return segments;
  }

  /// Computes the local weekly streak count and the 7-day strip (Mon..Sun) for the current week.
  static StreakInfo computeStreakInfo(
    List<Activity> activities, {
    DateTime? now,
  }) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final weekStart = today.subtract(Duration(days: today.weekday - 1));
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    final activeDateKeys = <DateTime>{};
    final activeWeeks = <DateTime>{};
    for (final act in activities) {
      final local = act.startedAt.toLocal();
      final day = DateTime(local.year, local.month, local.day);
      activeDateKeys.add(day);
      activeWeeks.add(day.subtract(Duration(days: day.weekday - 1)));
    }

    int runsThisWeek = 0;
    final weekDays = List<StreakDayInfo>.generate(7, (i) {
      final day = weekStart.add(Duration(days: i));
      final hasRun = activeDateKeys.contains(day);
      if (hasRun) runsThisWeek++;
      return StreakDayInfo(
        date: day,
        dayLetter: letters[i],
        dayNumber: day.day,
        hasRun: hasRun,
        isToday: day == today,
      );
    });

    // Count consecutive active weeks ending at current week (or previous week if today/this week has none yet).
    int streak = 0;
    DateTime cursor = activeWeeks.contains(weekStart)
        ? weekStart
        : weekStart.subtract(const Duration(days: 7));
    while (activeWeeks.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 7));
    }

    return StreakInfo(
      currentStreakWeeks: streak,
      weekDays: weekDays,
      runsThisWeek: runsThisWeek,
    );
  }

  /// Aggregates the past 12 weeks (oldest -> latest) for the Strava-style line chart.
  static List<WeeklyProgressPoint> computeWeeklyProgress12Weeks(
    List<Activity> activities, {
    ActivityType? filterType,
    DateTime? now,
  }) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final currentWeekStart = today.subtract(Duration(days: today.weekday - 1));

    final filtered = filterType == null
        ? activities
        : activities.where((a) => a.type == filterType).toList();

    final points = <WeeklyProgressPoint>[];
    for (int w = 11; w >= 0; w--) {
      final start = currentWeekStart.subtract(Duration(days: w * 7));
      final end = start.add(const Duration(days: 7));
      double km = 0.0;
      int movingSec = 0;
      double elevM = 0.0;
      int count = 0;
      for (final act in filtered) {
        final local = act.startedAt.toLocal();
        final day = DateTime(local.year, local.month, local.day);
        if (!day.isBefore(start) && day.isBefore(end)) {
          km += act.distanceM / 1000.0;
          movingSec += act.movingTimeSec;
          elevM += act.elevationGainM;
          count++;
        }
      }
      points.add(
        WeeklyProgressPoint(
          weekStart: start,
          distanceKm: km,
          movingTimeSec: movingSec,
          elevationGainM: elevM,
          activityCount: count,
        ),
      );
    }
    return points;
  }

  /// Computes a 100% free local "Year In Sport" recap summary for the given year.
  static YearInSportSummary computeYearInSport(
    List<Activity> activities, {
    int? year,
  }) {
    final targetYear = year ?? DateTime.now().year;
    final inYear =
        activities.where((a) => a.startedAt.toLocal().year == targetYear).toList();

    double totalKm = 0.0;
    int totalMovingSec = 0;
    double totalElevM = 0.0;
    double longestKm = 0.0;
    String longestTitle = '—';
    double fastestPace = 0.0;
    final activeDays = <DateTime>{};
    final sportCounts = <ActivityType, int>{};

    for (final act in inYear) {
      final km = act.distanceM / 1000.0;
      totalKm += km;
      totalMovingSec += act.movingTimeSec;
      totalElevM += act.elevationGainM;
      final local = act.startedAt.toLocal();
      activeDays.add(DateTime(local.year, local.month, local.day));
      sportCounts[act.type] = (sportCounts[act.type] ?? 0) + 1;
      if (km > longestKm) {
        longestKm = km;
        longestTitle = act.title;
      }
      if (act.avgPaceSecPerKm > 0 &&
          (fastestPace == 0.0 || act.avgPaceSecPerKm < fastestPace)) {
        fastestPace = act.avgPaceSecPerKm;
      }
    }

    ActivityType topSport = ActivityType.run;
    int maxCount = -1;
    sportCounts.forEach((k, v) {
      if (v > maxCount) {
        maxCount = v;
        topSport = k;
      }
    });

    return YearInSportSummary(
      year: targetYear,
      totalDistanceKm: totalKm,
      totalRuns: inYear.length,
      totalMovingTimeSec: totalMovingSec,
      totalElevationGainM: totalElevM,
      longestRunKm: longestKm,
      longestRunTitle: longestTitle,
      fastestPaceSecPerKm: fastestPace,
      activeDays: activeDays.length,
      topSport: topSport,
      prs: detectPersonalRecords(inYear),
    );
  }
}
