import 'dart:math' as math;
import '../models/activity.dart';
import '../models/personal_segment.dart';
import '../models/saved_route.dart';
import '../models/shoe.dart';
import '../services/analytics_engine.dart';
import '../services/gps_filter.dart';

/// Creates realistic real-street sample runs, shoes, routes, and personal segments
/// on demand via "Load Sample Run" (empty DB remains clean by default).
class SampleDataFactory {
  SampleDataFactory._();

  static const List<(double, double)> _gbkRing = [
    (-6.21700, 106.80175),
    (-6.21695, 106.80255),
    (-6.21712, 106.80328),
    (-6.21768, 106.80388),
    (-6.21850, 106.80412),
    (-6.21932, 106.80395),
    (-6.21992, 106.80338),
    (-6.22020, 106.80255),
    (-6.22015, 106.80172),
    (-6.21968, 106.80112),
    (-6.21888, 106.80088),
    (-6.21802, 106.80098),
    (-6.21735, 106.80138),
    (-6.21700, 106.80175),
  ];

  static const List<(double, double)> _sudirmanToHi = [
    (-6.22680, 106.80070),
    (-6.22560, 106.80230),
    (-6.22480, 106.80370),
    (-6.22380, 106.80530),
    (-6.22280, 106.80700),
    (-6.22160, 106.80900),
    (-6.22060, 106.81080),
    (-6.21920, 106.81240),
    (-6.21730, 106.81360),
    (-6.21540, 106.81520),
    (-6.21360, 106.81660),
    (-6.21120, 106.81830),
    (-6.20870, 106.81990),
    (-6.20630, 106.82140),
    (-6.20390, 106.82260),
    (-6.20160, 106.82310),
    (-6.19950, 106.82330),
    (-6.19720, 106.82320),
    (-6.19500, 106.82300),
  ];

  static const List<(double, double)> _monasSquare = [
    (-6.17185, 106.82385),
    (-6.17185, 106.82720),
    (-6.17185, 106.83050),
    (-6.17535, 106.83050),
    (-6.17885, 106.83050),
    (-6.17885, 106.82720),
    (-6.17885, 106.82385),
    (-6.17535, 106.82385),
    (-6.17185, 106.82385),
  ];

  static const List<(double, double)> _lembangTrail = [
    (-6.81780, 107.61840),
    (-6.81590, 107.62110),
    (-6.81360, 107.62420),
    (-6.81090, 107.62690),
    (-6.80780, 107.62850),
    (-6.80490, 107.62640),
    (-6.80310, 107.62280),
    (-6.80450, 107.61940),
    (-6.80760, 107.61680),
    (-6.81150, 107.61590),
    (-6.81520, 107.61680),
    (-6.81780, 107.61840),
  ];

  static List<(double, double)> _repeatLoop(
    List<(double, double)> loop,
    int laps,
  ) {
    final out = <(double, double)>[];
    for (int i = 0; i < laps; i++) {
      out.addAll(i == 0 ? loop : loop.skip(1));
    }
    return out;
  }

  static List<(double, double)> _outAndBack(
    List<(double, double)> path,
    int repeats,
  ) {
    final out = <(double, double)>[];
    final rev = path.reversed.toList();
    for (int r = 0; r < repeats; r++) {
      final leg = r.isEven ? path : rev;
      out.addAll(r == 0 ? leg : leg.skip(1));
    }
    return out;
  }

  static List<TrackPoint> _traceWaypoints(
    List<(double, double)> anchors, {
    required double targetPaceSecPerKm,
    required double baseEleM,
    required double climbAmplitudeM,
    int stepsPerSeg = 4,
    double paceWave = 14.0,
    int baseHr = 152,
  }) {
    final pts = <TrackPoint>[];
    double cumDist = 0.0;
    double elapsed = 0.0;
    int idx = 0;
    double? prevLat;
    double? prevLng;

    for (int i = 0; i < anchors.length - 1; i++) {
      final a = anchors[i];
      final b = anchors[i + 1];
      for (int s = 0; s < stepsPerSeg; s++) {
        final f = s / stepsPerSeg;
        final lat = a.$1 + (b.$1 - a.$1) * f;
        final lng = a.$2 + (b.$2 - a.$2) * f;
        if (prevLat != null && prevLng != null) {
          final d = GpsFilter.haversineMeters(prevLat, prevLng, lat, lng);
          cumDist += d;
          final localPace =
              targetPaceSecPerKm + math.sin(idx * 0.25) * paceWave;
          elapsed += (d / 1000.0) * localPace;
        }
        final ele = baseEleM +
            math.sin(idx * 0.14) * climbAmplitudeM +
            math.cos(idx * 0.05) * (climbAmplitudeM * 0.35);
        pts.add(
          TrackPoint(
            lat: lat,
            lng: lng,
            elevationM: double.parse(ele.toStringAsFixed(1)),
            timestampSec: elapsed.round(),
            accuracyM: 3.8,
            heartRate: (baseHr + math.sin(idx * 0.12) * 10 + (cumDist / 1000.0))
                .round()
                .clamp(128, 190),
            cadence: (178 + math.sin(idx * 0.2) * 4).round(),
          ),
        );
        prevLat = lat;
        prevLng = lng;
        idx++;
      }
    }
    return pts;
  }

  static Activity _buildActivity({
    required String id,
    required String title,
    required String notes,
    required ActivityType type,
    required DateTime startedAt,
    required List<TrackPoint> pts,
    required String shoeId,
    required bool hasPr,
  }) {
    final distM = AnalyticsEngine.totalDistanceMeters(pts);
    final ele = AnalyticsEngine.computeElevation(pts);
    final movingSec = math.max(1, pts.last.timestampSec - pts.first.timestampSec);
    final avgPace = distM > 0 ? (movingSec / distM) * 1000.0 : 0.0;
    final gap = AnalyticsEngine.averageGapFromPoints(pts, avgPace);
    final maxPace = AnalyticsEngine.computeMaxPaceSecPerKm(pts);
    final splits = AnalyticsEngine.computeSplits(pts);
    final calories = AnalyticsEngine.estimateCalories(
      distanceM: distM,
      elevationGainM: ele.gain,
    );
    final effort = AnalyticsEngine.estimateRelativeEffort(
      movingTimeSec: movingSec,
      avgPaceSecPerKm: avgPace,
      elevationGainM: ele.gain,
    );
    return Activity(
      id: id,
      title: title,
      notes: notes,
      type: type,
      startedAt: startedAt,
      distanceM: distM,
      movingTimeSec: movingSec,
      elapsedTimeSec: movingSec + 42,
      elevationGainM: ele.gain,
      elevationLossM: ele.loss,
      avgPaceSecPerKm: avgPace,
      gapSecPerKm: gap,
      maxPaceSecPerKm: maxPace,
      estimatedCalories: calories,
      relativeEffort: effort,
      shoeId: shoeId,
      hasPr: hasPr,
      trackPoints: pts,
      splits: splits,
    );
  }

  static ({
    List<RunningShoe> shoes,
    List<Activity> activities,
    List<SavedRoute> routes,
    List<PersonalSegment> segments,
  }) buildSampleDataset({DateTime? now}) {
    final ref = now ?? DateTime.now();

    final shoes = [
      RunningShoe(
        id: 'shoe_daily',
        name: 'Pegasus 41',
        brand: 'Nike',
        initialDistanceKm: 565.0,
        maxDistanceKm: 650.0,
        isDefault: true,
        createdAt: ref.subtract(const Duration(days: 120)),
      ),
      RunningShoe(
        id: 'shoe_race',
        name: 'Adios Pro 3',
        brand: 'Adidas',
        initialDistanceKm: 82.0,
        maxDistanceKm: 400.0,
        isDefault: false,
        createdAt: ref.subtract(const Duration(days: 45)),
      ),
    ];

    final gbkPts = _traceWaypoints(
      _repeatLoop(_gbkRing, 5),
      targetPaceSecPerKm: 266,
      baseEleM: 16.0,
      climbAmplitudeM: 2.5,
      paceWave: 15,
      baseHr: 166,
    );

    final monasPts = _traceWaypoints(
      _repeatLoop(_monasSquare, 3),
      targetPaceSecPerKm: 288,
      baseEleM: 14.0,
      climbAmplitudeM: 3.0,
      paceWave: 12,
      baseHr: 154,
    );

    final trailPts = _traceWaypoints(
      _repeatLoop(_lembangTrail, 2),
      targetPaceSecPerKm: 372,
      baseEleM: 1210.0,
      climbAmplitudeM: 68.0,
      paceWave: 42,
      baseHr: 158,
    );

    final hmPts = _traceWaypoints(
      _outAndBack(_sudirmanToHi, 5),
      targetPaceSecPerKm: 294,
      baseEleM: 18.0,
      climbAmplitudeM: 6.5,
      stepsPerSeg: 3,
      paceWave: 11,
      baseHr: 161,
    );

    final activities = [
      _buildActivity(
        id: 'sample_gbk_5k',
        title: 'GBK Threshold 5K',
        notes: 'Negative split progression around the outer ring road.',
        type: ActivityType.run,
        startedAt: ref.subtract(const Duration(hours: 6)),
        pts: gbkPts,
        shoeId: 'shoe_race',
        hasPr: true,
      ),
      _buildActivity(
        id: 'sample_monas_10k',
        title: 'Monas Sunrise Aerobic 10K',
        notes: 'Smooth cadence before Jakarta traffic picked up.',
        type: ActivityType.run,
        startedAt: ref.subtract(const Duration(days: 2, hours: 3)),
        pts: monasPts,
        shoeId: 'shoe_daily',
        hasPr: false,
      ),
      _buildActivity(
        id: 'sample_lembang_trail',
        title: 'Lembang Pine Ridge Trail',
        notes: 'Rolling forest climbs testing GAP and traction.',
        type: ActivityType.trail,
        startedAt: ref.subtract(const Duration(days: 5, hours: 2)),
        pts: trailPts,
        shoeId: 'shoe_daily',
        hasPr: false,
      ),
      _buildActivity(
        id: 'sample_sudirman_hm',
        title: 'Sunday Sudirman Half Marathon',
        notes: 'Car-Free Day long progression out and back to Bundaran HI.',
        type: ActivityType.run,
        startedAt: ref.subtract(const Duration(days: 9, hours: 1)),
        pts: hmPts,
        shoeId: 'shoe_race',
        hasPr: true,
      ),
    ];

    final gbkRoutePts = _traceWaypoints(
      _repeatLoop(_gbkRing, 5),
      targetPaceSecPerKm: 280,
      baseEleM: 16.0,
      climbAmplitudeM: 2.0,
    );
    final cfdRoutePts = _traceWaypoints(
      _sudirmanToHi,
      targetPaceSecPerKm: 295,
      baseEleM: 18.0,
      climbAmplitudeM: 4.5,
    );

    final routes = [
      SavedRoute(
        id: 'rt_gbk_5k',
        name: 'GBK Ring Road 5-Lap Tempo',
        distanceM: AnalyticsEngine.totalDistanceMeters(gbkRoutePts),
        elevationGainM: AnalyticsEngine.computeElevation(gbkRoutePts).gain,
        createdAt: ref.subtract(const Duration(days: 1)),
        points: gbkRoutePts,
      ),
      SavedRoute(
        id: 'rt_sudirman_hi',
        name: 'Sudirman – Bundaran HI CFD',
        distanceM: AnalyticsEngine.totalDistanceMeters(cfdRoutePts),
        elevationGainM: AnalyticsEngine.computeElevation(cfdRoutePts).gain,
        createdAt: ref.subtract(const Duration(days: 4)),
        points: cfdRoutePts,
      ),
    ];

    final segGbkPts = _traceWaypoints(
      _gbkRing,
      targetPaceSecPerKm: 260,
      baseEleM: 16.0,
      climbAmplitudeM: 1.5,
    );
    final segHiPts = _traceWaypoints(
      _sudirmanToHi.take(10).toList(),
      targetPaceSecPerKm: 282,
      baseEleM: 18.0,
      climbAmplitudeM: 3.5,
    );

    final segments = [
      PersonalSegment(
        id: 'seg_gbk_lap',
        name: 'GBK Ring Road 1 Lap',
        distanceM: AnalyticsEngine.totalDistanceMeters(segGbkPts),
        bestTimeSec: segGbkPts.last.timestampSec,
        attemptCount: 6,
        points: segGbkPts,
      ),
      PersonalSegment(
        id: 'seg_sudirman_climb',
        name: 'Semanggi Overpass Push',
        distanceM: AnalyticsEngine.totalDistanceMeters(segHiPts),
        bestTimeSec: segHiPts.last.timestampSec,
        attemptCount: 3,
        points: segHiPts,
      ),
    ];

    return (
      shoes: shoes,
      activities: activities,
      routes: routes,
      segments: segments,
    );
  }
}
