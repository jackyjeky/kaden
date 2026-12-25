import 'dart:math' as math;
import '../models/activity.dart';

/// GPS distance math, outlier/jitter filtering, and auto-pause detection.
class GpsFilter {
  GpsFilter._();

  static const double _earthRadiusM = 6371000.0;

  /// Maximum acceptable horizontal GPS error radius (meters).
  static const double maxAcceptableAccuracyM = 35.0;

  /// Maximum realistic running/sprint speed before treating a point as a spike (m/s).
  /// 12.0 m/s == 43.2 km/h.
  static const double maxRealisticSpeedMps = 12.0;

  /// Minimum movement displacement to suppress stationary jitter drift (meters).
  static const double minDisplacementM = 2.0;

  /// Default speed threshold below which auto-pause considers the runner stopped (m/s).
  static const double defaultAutoPauseThresholdMps = 0.8;

  static double _degToRad(double deg) => deg * (math.pi / 180.0);

  /// Computes great-circle distance in meters using the Haversine formula.
  static double haversineMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    if (lat1 == lat2 && lng1 == lng2) return 0.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLng = _degToRad(lng2 - lng1);
    final sinLat = math.sin(dLat / 2);
    final sinLng = math.sin(dLng / 2);
    final a = sinLat * sinLat +
        math.cos(_degToRad(lat1)) *
            math.cos(_degToRad(lat2)) *
            sinLng *
            sinLng;
    final c = 2 * math.atan2(math.sqrt(a.clamp(0.0, 1.0)), math.sqrt((1 - a).clamp(0.0, 1.0)));
    return _earthRadiusM * c;
  }

  /// Validates a candidate GPS fix against accuracy, stationary drift, and spike speed.
  static bool isValidPoint(
    TrackPoint? previous,
    TrackPoint candidate, {
    double maxAccuracyM = maxAcceptableAccuracyM,
    double maxSpeedMps = maxRealisticSpeedMps,
    double minMoveM = minDisplacementM,
  }) {
    if (!candidate.lat.isFinite || !candidate.lng.isFinite) return false;
    if (candidate.lat.abs() > 90.0 || candidate.lng.abs() > 180.0) return false;
    if (candidate.accuracyM > maxAccuracyM) return false;
    if (previous == null) return true;

    final dt = candidate.timestampSec - previous.timestampSec;
    final dist = haversineMeters(
      previous.lat,
      previous.lng,
      candidate.lat,
      candidate.lng,
    );

    if (dist < minMoveM) return false;
    if (dt <= 0) return dist <= 20.0;
    final speedMps = dist / dt;
    return speedMps <= maxSpeedMps;
  }

  /// Filters an existing raw track point stream to reject outliers and drift.
  static List<TrackPoint> filterTrack(List<TrackPoint> raw) {
    if (raw.isEmpty) return const [];
    final kept = <TrackPoint>[];
    for (final pt in raw) {
      if (isValidPoint(kept.isEmpty ? null : kept.last, pt)) {
        kept.add(pt);
      }
    }
    return kept;
  }

  /// Computes moving time and elapsed time using [autoPauseThresholdMps].
  static ({int movingSec, int elapsedSec}) computeMovingAndElapsedTime(
    List<TrackPoint> points, {
    double autoPauseThresholdMps = defaultAutoPauseThresholdMps,
  }) {
    if (points.length < 2) {
      return (movingSec: 0, elapsedSec: 0);
    }
    final elapsed = math.max(
      0,
      points.last.timestampSec - points.first.timestampSec,
    );
    int moving = 0;
    for (int i = 1; i < points.length; i++) {
      final prev = points[i - 1];
      final curr = points[i];
      final dt = curr.timestampSec - prev.timestampSec;
      if (dt <= 0) continue;
      final dist = haversineMeters(prev.lat, prev.lng, curr.lat, curr.lng);
      final speed = dist / dt;
      if (speed >= autoPauseThresholdMps) {
        moving += dt;
      }
    }
    return (movingSec: moving.clamp(0, elapsed), elapsedSec: elapsed);
  }
}
