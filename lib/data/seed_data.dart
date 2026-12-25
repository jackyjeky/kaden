import 'dart:math' as math;
import '../models/activity.dart';
import '../models/athlete.dart';
import '../models/route_model.dart';
import '../models/segment.dart';
import '../models/social.dart';
import '../services/analytics_engine.dart';
import 'storage_interface.dart';

class SeedData {
  static Athlete defaultAthlete() => const Athlete(
        id: 'me',
        name: 'Alex Pratama',
        handle: '@alexpratama',
        location: 'Jakarta, ID',
        bio: 'Chasing negative splits at GBK & ridge trails in Lembang.',
        initials: 'AP',
        avatarColorHex: 0xFF20242A,
        isPro: true,
        followersCount: 312,
        followingCount: 148,
        weightKg: 65,
      );

  /// Classic Strava Light Mode default (Dark Mode & Phone default available in Settings).
  static AthleteSettings defaultSettings() => const AthleteSettings(
        maxHr: 192,
        restingHr: 49,
        thresholdPaceSecPerKm: 272, // 4:32 /km
        units: UnitSystem.metric,
        themeMode: AppThemeMode.light,
        autoPause: true,
        audioCues: true,
        privacyZones: [
          PrivacyZone(
            id: 'pz_home',
            name: 'Home (Senayan)',
            lat: -6.2245,
            lng: 106.7985,
            radiusMeters: 300,
            enabled: true,
          ),
        ],
      );

  // ── Real street-following waypoint anchors (Jakarta, Bogor, Bandung, Bali) ──

  /// Tight real outer ring road around Gelora Bung Karno Main Stadium (~1.05 km/lap).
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

  /// Real Jl. Jenderal Sudirman -> Jl. M.H. Thamrin -> Bundaran HI corridor.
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

  /// Real Medan Merdeka / Monas perimeter square (~3.2 km/lap).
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

  /// Real SCBD – Senopati city street rectangle (~2.8 km/lap).
  static const List<(double, double)> _scbdSenopati = [
    (-6.22480, 106.80370),
    (-6.22660, 106.80680),
    (-6.22860, 106.80980),
    (-6.23140, 106.81040),
    (-6.23240, 106.81350),
    (-6.22980, 106.81420),
    (-6.22690, 106.81390),
    (-6.22420, 106.81240),
    (-6.22250, 106.80920),
    (-6.22480, 106.80370),
  ];

  /// Real Kebun Raya Bogor inner/perimeter loop (~3.2 km/lap).
  static const List<(double, double)> _bogorGarden = [
    (-6.60200, 106.79850),
    (-6.60080, 106.80220),
    (-6.59780, 106.80420),
    (-6.59440, 106.80340),
    (-6.59290, 106.80020),
    (-6.59340, 106.79660),
    (-6.59640, 106.79490),
    (-6.59980, 106.79550),
    (-6.60200, 106.79850),
  ];

  /// Real Pantai Sanur boardwalk coastal path (Bali).
  static const List<(double, double)> _sanurCoast = [
    (-8.69950, 115.26270),
    (-8.69480, 115.26320),
    (-8.68960, 115.26350),
    (-8.68440, 115.26310),
    (-8.67900, 115.26290),
    (-8.67360, 115.26280),
    (-8.66820, 115.26280),
  ];

  /// Real winding forest trail ridge north of Lembang (Bandung).
  static const List<(double, double)> _lembangTrail = [
    (-6.81680, 107.61910),
    (-6.81420, 107.62120),
    (-6.81160, 107.62030),
    (-6.80910, 107.62280),
    (-6.80650, 107.62510),
    (-6.80380, 107.62440),
    (-6.80120, 107.62720),
    (-6.79850, 107.62950),
    (-6.79600, 107.62820),
    (-6.79340, 107.63080),
  ];

  static List<(double, double)> _repeatLoop(
    List<(double, double)> loop,
    int laps,
  ) {
    final out = <(double, double)>[loop.first];
    for (int l = 0; l < laps; l++) {
      out.addAll(loop.skip(1));
    }
    return out;
  }

  static List<(double, double)> _outAndBack(
    List<(double, double)> oneWay, {
    int repeats = 1,
  }) {
    final out = <(double, double)>[oneWay.first];
    for (int r = 0; r < repeats; r++) {
      out.addAll(oneWay.skip(1));
      out.addAll(oneWay.reversed.skip(1));
    }
    return out;
  }

  static List<TrackPoint> _traceWaypoints(
    List<(double, double)> anchors, {
    required int stepsPerSegment,
    required double targetPaceSecPerKm,
    required double baseEle,
    required double eleAmp,
    required int baseHr,
    required int baseCad,
    bool uphillLeg = false,
  }) {
    final raw = <(double, double)>[];
    for (int i = 0; i < anchors.length - 1; i++) {
      final a = anchors[i];
      final b = anchors[i + 1];
      for (int s = 0; s < stepsPerSegment; s++) {
        final f = s / stepsPerSegment;
        raw.add((a.$1 + (b.$1 - a.$1) * f, a.$2 + (b.$2 - a.$2) * f));
      }
    }
    raw.add(anchors.last);

    final pts = <TrackPoint>[];
    double cumDist = 0;
    for (int i = 0; i < raw.length; i++) {
      if (i > 0) {
        cumDist += AnalyticsEngine.distanceMeters(
          raw[i - 1].$1,
          raw[i - 1].$2,
          raw[i].$1,
          raw[i].$2,
        );
      }
      final progress = i / math.max(1, raw.length - 1);
      final leg = uphillLeg
          ? (progress <= 0.5 ? progress * 2 : (1.0 - progress) * 2)
          : math.sin(progress * math.pi * 4);
      final ele = baseEle +
          (uphillLeg ? eleAmp * leg : math.sin(progress * math.pi * 6) * eleAmp);
      final tSec = ((cumDist / 1000.0) * targetPaceSecPerKm).round();
      final hr = (baseHr + progress * 16 + math.sin(i * 0.45) * 4)
          .round()
          .clamp(118, 190);
      final cad = (baseCad + math.sin(i * 0.3) * 3).round().clamp(158, 195);
      pts.add(
        TrackPoint(
          lat: raw[i].$1,
          lng: raw[i].$2,
          elevationM: double.parse(ele.toStringAsFixed(1)),
          timestampSec: tSec,
          heartRate: hr,
          cadence: cad,
        ),
      );
    }
    return pts;
  }

  static List<Segment> buildSegments() {
    final now = DateTime.now();
    final gbk1k = _traceWaypoints(
      _gbkRing,
      stepsPerSegment: 3,
      targetPaceSecPerKm: 230,
      baseEle: 15,
      eleAmp: 1.5,
      baseHr: 170,
      baseCad: 184,
    );
    final sudirman2k = _traceWaypoints(
      _sudirmanToHi.sublist(2, 10),
      stepsPerSegment: 3,
      targetPaceSecPerKm: 236,
      baseEle: 13,
      eleAmp: 4,
      baseHr: 166,
      baseCad: 182,
    );
    final semanggiClimb = _traceWaypoints(
      _sudirmanToHi.sublist(6, 10),
      stepsPerSegment: 3,
      targetPaceSecPerKm: 255,
      baseEle: 14,
      eleAmp: 18,
      baseHr: 169,
      baseCad: 178,
      uphillLeg: true,
    );
    final bogorLoop = _traceWaypoints(
      _bogorGarden,
      stepsPerSegment: 3,
      targetPaceSecPerKm: 272,
      baseEle: 242,
      eleAmp: 14,
      baseHr: 158,
      baseCad: 175,
    );
    final lembangRidge = _traceWaypoints(
      _lembangTrail.sublist(0, 7),
      stepsPerSegment: 3,
      targetPaceSecPerKm: 410,
      baseEle: 1180,
      eleAmp: 185,
      baseHr: 164,
      baseCad: 162,
      uphillLeg: true,
    );
    final monasEast = _traceWaypoints(
      _monasSquare.sublist(0, 5),
      stepsPerSegment: 3,
      targetPaceSecPerKm: 240,
      baseEle: 11,
      eleAmp: 1.0,
      baseHr: 162,
      baseCad: 180,
    );

    return [
      Segment(
        id: 'seg_gbk_1k',
        name: 'GBK Ring Road 1 Lap',
        location: 'Senayan, Jakarta',
        sportType: SportType.run,
        points: gbk1k,
        distanceM: AnalyticsEngine.totalDistance(gbk1k),
        avgGradePct: 0.2,
        elevationGainM: 3,
        komName: 'Raka Wijaya',
        komTimeSec: 214,
        qomName: 'Dinda Kusuma',
        qomTimeSec: 248,
        myBestTimeSec: 229,
        myRank: 3,
        attemptsCount: 14,
        isStarred: true,
        leaderboardEntries: [
          SegmentEffort(athleteName: 'Raka Wijaya', athleteInitials: 'RW', avatarColorHex: 0xFF0088CC, timeSec: 214, paceSecPerKm: 214, date: now.subtract(const Duration(days: 12)), clubName: 'GBK Dawn Pacers', isFollowing: true),
          SegmentEffort(athleteName: 'Bima Santoso', athleteInitials: 'BS', avatarColorHex: 0xFFC48B00, timeSec: 223, paceSecPerKm: 223, date: now.subtract(const Duration(days: 40)), ageGroup: '25-34', clubName: 'Senayan Track Lab', isFollowing: true),
          SegmentEffort(athleteName: 'Alex Pratama', athleteInitials: 'AP', avatarColorHex: 0xFF20242A, timeSec: 229, paceSecPerKm: 229, date: now.subtract(const Duration(days: 2)), ageGroup: '25-34', clubName: 'GBK Dawn Pacers', isMe: true),
          SegmentEffort(athleteName: 'Fajar Nugroho', athleteInitials: 'FN', avatarColorHex: 0xFF22A06B, timeSec: 241, paceSecPerKm: 241, date: now.subtract(const Duration(days: 90)), ageGroup: '35-44', clubName: 'Sudirman Runners'),
          SegmentEffort(athleteName: 'Dinda Kusuma', athleteInitials: 'DK', avatarColorHex: 0xFFDF3E53, timeSec: 248, paceSecPerKm: 248, date: now.subtract(const Duration(days: 19)), ageGroup: '25-34', clubName: 'GBK Dawn Pacers', isFollowing: true),
          SegmentEffort(athleteName: 'Nadia Putri', athleteInitials: 'NP', avatarColorHex: 0xFF6E56CF, timeSec: 263, paceSecPerKm: 263, date: now.subtract(const Duration(days: 55)), ageGroup: '18-24', clubName: 'Senayan Track Lab', isFollowing: true),
        ],
      ),
      Segment(
        id: 'seg_sudirman_2k',
        name: 'Sudirman Straightaway 2K',
        location: 'Central Jakarta',
        sportType: SportType.run,
        points: sudirman2k,
        distanceM: AnalyticsEngine.totalDistance(sudirman2k),
        avgGradePct: 0.4,
        elevationGainM: 8,
        komName: 'Alex Pratama',
        komTimeSec: 472,
        qomName: 'Dinda Kusuma',
        qomTimeSec: 534,
        myBestTimeSec: 472,
        myRank: 1,
        attemptsCount: 9,
        isStarred: true,
        leaderboardEntries: [
          SegmentEffort(athleteName: 'Alex Pratama', athleteInitials: 'AP', avatarColorHex: 0xFF20242A, timeSec: 472, paceSecPerKm: 236, date: now.subtract(const Duration(days: 4)), clubName: 'GBK Dawn Pacers', isMe: true),
          SegmentEffort(athleteName: 'Raka Wijaya', athleteInitials: 'RW', avatarColorHex: 0xFF0088CC, timeSec: 484, paceSecPerKm: 242, date: now.subtract(const Duration(days: 18)), clubName: 'GBK Dawn Pacers', isFollowing: true),
          SegmentEffort(athleteName: 'Bima Santoso', athleteInitials: 'BS', avatarColorHex: 0xFFC48B00, timeSec: 505, paceSecPerKm: 252, date: now.subtract(const Duration(days: 28)), ageGroup: '35-44', clubName: 'Sudirman Runners', isFollowing: true),
          SegmentEffort(athleteName: 'Dinda Kusuma', athleteInitials: 'DK', avatarColorHex: 0xFFDF3E53, timeSec: 534, paceSecPerKm: 267, date: now.subtract(const Duration(days: 11)), clubName: 'GBK Dawn Pacers', isFollowing: true),
        ],
      ),
      Segment(
        id: 'seg_semanggi_climb',
        name: 'Semanggi Overpass Punch',
        location: 'Kuningan, Jakarta',
        sportType: SportType.run,
        points: semanggiClimb,
        distanceM: AnalyticsEngine.totalDistance(semanggiClimb),
        avgGradePct: 2.8,
        elevationGainM: 18,
        komName: 'Bima Santoso',
        komTimeSec: 162,
        qomName: 'Salsa Permata',
        qomTimeSec: 194,
        myBestTimeSec: 171,
        myRank: 2,
        attemptsCount: 6,
        leaderboardEntries: [
          SegmentEffort(athleteName: 'Bima Santoso', athleteInitials: 'BS', avatarColorHex: 0xFFC48B00, timeSec: 162, paceSecPerKm: 249, date: now.subtract(const Duration(days: 8)), clubName: 'Senayan Track Lab', isFollowing: true),
          SegmentEffort(athleteName: 'Alex Pratama', athleteInitials: 'AP', avatarColorHex: 0xFF20242A, timeSec: 171, paceSecPerKm: 263, date: now.subtract(const Duration(days: 4)), clubName: 'GBK Dawn Pacers', isMe: true),
          SegmentEffort(athleteName: 'Salsa Permata', athleteInitials: 'SP', avatarColorHex: 0xFF0D9488, timeSec: 194, paceSecPerKm: 298, date: now.subtract(const Duration(days: 25)), isFollowing: true),
        ],
      ),
      Segment(
        id: 'seg_bogor_loop',
        name: 'Kebun Raya Botanical Loop',
        location: 'Bogor, West Java',
        sportType: SportType.run,
        points: bogorLoop,
        distanceM: AnalyticsEngine.totalDistance(bogorLoop),
        avgGradePct: 1.4,
        elevationGainM: 46,
        komName: 'Raka Wijaya',
        komTimeSec: 812,
        qomName: 'Nadia Putri',
        qomTimeSec: 940,
        myBestTimeSec: 865,
        myRank: 4,
        attemptsCount: 3,
        leaderboardEntries: [
          SegmentEffort(athleteName: 'Raka Wijaya', athleteInitials: 'RW', avatarColorHex: 0xFF0088CC, timeSec: 812, paceSecPerKm: 254, date: now.subtract(const Duration(days: 22)), isFollowing: true),
          SegmentEffort(athleteName: 'Alex Pratama', athleteInitials: 'AP', avatarColorHex: 0xFF20242A, timeSec: 865, paceSecPerKm: 270, date: now.subtract(const Duration(days: 15)), isMe: true),
          SegmentEffort(athleteName: 'Nadia Putri', athleteInitials: 'NP', avatarColorHex: 0xFF6E56CF, timeSec: 940, paceSecPerKm: 294, date: now.subtract(const Duration(days: 42)), isFollowing: true),
        ],
      ),
      Segment(
        id: 'seg_lembang_ridge',
        name: 'Lembang Pine Ridge Ascent',
        location: 'Bandung, West Java',
        sportType: SportType.trailRun,
        points: lembangRidge,
        distanceM: AnalyticsEngine.totalDistance(lembangRidge),
        avgGradePct: 6.9,
        elevationGainM: 185,
        komName: 'Fajar Nugroho',
        komTimeSec: 1120,
        qomName: 'Salsa Permata',
        qomTimeSec: 1298,
        myBestTimeSec: 1196,
        myRank: 2,
        attemptsCount: 2,
        leaderboardEntries: [
          SegmentEffort(athleteName: 'Fajar Nugroho', athleteInitials: 'FN', avatarColorHex: 0xFF22A06B, timeSec: 1120, paceSecPerKm: 400, date: now.subtract(const Duration(days: 33)), clubName: 'Bandung Ridge Crew'),
          SegmentEffort(athleteName: 'Alex Pratama', athleteInitials: 'AP', avatarColorHex: 0xFF20242A, timeSec: 1196, paceSecPerKm: 427, date: now.subtract(const Duration(days: 21)), clubName: 'Bandung Ridge Crew', isMe: true),
          SegmentEffort(athleteName: 'Salsa Permata', athleteInitials: 'SP', avatarColorHex: 0xFF0D9488, timeSec: 1298, paceSecPerKm: 464, date: now.subtract(const Duration(days: 50)), clubName: 'Bandung Ridge Crew', isFollowing: true),
        ],
      ),
      Segment(
        id: 'seg_monas_east',
        name: 'Monas East Promenade',
        location: 'Gambir, Jakarta',
        sportType: SportType.run,
        points: monasEast,
        distanceM: AnalyticsEngine.totalDistance(monasEast),
        avgGradePct: 0.1,
        elevationGainM: 4,
        komName: 'Alex Pratama',
        komTimeSec: 502,
        qomName: 'Dinda Kusuma',
        qomTimeSec: 558,
        myBestTimeSec: 502,
        myRank: 1,
        attemptsCount: 5,
        leaderboardEntries: [
          SegmentEffort(athleteName: 'Alex Pratama', athleteInitials: 'AP', avatarColorHex: 0xFF20242A, timeSec: 502, paceSecPerKm: 239, date: now.subtract(const Duration(days: 9)), isMe: true),
          SegmentEffort(athleteName: 'Dinda Kusuma', athleteInitials: 'DK', avatarColorHex: 0xFFDF3E53, timeSec: 558, paceSecPerKm: 266, date: now.subtract(const Duration(days: 17)), isFollowing: true),
        ],
      ),
    ];
  }

  static List<SavedRoute> buildRoutes() {
    final now = DateTime.now();
    final rGbk = _traceWaypoints(_repeatLoop(_gbkRing, 5), stepsPerSegment: 2, targetPaceSecPerKm: 280, baseEle: 15, eleAmp: 3, baseHr: 152, baseCad: 176);
    final rCfd = _traceWaypoints(_outAndBack(_sudirmanToHi), stepsPerSegment: 2, targetPaceSecPerKm: 295, baseEle: 12, eleAmp: 12, baseHr: 148, baseCad: 174);
    final rBogor = _traceWaypoints(_repeatLoop(_bogorGarden, 2), stepsPerSegment: 2, targetPaceSecPerKm: 300, baseEle: 242, eleAmp: 15, baseHr: 154, baseCad: 172);
    final rLembang = _traceWaypoints(_outAndBack(_lembangTrail), stepsPerSegment: 2, targetPaceSecPerKm: 420, baseEle: 1180, eleAmp: 240, baseHr: 158, baseCad: 162, uphillLeg: true);
    final rSanur = _traceWaypoints(_outAndBack(_sanurCoast), stepsPerSegment: 2, targetPaceSecPerKm: 302, baseEle: 4, eleAmp: 2, baseHr: 145, baseCad: 174);

    return [
      SavedRoute(
        id: 'rt_gbk_10k',
        name: 'GBK Ring Road 5-Lap Tempo',
        description: 'Flat fast circuit hugging Gelora Bung Karno Main Stadium with water stations.',
        location: 'Senayan, Jakarta',
        sportType: SportType.run,
        points: rGbk,
        distanceM: AnalyticsEngine.totalDistance(rGbk),
        elevationGainM: AnalyticsEngine.computeElevation(rGbk).gain,
        estimatedTimeSec: rGbk.last.timestampSec,
        surfacePavedPct: 98,
        difficulty: 'Easy',
        isStarred: true,
        createdAt: now.subtract(const Duration(days: 30)),
      ),
      SavedRoute(
        id: 'rt_cfd_12k',
        name: 'CFD Sudirman – Bundaran HI',
        description: 'Classic car-free Sunday boulevard run from Senayan to Bundaran HI and back.',
        location: 'Central Jakarta',
        sportType: SportType.run,
        points: rCfd,
        distanceM: AnalyticsEngine.totalDistance(rCfd),
        elevationGainM: AnalyticsEngine.computeElevation(rCfd).gain,
        estimatedTimeSec: rCfd.last.timestampSec,
        surfacePavedPct: 100,
        difficulty: 'Easy',
        isStarred: true,
        createdAt: now.subtract(const Duration(days: 18)),
      ),
      SavedRoute(
        id: 'rt_bogor_8k',
        name: 'Kebun Raya Bogor Shade Loop',
        description: 'Rolling canopy loop around Bogor Botanical Garden — cool air before 7 AM.',
        location: 'Bogor, West Java',
        sportType: SportType.run,
        points: rBogor,
        distanceM: AnalyticsEngine.totalDistance(rBogor),
        elevationGainM: AnalyticsEngine.computeElevation(rBogor).gain,
        estimatedTimeSec: rBogor.last.timestampSec,
        surfacePavedPct: 86,
        difficulty: 'Moderate',
        createdAt: now.subtract(const Duration(days: 12)),
      ),
      SavedRoute(
        id: 'rt_lembang_trail',
        name: 'Lembang Pine Forest Trail',
        description: 'Single-track climb through mist-wrapped pines with ridge overlooks.',
        location: 'Bandung, West Java',
        sportType: SportType.trailRun,
        points: rLembang,
        distanceM: AnalyticsEngine.totalDistance(rLembang),
        elevationGainM: AnalyticsEngine.computeElevation(rLembang).gain,
        estimatedTimeSec: rLembang.last.timestampSec,
        surfacePavedPct: 18,
        difficulty: 'Hard',
        isStarred: true,
        createdAt: now.subtract(const Duration(days: 26)),
      ),
      SavedRoute(
        id: 'rt_sanur_15k',
        name: 'Sanur Sunrise Boardwalk',
        description: 'Flat coastal sunrise cruise along Pantai Sanur beach path.',
        location: 'Bali, Indonesia',
        sportType: SportType.run,
        points: rSanur,
        distanceM: AnalyticsEngine.totalDistance(rSanur),
        elevationGainM: AnalyticsEngine.computeElevation(rSanur).gain,
        estimatedTimeSec: rSanur.last.timestampSec,
        surfacePavedPct: 90,
        difficulty: 'Easy',
        createdAt: now.subtract(const Duration(days: 40)),
      ),
    ];
  }

  static List<GearItem> buildGear() => const [
        GearItem(
          id: 'gear_superblast',
          type: GearType.shoe,
          brand: 'ASICS',
          model: 'Superblast 2',
          nickname: 'Daily Trainer',
          currentKm: 312.4,
          maxKm: 650,
          isDefault: true,
        ),
        GearItem(
          id: 'gear_vaporfly',
          type: GearType.shoe,
          brand: 'Nike',
          model: 'Vaporfly 3',
          nickname: 'Race Day',
          currentKm: 148.2,
          maxKm: 350,
          isDefault: false,
        ),
        GearItem(
          id: 'gear_speedgoat',
          type: GearType.shoe,
          brand: 'Hoka',
          model: 'Speedgoat 6',
          nickname: 'Lembang Trail',
          currentKm: 418.0,
          maxKm: 500,
          isDefault: false,
        ),
      ];

  static List<TrainingGoal> buildGoals() => const [
        TrainingGoal(
          id: 'goal_week_dist',
          period: GoalPeriod.weekly,
          metric: GoalMetric.distanceKm,
          targetValue: 45,
          sportType: SportType.run,
        ),
        TrainingGoal(
          id: 'goal_week_time',
          period: GoalPeriod.weekly,
          metric: GoalMetric.timeHours,
          targetValue: 4.5,
          sportType: SportType.run,
        ),
        TrainingGoal(
          id: 'goal_year_dist',
          period: GoalPeriod.yearly,
          metric: GoalMetric.distanceKm,
          targetValue: 1800,
          sportType: SportType.run,
        ),
      ];

  static List<Club> buildClubs() => const [
        Club(
          id: 'club_gbk',
          name: 'GBK Dawn Pacers',
          location: 'Senayan, Jakarta',
          description: 'Sub-25 to Sub-18 5K morning runners meeting Tue/Thu/Sun at Gate 7 GBK.',
          sportType: SportType.run,
          memberCount: 2840,
          accentColorHex: 0xFF5CB800,
          isJoined: true,
          weeklyEvent: 'Thu Track · 5:30 AM',
          leaderboard: [
            ClubMemberStat(name: 'Raka Wijaya', initials: 'RW', avatarColorHex: 0xFF0088CC, weeklyKm: 62.4, avgPaceSecPerKm: 274, elevationM: 284, runsCount: 6),
            ClubMemberStat(name: 'Alex Pratama', initials: 'AP', avatarColorHex: 0xFF20242A, weeklyKm: 48.6, avgPaceSecPerKm: 285, elevationM: 196, runsCount: 5, isMe: true),
            ClubMemberStat(name: 'Dinda Kusuma', initials: 'DK', avatarColorHex: 0xFFDF3E53, weeklyKm: 41.2, avgPaceSecPerKm: 302, elevationM: 142, runsCount: 4),
            ClubMemberStat(name: 'Bima Santoso', initials: 'BS', avatarColorHex: 0xFFC48B00, weeklyKm: 36.8, avgPaceSecPerKm: 291, elevationM: 220, runsCount: 4),
            ClubMemberStat(name: 'Nadia Putri', initials: 'NP', avatarColorHex: 0xFF6E56CF, weeklyKm: 29.5, avgPaceSecPerKm: 325, elevationM: 94, runsCount: 3),
          ],
        ),
        Club(
          id: 'club_sudirman',
          name: 'Sudirman Runners',
          location: 'Central Jakarta',
          description: 'City boulevard long-run community powered by post-CFD coffee.',
          sportType: SportType.run,
          memberCount: 5120,
          accentColorHex: 0xFF0088CC,
          isJoined: true,
          weeklyEvent: 'Sun CFD Long Run · 6 AM',
          leaderboard: [
            ClubMemberStat(name: 'Fajar Nugroho', initials: 'FN', avatarColorHex: 0xFF22A06B, weeklyKm: 55.1, avgPaceSecPerKm: 298, elevationM: 310, runsCount: 5),
            ClubMemberStat(name: 'Alex Pratama', initials: 'AP', avatarColorHex: 0xFF20242A, weeklyKm: 48.6, avgPaceSecPerKm: 285, elevationM: 196, runsCount: 5, isMe: true),
            ClubMemberStat(name: 'Salsa Permata', initials: 'SP', avatarColorHex: 0xFF0D9488, weeklyKm: 34.0, avgPaceSecPerKm: 314, elevationM: 112, runsCount: 4),
          ],
        ),
        Club(
          id: 'club_bandung',
          name: 'Bandung Ridge Crew',
          location: 'Lembang, Bandung',
          description: 'Mountain trail runners chasing vertical meters across West Java.',
          sportType: SportType.trailRun,
          memberCount: 1190,
          accentColorHex: 0xFF22A06B,
          isJoined: false,
          weeklyEvent: 'Sat Ridge Run · 6:15 AM',
          leaderboard: [
            ClubMemberStat(name: 'Fajar Nugroho', initials: 'FN', avatarColorHex: 0xFF22A06B, weeklyKm: 46.8, avgPaceSecPerKm: 378, elevationM: 1840, runsCount: 4),
            ClubMemberStat(name: 'Salsa Permata', initials: 'SP', avatarColorHex: 0xFF0D9488, weeklyKm: 39.2, avgPaceSecPerKm: 395, elevationM: 1410, runsCount: 4),
          ],
        ),
        Club(
          id: 'club_senayan_ride',
          name: 'Jakarta Aero Peloton',
          location: 'South Jakarta',
          description: 'Dawn tarmac loops and fast PIK coffee rides.',
          sportType: SportType.ride,
          memberCount: 1870,
          accentColorHex: 0xFFC48B00,
          isJoined: false,
          weeklyEvent: 'Wed Loop · 5:15 AM',
          leaderboard: [
            ClubMemberStat(name: 'Bima Santoso', initials: 'BS', avatarColorHex: 0xFFC48B00, weeklyKm: 186.0, avgPaceSecPerKm: 108, elevationM: 640, runsCount: 4),
          ],
        ),
      ];

  static List<Challenge> buildChallenges() => const [
        Challenge(
          id: 'ch_monthly_100k',
          title: 'Volt 100K Distance Challenge',
          subtitle: 'Run 100 km this month to earn the Volt Shield trophy.',
          badgeLabel: '100K',
          metric: ChallengeMetric.distanceKm,
          targetValue: 100,
          currentProgress: 0,
          participantsCount: 84210,
          daysRemaining: 6,
          isJoined: true,
          accentColorHex: 0xFF5CB800,
        ),
        Challenge(
          id: 'ch_half_marathon',
          title: 'December Half Marathon',
          subtitle: 'Complete a single run of 21.1 km or more before month end.',
          badgeLabel: '21.1K',
          metric: ChallengeMetric.singleRunKm,
          targetValue: 21.1,
          currentProgress: 0,
          participantsCount: 52340,
          daysRemaining: 6,
          isJoined: true,
          accentColorHex: 0xFF0088CC,
        ),
        Challenge(
          id: 'ch_climber_500',
          title: 'Elevation Surge 500m',
          subtitle: 'Log 500 m of cumulative climbing on roads or trails.',
          badgeLabel: '500M',
          metric: ChallengeMetric.elevationM,
          targetValue: 500,
          currentProgress: 0,
          participantsCount: 29480,
          daysRemaining: 6,
          isJoined: true,
          accentColorHex: 0xFF22A06B,
        ),
        Challenge(
          id: 'ch_consistency_8',
          title: 'Consistency Streak (8 Runs)',
          subtitle: 'Upload 8 qualifying activities over the last 30 days.',
          badgeLabel: '8x',
          metric: ChallengeMetric.activitiesCount,
          targetValue: 8,
          currentProgress: 0,
          participantsCount: 61800,
          daysRemaining: 6,
          isJoined: false,
          accentColorHex: 0xFFC48B00,
        ),
        Challenge(
          id: 'ch_speed_5k',
          title: 'VoltRun 5K Fast Finish',
          subtitle: 'Log a 5K tempo or race effort this month.',
          badgeLabel: '5K',
          metric: ChallengeMetric.singleRunKm,
          targetValue: 5,
          currentProgress: 0,
          participantsCount: 97400,
          daysRemaining: 6,
          isJoined: true,
          accentColorHex: 0xFFDF3E53,
        ),
      ];

  static List<Activity> buildActivities() {
    final now = DateTime.now();

    Activity make({
      required String id,
      required String athleteId,
      required String athleteName,
      required String initials,
      required int colorHex,
      required bool isOwn,
      required String title,
      required String desc,
      required SportType sport,
      required RunType runType,
      required int daysAgo,
      required int hour,
      required int minute,
      required String location,
      required List<TrackPoint> points,
      required int avgHr,
      required int maxHr,
      required int cadence,
      int perceived = 6,
      String? gearId,
      int kudos = 18,
      bool likedByMe = false,
      List<String> kudosNames = const [],
      List<ActivityComment> comments = const [],
      List<String> matchedSegs = const [],
      int prs = 0,
      int koms = 0,
      String? clubId,
    }) {
      final started = DateTime(now.year, now.month, now.day, hour, minute)
          .subtract(Duration(days: daysAgo));
      // Compute distance & time directly from actual street-following GPS waypoints
      final distM = AnalyticsEngine.totalDistance(points);
      final durationSec = math.max(60, points.last.timestampSec);
      final ele = AnalyticsEngine.computeElevation(points);
      final pace = distM > 0 ? (durationSec / distM) * 1000.0 : 300.0;
      final gap = AnalyticsEngine.averageGapFromPoints(points, pace);
      final splits = AnalyticsEngine.computeSplits(points);
      final effort = AnalyticsEngine.estimateRelativeEffort(
        movingTimeSec: durationSec,
        avgHr: avgHr,
        maxHr: 192,
      );
      return Activity(
        id: id,
        athleteId: athleteId,
        athleteName: athleteName,
        athleteInitials: initials,
        athleteAvatarColorHex: colorHex,
        isOwnActivity: isOwn,
        title: title,
        description: desc,
        sportType: sport,
        runType: runType,
        startedAt: started,
        location: location,
        distanceM: distM,
        movingTimeSec: durationSec,
        elapsedTimeSec: durationSec + 38,
        elevationGainM: ele.gain,
        elevationLossM: ele.loss,
        avgPaceSecPerKm: pace,
        gapSecPerKm: gap,
        avgHr: avgHr,
        maxHr: maxHr,
        avgCadence: cadence,
        relativeEffort: effort,
        perceivedExertion: perceived,
        gearId: gearId,
        hideStartEnd: false,
        kudosCount: kudos,
        likedByMe: likedByMe,
        kudosNames: kudosNames,
        comments: comments,
        routePoints: points,
        splits: splits,
        matchedSegmentIds: matchedSegs,
        prCount: prs,
        komCount: koms,
        clubId: clubId,
      );
    }

    return [
      make(
        id: 'act_01',
        athleteId: 'me',
        athleteName: 'Alex Pratama',
        initials: 'AP',
        colorHex: 0xFF20242A,
        isOwn: true,
        title: 'GBK Threshold Intervals',
        desc: '3 x 2K at half-marathon effort on the GBK main ring road. Legs felt snappy in the Vaporflys.',
        sport: SportType.run,
        runType: RunType.workout,
        daysAgo: 0,
        hour: 6,
        minute: 12,
        location: 'Senayan, Jakarta',
        points: _traceWaypoints(_repeatLoop(_gbkRing, 8), stepsPerSegment: 2, targetPaceSecPerKm: 273, baseEle: 15, eleAmp: 3.5, baseHr: 158, baseCad: 182),
        avgHr: 168,
        maxHr: 187,
        cadence: 182,
        perceived: 8,
        gearId: 'gear_vaporfly',
        kudos: 42,
        kudosNames: ['Raka Wijaya', 'Dinda Kusuma', 'Bima Santoso'],
        comments: [
          ActivityComment(id: 'c1', activityId: 'act_01', authorName: 'Raka Wijaya', authorInitials: 'RW', authorAvatarColorHex: 0xFF0088CC, text: 'Strong splits bro! Sub-4:30 soon.', createdAt: now.subtract(const Duration(hours: 2))),
          ActivityComment(id: 'c2', activityId: 'act_01', authorName: 'Dinda Kusuma', authorInitials: 'DK', authorAvatarColorHex: 0xFFDF3E53, text: 'See you at Gate 7 Thursday!', createdAt: now.subtract(const Duration(hours: 1))),
        ],
        matchedSegs: ['seg_gbk_1k', 'seg_sudirman_2k'],
        prs: 2,
        koms: 1,
        clubId: 'club_gbk',
      ),
      make(
        id: 'act_02',
        athleteId: 'raka',
        athleteName: 'Raka Wijaya',
        initials: 'RW',
        colorHex: 0xFF0088CC,
        isOwn: false,
        title: 'Sunrise CFD Negative Split',
        desc: 'Easy out to Bundaran HI along Sudirman, picked up pace on the return past FX.',
        sport: SportType.run,
        runType: RunType.longRun,
        daysAgo: 0,
        hour: 5,
        minute: 48,
        location: 'Central Jakarta',
        points: _traceWaypoints(_outAndBack(_sudirmanToHi), stepsPerSegment: 3, targetPaceSecPerKm: 284, baseEle: 12, eleAmp: 10, baseHr: 154, baseCad: 179),
        avgHr: 160,
        maxHr: 182,
        cadence: 179,
        kudos: 37,
        kudosNames: ['Dinda Kusuma', 'Fajar Nugroho'],
        matchedSegs: ['seg_sudirman_2k'],
        prs: 1,
        clubId: 'club_gbk',
      ),
      make(
        id: 'act_03',
        athleteId: 'dinda',
        athleteName: 'Dinda Kusuma',
        initials: 'DK',
        colorHex: 0xFFDF3E53,
        isOwn: false,
        title: 'Morning Shakeout @ Monas',
        desc: 'Two easy laps around Medan Merdeka keeping heart rate strictly Zone 2.',
        sport: SportType.run,
        runType: RunType.none,
        daysAgo: 1,
        hour: 6,
        minute: 30,
        location: 'Gambir, Jakarta',
        points: _traceWaypoints(_repeatLoop(_monasSquare, 2), stepsPerSegment: 3, targetPaceSecPerKm: 328, baseEle: 11, eleAmp: 1.5, baseHr: 138, baseCad: 173),
        avgHr: 141,
        maxHr: 154,
        cadence: 173,
        kudos: 29,
        likedByMe: true,
        kudosNames: ['Alex Pratama', 'Nadia Putri'],
        matchedSegs: ['seg_monas_east'],
        clubId: 'club_gbk',
      ),
      make(
        id: 'act_04',
        athleteId: 'me',
        athleteName: 'Alex Pratama',
        initials: 'AP',
        colorHex: 0xFF20242A,
        isOwn: true,
        title: 'Sunday Sudirman Half Build',
        desc: 'Cruised the Sudirman–Thamrin corridor with GBK Dawn Pacers. Locked marathon pace late.',
        sport: SportType.run,
        runType: RunType.longRun,
        daysAgo: 3,
        hour: 5,
        minute: 35,
        location: 'Sudirman, Jakarta',
        points: _traceWaypoints(
          [..._outAndBack(_sudirmanToHi, repeats: 2), ..._sudirmanToHi.skip(1)],
          stepsPerSegment: 2,
          targetPaceSecPerKm: 291,
          baseEle: 12,
          eleAmp: 14,
          baseHr: 149,
          baseCad: 176,
        ),
        avgHr: 159,
        maxHr: 179,
        cadence: 176,
        perceived: 7,
        gearId: 'gear_superblast',
        kudos: 68,
        kudosNames: ['Raka Wijaya', 'Dinda Kusuma', 'Fajar Nugroho'],
        matchedSegs: ['seg_sudirman_2k', 'seg_semanggi_climb'],
        prs: 1,
        clubId: 'club_sudirman',
      ),
      make(
        id: 'act_05',
        athleteId: 'me',
        athleteName: 'Alex Pratama',
        initials: 'AP',
        colorHex: 0xFF20242A,
        isOwn: true,
        title: 'SCBD – Senopati Steady Run',
        desc: 'Humid evening loop around SCBD and Senopati. Kept cadence smooth.',
        sport: SportType.run,
        runType: RunType.none,
        daysAgo: 5,
        hour: 17,
        minute: 18,
        location: 'South Jakarta',
        points: _traceWaypoints(_repeatLoop(_scbdSenopati, 2), stepsPerSegment: 3, targetPaceSecPerKm: 298, baseEle: 14, eleAmp: 5, baseHr: 146, baseCad: 175),
        avgHr: 152,
        maxHr: 169,
        cadence: 175,
        perceived: 5,
        gearId: 'gear_superblast',
        kudos: 31,
        clubId: 'club_gbk',
      ),
      make(
        id: 'act_06',
        athleteId: 'bima',
        athleteName: 'Bima Santoso',
        initials: 'BS',
        colorHex: 0xFFC48B00,
        isOwn: false,
        title: 'Morning Sudirman – Monas Ride',
        desc: 'Fast dawn spin before office traffic.',
        sport: SportType.ride,
        runType: RunType.workout,
        daysAgo: 6,
        hour: 5,
        minute: 20,
        location: 'Central Jakarta',
        points: _traceWaypoints(_outAndBack(_sudirmanToHi, repeats: 2), stepsPerSegment: 2, targetPaceSecPerKm: 108, baseEle: 12, eleAmp: 9, baseHr: 144, baseCad: 91),
        avgHr: 149,
        maxHr: 174,
        cadence: 91,
        kudos: 44,
        clubId: 'club_senayan_ride',
      ),
      make(
        id: 'act_07',
        athleteId: 'me',
        athleteName: 'Alex Pratama',
        initials: 'AP',
        colorHex: 0xFF20242A,
        isOwn: true,
        title: 'Monas Heritage 10K Race',
        desc: 'All-out race execution around Medan Merdeka. New 5K & 10K PRs.',
        sport: SportType.run,
        runType: RunType.race,
        daysAgo: 9,
        hour: 6,
        minute: 0,
        location: 'Gambir, Jakarta',
        points: _traceWaypoints(_repeatLoop(_monasSquare, 3), stepsPerSegment: 2, targetPaceSecPerKm: 256, baseEle: 11, eleAmp: 2, baseHr: 172, baseCad: 186),
        avgHr: 180,
        maxHr: 191,
        cadence: 186,
        perceived: 10,
        gearId: 'gear_vaporfly',
        kudos: 95,
        matchedSegs: ['seg_monas_east'],
        prs: 3,
        koms: 1,
        clubId: 'club_sudirman',
      ),
      make(
        id: 'act_08',
        athleteId: 'me',
        athleteName: 'Alex Pratama',
        initials: 'AP',
        colorHex: 0xFF20242A,
        isOwn: true,
        title: 'Easy Evening GBK Shakeout',
        desc: '5 laps keeping legs loose under 142 bpm.',
        sport: SportType.run,
        runType: RunType.none,
        daysAgo: 11,
        hour: 18,
        minute: 5,
        location: 'Senayan, Jakarta',
        points: _traceWaypoints(_repeatLoop(_gbkRing, 5), stepsPerSegment: 2, targetPaceSecPerKm: 332, baseEle: 15, eleAmp: 2, baseHr: 132, baseCad: 169),
        avgHr: 136,
        maxHr: 147,
        cadence: 169,
        perceived: 3,
        gearId: 'gear_superblast',
        kudos: 19,
        matchedSegs: ['seg_gbk_1k'],
        clubId: 'club_gbk',
      ),
      make(
        id: 'act_09',
        athleteId: 'me',
        athleteName: 'Alex Pratama',
        initials: 'AP',
        colorHex: 0xFF20242A,
        isOwn: true,
        title: 'Kebun Raya Bogor Tempo',
        desc: 'Cool 23°C morning mist under giant banyan trees.',
        sport: SportType.run,
        runType: RunType.workout,
        daysAgo: 15,
        hour: 6,
        minute: 15,
        location: 'Bogor, West Java',
        points: _traceWaypoints(_repeatLoop(_bogorGarden, 2), stepsPerSegment: 3, targetPaceSecPerKm: 290, baseEle: 242, eleAmp: 16, baseHr: 158, baseCad: 175),
        avgHr: 164,
        maxHr: 183,
        cadence: 175,
        perceived: 7,
        gearId: 'gear_superblast',
        kudos: 47,
        matchedSegs: ['seg_bogor_loop'],
        clubId: 'club_sudirman',
      ),
      make(
        id: 'act_10',
        athleteId: 'me',
        athleteName: 'Alex Pratama',
        initials: 'AP',
        colorHex: 0xFF20242A,
        isOwn: true,
        title: 'Lembang Pine Ridge Trail',
        desc: 'Steep singletrack climb up to the ridge lookout. Speedgoats handled the clay cleanly.',
        sport: SportType.trailRun,
        runType: RunType.longRun,
        daysAgo: 21,
        hour: 6,
        minute: 40,
        location: 'Bandung, West Java',
        points: _traceWaypoints(_outAndBack(_lembangTrail), stepsPerSegment: 3, targetPaceSecPerKm: 398, baseEle: 1180, eleAmp: 230, baseHr: 156, baseCad: 163, uphillLeg: true),
        avgHr: 161,
        maxHr: 184,
        cadence: 163,
        perceived: 8,
        gearId: 'gear_speedgoat',
        kudos: 64,
        matchedSegs: ['seg_lembang_ridge'],
        prs: 1,
        clubId: 'club_bandung',
      ),
      make(
        id: 'act_11',
        athleteId: 'nadia',
        athleteName: 'Nadia Putri',
        initials: 'NP',
        colorHex: 0xFF6E56CF,
        isOwn: false,
        title: 'Evening 5K Tempo @ GBK',
        desc: 'First sub-24 5K of the season!',
        sport: SportType.run,
        runType: RunType.race,
        daysAgo: 2,
        hour: 18,
        minute: 20,
        location: 'Senayan, Jakarta',
        points: _traceWaypoints(_repeatLoop(_gbkRing, 5), stepsPerSegment: 2, targetPaceSecPerKm: 282, baseEle: 15, eleAmp: 2, baseHr: 174, baseCad: 183),
        avgHr: 176,
        maxHr: 189,
        cadence: 183,
        kudos: 51,
        prs: 2,
        clubId: 'club_gbk',
      ),
      make(
        id: 'act_12',
        athleteId: 'me',
        athleteName: 'Alex Pratama',
        initials: 'AP',
        colorHex: 0xFF20242A,
        isOwn: true,
        title: 'Sanur Beach Sunrise Cruise',
        desc: 'Golden hour run straight along Pantai Sanur boardwalk.',
        sport: SportType.run,
        runType: RunType.longRun,
        daysAgo: 29,
        hour: 5,
        minute: 50,
        location: 'Bali, Indonesia',
        points: _traceWaypoints(_outAndBack(_sanurCoast), stepsPerSegment: 3, targetPaceSecPerKm: 304, baseEle: 4, eleAmp: 2, baseHr: 145, baseCad: 174),
        avgHr: 151,
        maxHr: 168,
        cadence: 174,
        perceived: 6,
        gearId: 'gear_superblast',
        kudos: 73,
        clubId: 'club_sudirman',
      ),
      make(
        id: 'act_13',
        athleteId: 'me',
        athleteName: 'Alex Pratama',
        initials: 'AP',
        colorHex: 0xFF20242A,
        isOwn: true,
        title: 'Morning Run Commute',
        desc: 'Beat the Jakarta traffic from Senayan to Semanggi.',
        sport: SportType.run,
        runType: RunType.commute,
        daysAgo: 35,
        hour: 7,
        minute: 10,
        location: 'Kuningan, Jakarta',
        points: _traceWaypoints(_outAndBack(_sudirmanToHi.sublist(0, 9)), stepsPerSegment: 3, targetPaceSecPerKm: 320, baseEle: 13, eleAmp: 8, baseHr: 140, baseCad: 171),
        avgHr: 144,
        maxHr: 162,
        cadence: 171,
        perceived: 4,
        gearId: 'gear_superblast',
        kudos: 22,
        matchedSegs: ['seg_semanggi_climb'],
        clubId: 'club_sudirman',
      ),
    ];
  }

  static List<AppNotification> buildNotifications() {
    final now = DateTime.now();
    return [
      AppNotification(
        id: 'n1',
        type: NotificationType.kom,
        title: 'You hold the Crown!',
        body: 'You kept #1 KOM on Sudirman Straightaway 2K (7:52).',
        createdAt: now.subtract(const Duration(minutes: 42)),
        relatedActivityId: 'act_01',
      ),
      AppNotification(
        id: 'n2',
        type: NotificationType.kudos,
        title: 'Raka Wijaya gave you Kudos',
        body: 'On "GBK Threshold Intervals" (42 total kudos)',
        createdAt: now.subtract(const Duration(hours: 2)),
        relatedActivityId: 'act_01',
      ),
      AppNotification(
        id: 'n3',
        type: NotificationType.comment,
        title: 'Dinda Kusuma commented',
        body: '"See you at Gate 7 Thursday!"',
        createdAt: now.subtract(const Duration(hours: 1)),
        relatedActivityId: 'act_01',
      ),
      AppNotification(
        id: 'n4',
        type: NotificationType.pr,
        title: '2 New Personal Records',
        body: 'Nice work hitting fresh bests on your GBK interval session.',
        createdAt: now.subtract(const Duration(hours: 3)),
        isRead: true,
        relatedActivityId: 'act_01',
      ),
      AppNotification(
        id: 'n5',
        type: NotificationType.challenge,
        title: 'Challenge Progress',
        body: 'Check your progress in the Volt 100K Distance Challenge!',
        createdAt: now.subtract(const Duration(days: 1)),
        isRead: true,
      ),
      AppNotification(
        id: 'n6',
        type: NotificationType.club,
        title: 'GBK Dawn Pacers Event',
        body: 'Thu Track starts at 5:30 AM.',
        createdAt: now.subtract(const Duration(days: 2)),
        isRead: true,
      ),
    ];
  }

  static VoltRunSnapshot initialSnapshot() => VoltRunSnapshot(
        isSignedIn: true,
        athlete: defaultAthlete(),
        settings: defaultSettings(),
        activities: buildActivities(),
        routes: buildRoutes(),
        segments: buildSegments(),
        clubs: buildClubs(),
        challenges: buildChallenges(),
        gear: buildGear(),
        goals: buildGoals(),
        notifications: buildNotifications(),
      );
}
