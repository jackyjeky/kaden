import 'package:material_ui/material_ui.dart';

enum SportType {
  run('Run', Icons.directions_run_rounded),
  trailRun('Trail Run', Icons.terrain_rounded),
  ride('Ride', Icons.directions_bike_rounded),
  walk('Walk', Icons.directions_walk_rounded),
  hike('Hike', Icons.hiking_rounded),
  workout('Workout', Icons.fitness_center_rounded);

  final String label;
  final IconData icon;
  const SportType(this.label, this.icon);
}

enum RunType {
  none('Standard', Color(0xFF94A3B8)),
  race('Race', Color(0xFFFACC15)),
  longRun('Long Run', Color(0xFF22D3EE)),
  workout('Workout', Color(0xFFC8FF00)),
  commute('Commute', Color(0xFF34D399));

  final String label;
  final Color badgeColor;
  const RunType(this.label, this.badgeColor);
}

enum ActivityVisibility {
  everyone('Everyone'),
  followers('Followers'),
  onlyYou('Only You');

  final String label;
  const ActivityVisibility(this.label);
}

class TrackPoint {
  final double lat;
  final double lng;
  final double elevationM;
  final int timestampSec;
  final int heartRate;
  final int cadence;

  const TrackPoint({
    required this.lat,
    required this.lng,
    required this.elevationM,
    required this.timestampSec,
    this.heartRate = 0,
    this.cadence = 0,
  });

  Map<String, dynamic> toJson() => {
        'lat': lat,
        'lng': lng,
        'el': elevationM,
        't': timestampSec,
        'hr': heartRate,
        'cad': cadence,
      };

  factory TrackPoint.fromJson(Map<String, dynamic> json) => TrackPoint(
        lat: (json['lat'] as num).toDouble(),
        lng: (json['lng'] as num).toDouble(),
        elevationM: (json['el'] as num?)?.toDouble() ?? 0,
        timestampSec: json['t'] as int? ?? 0,
        heartRate: json['hr'] as int? ?? 0,
        cadence: json['cad'] as int? ?? 0,
      );
}

class ActivitySplit {
  final int kmIndex;
  final double distanceM;
  final int durationSec;
  final double paceSecPerKm;
  final double elevationDeltaM;
  final int avgHr;

  const ActivitySplit({
    required this.kmIndex,
    required this.distanceM,
    required this.durationSec,
    required this.paceSecPerKm,
    required this.elevationDeltaM,
    required this.avgHr,
  });

  Map<String, dynamic> toJson() => {
        'kmIndex': kmIndex,
        'distanceM': distanceM,
        'durationSec': durationSec,
        'paceSecPerKm': paceSecPerKm,
        'elevationDeltaM': elevationDeltaM,
        'avgHr': avgHr,
      };

  factory ActivitySplit.fromJson(Map<String, dynamic> json) => ActivitySplit(
        kmIndex: json['kmIndex'] as int,
        distanceM: (json['distanceM'] as num).toDouble(),
        durationSec: json['durationSec'] as int,
        paceSecPerKm: (json['paceSecPerKm'] as num).toDouble(),
        elevationDeltaM: (json['elevationDeltaM'] as num?)?.toDouble() ?? 0,
        avgHr: json['avgHr'] as int? ?? 0,
      );
}

class ActivityComment {
  final String id;
  final String activityId;
  final String authorName;
  final String authorInitials;
  final int authorAvatarColorHex;
  final String text;
  final DateTime createdAt;

  const ActivityComment({
    required this.id,
    required this.activityId,
    required this.authorName,
    required this.authorInitials,
    required this.authorAvatarColorHex,
    required this.text,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'activityId': activityId,
        'authorName': authorName,
        'authorInitials': authorInitials,
        'authorAvatarColorHex': authorAvatarColorHex,
        'text': text,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ActivityComment.fromJson(Map<String, dynamic> json) =>
      ActivityComment(
        id: json['id'] as String,
        activityId: json['activityId'] as String,
        authorName: json['authorName'] as String,
        authorInitials: json['authorInitials'] as String,
        authorAvatarColorHex: json['authorAvatarColorHex'] as int? ?? 0xFFC8FF00,
        text: json['text'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

class Activity {
  final String id;
  final String athleteId;
  final String athleteName;
  final String athleteInitials;
  final int athleteAvatarColorHex;
  final bool athleteIsPro;
  final bool isOwnActivity;
  final String title;
  final String description;
  final SportType sportType;
  final RunType runType;
  final DateTime startedAt;
  final String location;
  final double distanceM;
  final int movingTimeSec;
  final int elapsedTimeSec;
  final double elevationGainM;
  final double elevationLossM;
  final double avgPaceSecPerKm;
  final double gapSecPerKm;
  final int avgHr;
  final int maxHr;
  final int avgCadence;
  final int calories;
  final int relativeEffort;
  final int perceivedExertion; // 1-10
  final String? gearId;
  final ActivityVisibility visibility;
  final bool hideStartEnd;
  final int kudosCount;
  final bool likedByMe;
  final List<String> kudosNames;
  final List<ActivityComment> comments;
  final List<TrackPoint> routePoints;
  final List<ActivitySplit> splits;
  final List<String> matchedSegmentIds;
  final int prCount;
  final int komCount;
  final String? clubId;

  Activity({
    required this.id,
    required this.athleteId,
    required this.athleteName,
    required this.athleteInitials,
    required this.athleteAvatarColorHex,
    this.athleteIsPro = true,
    this.isOwnActivity = false,
    required this.title,
    this.description = '',
    this.sportType = SportType.run,
    this.runType = RunType.none,
    required this.startedAt,
    required this.location,
    required this.distanceM,
    required this.movingTimeSec,
    int? elapsedTimeSec,
    this.elevationGainM = 0,
    this.elevationLossM = 0,
    required this.avgPaceSecPerKm,
    double? gapSecPerKm,
    this.avgHr = 152,
    this.maxHr = 176,
    this.avgCadence = 174,
    int? calories,
    this.relativeEffort = 42,
    this.perceivedExertion = 5,
    this.gearId,
    this.visibility = ActivityVisibility.everyone,
    this.hideStartEnd = false,
    this.kudosCount = 0,
    this.likedByMe = false,
    this.kudosNames = const [],
    this.comments = const [],
    this.routePoints = const [],
    this.splits = const [],
    this.matchedSegmentIds = const [],
    this.prCount = 0,
    this.komCount = 0,
    this.clubId,
  })  : elapsedTimeSec = elapsedTimeSec ?? movingTimeSec,
        gapSecPerKm = gapSecPerKm ?? avgPaceSecPerKm,
        calories = calories ?? ((distanceM / 1000.0) * 65).round();

  double get avgSpeedKmh =>
      movingTimeSec <= 0 ? 0 : (distanceM / 1000.0) / (movingTimeSec / 3600.0);

  double get avgStrideMeters =>
      (avgCadence <= 0 || movingTimeSec <= 0)
          ? 0
          : distanceM / (avgCadence * (movingTimeSec / 60.0));

  Activity copyWith({
    String? title,
    String? description,
    SportType? sportType,
    RunType? runType,
    DateTime? startedAt,
    String? location,
    double? distanceM,
    int? movingTimeSec,
    int? elapsedTimeSec,
    double? elevationGainM,
    double? elevationLossM,
    double? avgPaceSecPerKm,
    double? gapSecPerKm,
    int? avgHr,
    int? maxHr,
    int? avgCadence,
    int? calories,
    int? relativeEffort,
    int? perceivedExertion,
    String? gearId,
    bool clearGear = false,
    ActivityVisibility? visibility,
    bool? hideStartEnd,
    int? kudosCount,
    bool? likedByMe,
    List<String>? kudosNames,
    List<ActivityComment>? comments,
    List<TrackPoint>? routePoints,
    List<ActivitySplit>? splits,
    List<String>? matchedSegmentIds,
    int? prCount,
    int? komCount,
    String? clubId,
  }) {
    return Activity(
      id: id,
      athleteId: athleteId,
      athleteName: athleteName,
      athleteInitials: athleteInitials,
      athleteAvatarColorHex: athleteAvatarColorHex,
      athleteIsPro: athleteIsPro,
      isOwnActivity: isOwnActivity,
      title: title ?? this.title,
      description: description ?? this.description,
      sportType: sportType ?? this.sportType,
      runType: runType ?? this.runType,
      startedAt: startedAt ?? this.startedAt,
      location: location ?? this.location,
      distanceM: distanceM ?? this.distanceM,
      movingTimeSec: movingTimeSec ?? this.movingTimeSec,
      elapsedTimeSec: elapsedTimeSec ?? this.elapsedTimeSec,
      elevationGainM: elevationGainM ?? this.elevationGainM,
      elevationLossM: elevationLossM ?? this.elevationLossM,
      avgPaceSecPerKm: avgPaceSecPerKm ?? this.avgPaceSecPerKm,
      gapSecPerKm: gapSecPerKm ?? this.gapSecPerKm,
      avgHr: avgHr ?? this.avgHr,
      maxHr: maxHr ?? this.maxHr,
      avgCadence: avgCadence ?? this.avgCadence,
      calories: calories ?? this.calories,
      relativeEffort: relativeEffort ?? this.relativeEffort,
      perceivedExertion: perceivedExertion ?? this.perceivedExertion,
      gearId: clearGear ? null : (gearId ?? this.gearId),
      visibility: visibility ?? this.visibility,
      hideStartEnd: hideStartEnd ?? this.hideStartEnd,
      kudosCount: kudosCount ?? this.kudosCount,
      likedByMe: likedByMe ?? this.likedByMe,
      kudosNames: kudosNames ?? this.kudosNames,
      comments: comments ?? this.comments,
      routePoints: routePoints ?? this.routePoints,
      splits: splits ?? this.splits,
      matchedSegmentIds: matchedSegmentIds ?? this.matchedSegmentIds,
      prCount: prCount ?? this.prCount,
      komCount: komCount ?? this.komCount,
      clubId: clubId ?? this.clubId,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'athleteId': athleteId,
        'athleteName': athleteName,
        'athleteInitials': athleteInitials,
        'athleteAvatarColorHex': athleteAvatarColorHex,
        'athleteIsPro': athleteIsPro,
        'isOwnActivity': isOwnActivity,
        'title': title,
        'description': description,
        'sportType': sportType.name,
        'runType': runType.name,
        'startedAt': startedAt.toIso8601String(),
        'location': location,
        'distanceM': distanceM,
        'movingTimeSec': movingTimeSec,
        'elapsedTimeSec': elapsedTimeSec,
        'elevationGainM': elevationGainM,
        'elevationLossM': elevationLossM,
        'avgPaceSecPerKm': avgPaceSecPerKm,
        'gapSecPerKm': gapSecPerKm,
        'avgHr': avgHr,
        'maxHr': maxHr,
        'avgCadence': avgCadence,
        'calories': calories,
        'relativeEffort': relativeEffort,
        'perceivedExertion': perceivedExertion,
        'gearId': gearId,
        'visibility': visibility.name,
        'hideStartEnd': hideStartEnd,
        'kudosCount': kudosCount,
        'likedByMe': likedByMe,
        'kudosNames': kudosNames,
        'comments': comments.map((e) => e.toJson()).toList(),
        'routePoints': routePoints.map((e) => e.toJson()).toList(),
        'splits': splits.map((e) => e.toJson()).toList(),
        'matchedSegmentIds': matchedSegmentIds,
        'prCount': prCount,
        'komCount': komCount,
        'clubId': clubId,
      };

  factory Activity.fromJson(Map<String, dynamic> json) => Activity(
        id: json['id'] as String,
        athleteId: json['athleteId'] as String,
        athleteName: json['athleteName'] as String,
        athleteInitials: json['athleteInitials'] as String,
        athleteAvatarColorHex: json['athleteAvatarColorHex'] as int? ?? 0xFFC8FF00,
        athleteIsPro: json['athleteIsPro'] as bool? ?? true,
        isOwnActivity: json['isOwnActivity'] as bool? ?? false,
        title: json['title'] as String,
        description: json['description'] as String? ?? '',
        sportType: SportType.values.firstWhere(
          (e) => e.name == json['sportType'],
          orElse: () => SportType.run,
        ),
        runType: RunType.values.firstWhere(
          (e) => e.name == json['runType'],
          orElse: () => RunType.none,
        ),
        startedAt: DateTime.parse(json['startedAt'] as String),
        location: json['location'] as String? ?? 'Jakarta',
        distanceM: (json['distanceM'] as num).toDouble(),
        movingTimeSec: json['movingTimeSec'] as int,
        elapsedTimeSec: json['elapsedTimeSec'] as int?,
        elevationGainM: (json['elevationGainM'] as num?)?.toDouble() ?? 0,
        elevationLossM: (json['elevationLossM'] as num?)?.toDouble() ?? 0,
        avgPaceSecPerKm: (json['avgPaceSecPerKm'] as num).toDouble(),
        gapSecPerKm: (json['gapSecPerKm'] as num?)?.toDouble(),
        avgHr: json['avgHr'] as int? ?? 150,
        maxHr: json['maxHr'] as int? ?? 175,
        avgCadence: json['avgCadence'] as int? ?? 174,
        calories: json['calories'] as int?,
        relativeEffort: json['relativeEffort'] as int? ?? 35,
        perceivedExertion: json['perceivedExertion'] as int? ?? 5,
        gearId: json['gearId'] as String?,
        visibility: ActivityVisibility.values.firstWhere(
          (e) => e.name == json['visibility'],
          orElse: () => ActivityVisibility.everyone,
        ),
        hideStartEnd: json['hideStartEnd'] as bool? ?? false,
        kudosCount: json['kudosCount'] as int? ?? 0,
        likedByMe: json['likedByMe'] as bool? ?? false,
        kudosNames: (json['kudosNames'] as List<dynamic>? ?? [])
            .map((e) => e as String)
            .toList(),
        comments: (json['comments'] as List<dynamic>? ?? [])
            .map((e) => ActivityComment.fromJson(e as Map<String, dynamic>))
            .toList(),
        routePoints: (json['routePoints'] as List<dynamic>? ?? [])
            .map((e) => TrackPoint.fromJson(e as Map<String, dynamic>))
            .toList(),
        splits: (json['splits'] as List<dynamic>? ?? [])
            .map((e) => ActivitySplit.fromJson(e as Map<String, dynamic>))
            .toList(),
        matchedSegmentIds: (json['matchedSegmentIds'] as List<dynamic>? ?? [])
            .map((e) => e as String)
            .toList(),
        prCount: json['prCount'] as int? ?? 0,
        komCount: json['komCount'] as int? ?? 0,
        clubId: json['clubId'] as String?,
      );
}
