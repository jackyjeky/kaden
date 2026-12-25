import 'dart:math' as math;
import '../models/activity.dart';
import '../models/analytics.dart';
import '../models/athlete.dart';
import '../models/segment.dart';

class AnalyticsEngine {
  static const double _earthRadiusM = 6371000.0;

  static double distanceMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    final dLat = _degToRad(lat2 - lat1);
    final dLng = _degToRad(lng2 - lng1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degToRad(lat1)) *
            math.cos(_degToRad(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return _earthRadiusM * c;
  }

  static double _degToRad(double deg) => deg * (math.pi / 180.0);

  static double totalDistance(List<TrackPoint> points) {
    if (points.length < 2) return 0;
    double sum = 0;
    for (int i = 1; i < points.length; i++) {
      sum += distanceMeters(
        points[i - 1].lat,
        points[i - 1].lng,
        points[i].lat,
        points[i].lng,
      );
    }
    return sum;
  }

  /// Noise-smoothed cumulative elevation gain & loss using a small deadband.
  static ({double gain, double loss}) computeElevation(List<TrackPoint> points) {
    if (points.length < 2) return (gain: 0, loss: 0);
    // Simple 3-point moving average to reduce GPS barometric jitter
    final smoothed = List<double>.generate(points.length, (i) {
      if (i == 0 || i == points.length - 1) return points[i].elevationM;
      return (points[i - 1].elevationM +
              points[i].elevationM +
              points[i + 1].elevationM) /
          3.0;
    });

    double gain = 0;
    double loss = 0;
    double anchor = smoothed.first;
    const double threshold = 1.8;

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

  /// Minetti metabolic cost polynomial to approximate Grade-Adjusted Pace (GAP).
  static double calculateGapSecPerKm(double paceSecPerKm, double gradeRatio) {
    if (paceSecPerKm <= 0) return 0;
    final i = gradeRatio.clamp(-0.25, 0.25);
    // Minetti et al. (2002) J/(kg·m) energy cost of running
    final costGrade = 155.4 * math.pow(i, 5) -
        30.4 * math.pow(i, 4) -
        43.3 * math.pow(i, 3) +
        46.3 * math.pow(i, 2) +
        19.5 * i +
        3.6;
    const double costFlat = 3.6;
    final factor = (costGrade / costFlat).clamp(0.75, 2.2);
    return paceSecPerKm / factor;
  }

  static double averageGapFromPoints(
    List<TrackPoint> points,
    double fallbackPaceSecPerKm,
  ) {
    if (points.length < 2) return fallbackPaceSecPerKm;
    double weightedGap = 0;
    double totalDist = 0;
    for (int i = 1; i < points.length; i++) {
      final dist = distanceMeters(
        points[i - 1].lat,
        points[i - 1].lng,
        points[i].lat,
        points[i].lng,
      );
      final dt = points[i].timestampSec - points[i - 1].timestampSec;
      if (dist < 2 || dt <= 0) continue;
      final segPace = (dt / dist) * 1000.0;
      final grade = (points[i].elevationM - points[i - 1].elevationM) / dist;
      final gap = calculateGapSecPerKm(segPace.clamp(150, 900), grade);
      weightedGap += gap * dist;
      totalDist += dist;
    }
    if (totalDist <= 0) return fallbackPaceSecPerKm;
    return weightedGap / totalDist;
  }

  static List<ActivitySplit> computeSplits(List<TrackPoint> points) {
    if (points.length < 2) return const [];
    final splits = <ActivitySplit>[];
    int kmIndex = 1;
    double accDist = 0;
    int splitStartTime = points.first.timestampSec;
    double splitStartEle = points.first.elevationM;
    int hrSum = 0;
    int hrCount = 0;

    for (int i = 1; i < points.length; i++) {
      final segDist = distanceMeters(
        points[i - 1].lat,
        points[i - 1].lng,
        points[i].lat,
        points[i].lng,
      );
      accDist += segDist;
      if (points[i].heartRate > 0) {
        hrSum += points[i].heartRate;
        hrCount++;
      }

      if (accDist >= 1000.0) {
        final duration =
            (points[i].timestampSec - splitStartTime).clamp(1, 36000);
        final pace = (duration / accDist) * 1000.0;
        splits.add(
          ActivitySplit(
            kmIndex: kmIndex,
            distanceM: accDist,
            durationSec: duration,
            paceSecPerKm: pace,
            elevationDeltaM: points[i].elevationM - splitStartEle,
            avgHr: hrCount > 0 ? (hrSum / hrCount).round() : 0,
          ),
        );
        kmIndex++;
        accDist = 0;
        splitStartTime = points[i].timestampSec;
        splitStartEle = points[i].elevationM;
        hrSum = 0;
        hrCount = 0;
      }
    }

    if (accDist >= 100.0) {
      final duration =
          (points.last.timestampSec - splitStartTime).clamp(1, 36000);
      final pace = (duration / accDist) * 1000.0;
      splits.add(
        ActivitySplit(
          kmIndex: kmIndex,
          distanceM: accDist,
          durationSec: duration,
          paceSecPerKm: pace,
          elevationDeltaM: points.last.elevationM - splitStartEle,
          avgHr: hrCount > 0 ? (hrSum / hrCount).round() : 0,
        ),
      );
    }

    return splits;
  }

  static List<ZoneBucket> computeHrZones(
    Activity activity, {
    required int maxHr,
  }) {
    final safeMax = maxHr.clamp(140, 220);
    final counts = List<int>.filled(5, 0);

    if (activity.routePoints.length >= 2) {
      for (int i = 1; i < activity.routePoints.length; i++) {
        final hr = activity.routePoints[i].heartRate > 0
            ? activity.routePoints[i].heartRate
            : activity.avgHr;
        final dt = (activity.routePoints[i].timestampSec -
                activity.routePoints[i - 1].timestampSec)
            .clamp(1, 600);
        final ratio = hr / safeMax;
        final zoneIdx = ratio < 0.60
            ? 0
            : ratio < 0.72
                ? 1
                : ratio < 0.82
                    ? 2
                    : ratio < 0.91
                        ? 3
                        : 4;
        counts[zoneIdx] += dt;
      }
    } else {
      // Synthetic realistic distribution centered around avgHr
      final ratio = activity.avgHr / safeMax;
      final total = activity.movingTimeSec.clamp(60, 40000);
      final weights = ratio < 0.70
          ? [0.22, 0.56, 0.16, 0.05, 0.01]
          : ratio < 0.80
              ? [0.08, 0.30, 0.42, 0.16, 0.04]
              : [0.05, 0.14, 0.25, 0.38, 0.18];
      for (int z = 0; z < 5; z++) {
        counts[z] = (total * weights[z]).round();
      }
    }

    final totalSec = counts.fold<int>(0, (a, b) => a + b);
    final labels = ['Recovery', 'Endurance', 'Tempo', 'Threshold', 'Anaerobic'];
    final ranges = [
      '< ${(safeMax * 0.60).round()} bpm',
      '${(safeMax * 0.60).round()}–${(safeMax * 0.72).round()} bpm',
      '${(safeMax * 0.72).round()}–${(safeMax * 0.82).round()} bpm',
      '${(safeMax * 0.82).round()}–${(safeMax * 0.91).round()} bpm',
      '> ${(safeMax * 0.91).round()} bpm',
    ];

    final pcts = _largestRemainderPcts(counts, totalSec);
    return List.generate(5, (i) {
      return ZoneBucket(
        zone: i + 1,
        label: labels[i],
        rangeLabel: ranges[i],
        seconds: counts[i],
        percentage: pcts[i] / 100.0,
      );
    });
  }

  static List<int> _largestRemainderPcts(List<int> counts, int totalSec) {
    if (totalSec <= 0) return List<int>.filled(counts.length, 0);
    final exact = counts.map((c) => (c / totalSec) * 100.0).toList();
    final floors = exact.map((e) => e.floor()).toList();
    int remainder = 100 - floors.fold<int>(0, (a, b) => a + b);
    final order = List<int>.generate(counts.length, (i) => i)
      ..sort((a, b) => (exact[b] - floors[b]).compareTo(exact[a] - floors[a]));
    for (int i = 0; i < order.length && remainder > 0; i++) {
      if (counts[order[i]] > 0) {
        floors[order[i]]++;
        remainder--;
      }
    }
    return floors;
  }

  static List<ZoneBucket> computePaceZones(
    Activity activity, {
    required int thresholdPaceSecPerKm,
  }) {
    final t = thresholdPaceSecPerKm.clamp(190, 480);
    final counts = List<int>.filled(5, 0);

    if (activity.splits.isNotEmpty) {
      int lastZoneIdx = 0;
      int splitTimeSum = 0;
      for (final split in activity.splits) {
        final ratio = split.paceSecPerKm / t; // <1 is faster than threshold
        final zoneIdx = ratio > 1.25
            ? 0
            : ratio > 1.12
                ? 1
                : ratio > 1.03
                    ? 2
                    : ratio > 0.95
                        ? 3
                        : 4;
        counts[zoneIdx] += split.durationSec;
        splitTimeSum += split.durationSec;
        lastZoneIdx = zoneIdx;
      }
      final tailSec = activity.movingTimeSec - splitTimeSum;
      if (tailSec > 0 && tailSec < 180) {
        counts[lastZoneIdx] += tailSec;
      }
    } else {
      final total = activity.movingTimeSec.clamp(60, 40000);
      final ratio = activity.avgPaceSecPerKm / t;
      final weights = ratio > 1.18
          ? [0.25, 0.55, 0.15, 0.04, 0.01]
          : ratio > 1.05
              ? [0.06, 0.28, 0.44, 0.18, 0.04]
              : [0.04, 0.12, 0.24, 0.36, 0.24];
      for (int z = 0; z < 5; z++) {
        counts[z] = (total * weights[z]).round();
      }
    }

    final totalSec = counts.fold<int>(0, (a, b) => a + b);
    final labels = ['Active Rec', 'Endurance', 'Tempo', 'Threshold', 'VO₂ Max'];
    String fmt(double s) {
      final sec = s.round();
      return '${sec ~/ 60}:${(sec % 60).toString().padLeft(2, '0')}';
    }

    final ranges = [
      '> ${fmt(t * 1.25)} /km',
      '${fmt(t * 1.12)}–${fmt(t * 1.25)}',
      '${fmt(t * 1.03)}–${fmt(t * 1.12)}',
      '${fmt(t * 0.95)}–${fmt(t * 1.03)}',
      '< ${fmt(t * 0.95)} /km',
    ];

    final pcts = _largestRemainderPcts(counts, totalSec);
    return List.generate(5, (i) {
      return ZoneBucket(
        zone: i + 1,
        label: labels[i],
        rangeLabel: ranges[i],
        seconds: counts[i],
        percentage: pcts[i] / 100.0,
      );
    });
  }

  /// Weighted Relative Effort (Strava-style TRIMP derivative from HR zones).
  static int computeRelativeEffort(List<ZoneBucket> hrZones) {
    const weights = [0.6, 1.1, 2.2, 3.8, 6.2];
    double score = 0;
    for (int i = 0; i < hrZones.length && i < weights.length; i++) {
      score += (hrZones[i].seconds / 60.0) * weights[i];
    }
    return score.round().clamp(1, 500);
  }

  static int estimateRelativeEffort({
    required int movingTimeSec,
    required int avgHr,
    required int maxHr,
  }) {
    final safeMax = maxHr.clamp(140, 220);
    final intensity = (avgHr / safeMax).clamp(0.45, 1.0);
    final minutes = movingTimeSec / 60.0;
    final multiplier = intensity < 0.65
        ? 0.85
        : intensity < 0.75
            ? 1.55
            : intensity < 0.85
                ? 2.6
                : 4.1;
    return (minutes * multiplier).round().clamp(1, 500);
  }

  /// Computes daily CTL (Fitness, 42-day EMA), ATL (Fatigue, 7-day EMA),
  /// and TSB (Form = CTL - ATL) across [days] ending today.
  static List<FitnessDayPoint> computeFitnessFreshness(
    List<Activity> ownActivities, {
    int days = 90,
    DateTime? endDate,
  }) {
    final ref = endDate ?? DateTime.now();
    final end = DateTime(ref.year, ref.month, ref.day);
    final dailyMap = <DateTime, double>{};

    for (final act in ownActivities) {
      final key =
          DateTime(act.startedAt.year, act.startedAt.month, act.startedAt.day);
      dailyMap[key] = (dailyMap[key] ?? 0) + act.relativeEffort.toDouble();
    }

    // Seed baseline fitness so charts start gracefully rather than zero cliff
    double ctl = 28.0;
    double atl = 24.0;
    final kCtl = 2.0 / (42.0 + 1.0);
    final kAtl = 2.0 / (7.0 + 1.0);

    final out = <FitnessDayPoint>[];
    for (int offset = days - 1; offset >= 0; offset--) {
      final day = end.subtract(Duration(days: offset));
      final effort = dailyMap[day] ?? 0.0;
      ctl = ctl + (effort - ctl) * kCtl;
      atl = atl + (effort - atl) * kAtl;
      final tsb = ctl - atl;
      out.add(
        FitnessDayPoint(
          date: day,
          fitnessCtl: double.parse(ctl.toStringAsFixed(1)),
          fatigueAtl: double.parse(atl.toStringAsFixed(1)),
          formTsb: double.parse(tsb.toStringAsFixed(1)),
          dailyEffort: effort,
        ),
      );
    }
    return out;
  }

  static List<WeeklySummary> computeWeeklySummaries(
    List<Activity> ownActivities, {
    int weeks = 12,
    DateTime? now,
  }) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final currentWeekStart = today.subtract(Duration(days: today.weekday - 1));

    final summaries = <WeeklySummary>[];
    for (int w = weeks - 1; w >= 0; w--) {
      final start = currentWeekStart.subtract(Duration(days: w * 7));
      final end = start.add(const Duration(days: 7));
      double dist = 0;
      int time = 0;
      double elev = 0;
      int effort = 0;
      int count = 0;

      for (final act in ownActivities) {
        if (!act.startedAt.isBefore(start) && act.startedAt.isBefore(end)) {
          dist += act.distanceM / 1000.0;
          time += act.movingTimeSec;
          elev += act.elevationGainM;
          effort += act.relativeEffort;
          count++;
        }
      }

      summaries.add(
        WeeklySummary(
          weekStart: start,
          distanceKm: dist,
          movingTimeSec: time,
          elevationGainM: elev,
          relativeEffort: effort,
          activityCount: count,
        ),
      );
    }
    return summaries;
  }

  static List<PersonalRecord> computePersonalRecords(
    List<Activity> ownActivities,
  ) {
    final targets = <(String, double)>[
      ('400m', 400),
      ('1K', 1000),
      ('1 Mile', 1609.34),
      ('5K', 5000),
      ('10K', 10000),
      ('Half Marathon', 21097.5),
    ];

    final records = <PersonalRecord>[];
    final runActs = ownActivities
        .where((a) =>
            a.sportType == SportType.run || a.sportType == SportType.trailRun)
        .toList();

    for (final (label, targetDist) in targets) {
      PersonalRecord? best;
      for (final act in runActs) {
        if (act.distanceM < targetDist * 0.98) continue;
        // Prefer split-based window if available, else scaled moving time
        double estimatedPace = act.avgPaceSecPerKm;
        if (act.splits.isNotEmpty && targetDist <= 10000) {
          final neededKms = math.max(1, (targetDist / 1000.0).ceil());
          if (act.splits.length >= neededKms) {
            double bestWindowPace = double.infinity;
            for (int i = 0; i <= act.splits.length - neededKms; i++) {
              double sumD = 0;
              double sumT = 0;
              for (int j = i; j < i + neededKms; j++) {
                sumD += act.splits[j].distanceM;
                sumT += act.splits[j].durationSec;
              }
              if (sumD > 0) {
                final wp = (sumT / sumD) * 1000.0;
                if (wp < bestWindowPace) bestWindowPace = wp;
              }
            }
            if (bestWindowPace.isFinite) {
              estimatedPace = bestWindowPace;
            }
          }
        } else if (targetDist < act.distanceM * 0.8) {
          // Slight fatigue adjustment when estimating shorter PR inside long run
          estimatedPace = act.avgPaceSecPerKm * 0.96;
        }
        final estTime = ((targetDist / 1000.0) * estimatedPace).round();
        if (best == null || estTime < best.timeSec) {
          best = PersonalRecord(
            label: label,
            distanceM: targetDist,
            timeSec: estTime,
            paceSecPerKm: estimatedPace,
            activityId: act.id,
            date: act.startedAt,
          );
        }
      }
      if (best != null) records.add(best);
    }
    return records;
  }

  static List<String> matchSegments(
    List<TrackPoint> routePoints,
    List<Segment> segments,
  ) {
    if (routePoints.length < 2) return const [];
    final matched = <String>[];
    for (final seg in segments) {
      if (seg.points.isEmpty) continue;
      final start = seg.points.first;
      final mid = seg.points[seg.points.length ~/ 2];
      final end = seg.points.last;

      bool nearStart = false;
      bool nearMid = false;
      bool nearEnd = false;
      for (final p in routePoints) {
        if (!nearStart &&
            distanceMeters(p.lat, p.lng, start.lat, start.lng) <= 350) {
          nearStart = true;
        }
        if (!nearMid && distanceMeters(p.lat, p.lng, mid.lat, mid.lng) <= 350) {
          nearMid = true;
        }
        if (!nearEnd && distanceMeters(p.lat, p.lng, end.lat, end.lng) <= 350) {
          nearEnd = true;
        }
        if (nearStart && nearMid && nearEnd) break;
      }
      if (nearStart && nearMid && nearEnd) {
        matched.add(seg.id);
      }
    }
    return matched;
  }

  static List<Activity> findMatchedRuns(
    Activity target,
    List<Activity> candidates,
  ) {
    if (target.routePoints.isEmpty) return const [];
    final tStart = target.routePoints.first;
    return candidates.where((c) {
      if (c.id == target.id || c.routePoints.isEmpty) return false;
      if (c.sportType != target.sportType) return false;
      final distRatio =
          (c.distanceM - target.distanceM).abs() / math.max(target.distanceM, 1);
      if (distRatio > 0.16) return false;
      final dStart = distanceMeters(
        tStart.lat,
        tStart.lng,
        c.routePoints.first.lat,
        c.routePoints.first.lng,
      );
      return dStart <= 800;
    }).toList()
      ..sort((a, b) => a.startedAt.compareTo(b.startedAt));
  }

  /// Trims track points falling inside enabled Privacy Zones (start/end masking).
  static List<TrackPoint> applyPrivacyZones(
    List<TrackPoint> points,
    List<PrivacyZone> zones, {
    required bool hideStartEnd,
  }) {
    if (!hideStartEnd || points.length < 6) return points;
    final enabled = zones.where((z) => z.enabled).toList();
    if (enabled.isEmpty) {
      // Fallback: hide first & last ~3% of route
      final trim = math.max(1, (points.length * 0.05).round());
      if (points.length <= trim * 2 + 2) return points;
      return points.sublist(trim, points.length - trim);
    }

    int startIdx = 0;
    while (startIdx < points.length - 3) {
      final p = points[startIdx];
      final inside = enabled.any(
        (z) => distanceMeters(p.lat, p.lng, z.lat, z.lng) <= z.radiusMeters,
      );
      if (!inside) break;
      startIdx++;
    }

    int endIdx = points.length - 1;
    while (endIdx > startIdx + 2) {
      final p = points[endIdx];
      final inside = enabled.any(
        (z) => distanceMeters(p.lat, p.lng, z.lat, z.lng) <= z.radiusMeters,
      );
      if (!inside) break;
      endIdx--;
    }

    if (endIdx - startIdx < 2) return points;
    return points.sublist(startIdx, endIdx + 1);
  }
}
