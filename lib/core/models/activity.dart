enum ActivityType {
  run,
  trail,
  ride,
  walk,
  hike,
  interval;

  String get label => switch (this) {
        ActivityType.run => 'Run',
        ActivityType.trail => 'Trail Run',
        ActivityType.ride => 'Ride',
        ActivityType.walk => 'Walk',
        ActivityType.hike => 'Hike',
        ActivityType.interval => 'Interval',
      };

  static ActivityType fromName(String? value) {
    return switch (value) {
      'trail' => ActivityType.trail,
      'ride' => ActivityType.ride,
      'walk' => ActivityType.walk,
      'hike' => ActivityType.hike,
      'interval' => ActivityType.interval,
      _ => ActivityType.run,
    };
  }
}

class TrackPoint {
  final double lat;
  final double lng;
  final double elevationM;
  final int timestampSec;
  final double accuracyM;
  final int heartRate;
  final int cadence;

  const TrackPoint({
    required this.lat,
    required this.lng,
    required this.elevationM,
    required this.timestampSec,
    this.accuracyM = 4.0,
    this.heartRate = 0,
    this.cadence = 0,
  });

  Map<String, dynamic> toJson() => {
        'lat': lat,
        'lng': lng,
        'elevationM': elevationM,
        'timestampSec': timestampSec,
        'accuracyM': accuracyM,
        'heartRate': heartRate,
        'cadence': cadence,
      };

  factory TrackPoint.fromJson(Map<String, dynamic> json) => TrackPoint(
        lat: (json['lat'] as num?)?.toDouble() ?? 0.0,
        lng: (json['lng'] as num?)?.toDouble() ?? 0.0,
        elevationM: (json['elevationM'] as num?)?.toDouble() ?? 0.0,
        timestampSec: (json['timestampSec'] as num?)?.toInt() ?? 0,
        accuracyM: (json['accuracyM'] as num?)?.toDouble() ?? 4.0,
        heartRate: (json['heartRate'] as num?)?.toInt() ?? 0,
        cadence: (json['cadence'] as num?)?.toInt() ?? 0,
      );
}

class ActivitySplit {
  final int index;
  final double distanceM;
  final int durationSec;
  final double paceSecPerKm;
  final double elevationDeltaM;
  final bool isPartial;

  const ActivitySplit({
    required this.index,
    required this.distanceM,
    required this.durationSec,
    required this.paceSecPerKm,
    required this.elevationDeltaM,
    this.isPartial = false,
  });

  Map<String, dynamic> toJson() => {
        'index': index,
        'distanceM': distanceM,
        'durationSec': durationSec,
        'paceSecPerKm': paceSecPerKm,
        'elevationDeltaM': elevationDeltaM,
        'isPartial': isPartial,
      };

  factory ActivitySplit.fromJson(Map<String, dynamic> json) => ActivitySplit(
        index: (json['index'] as num?)?.toInt() ?? 1,
        distanceM: (json['distanceM'] as num?)?.toDouble() ?? 0.0,
        durationSec: (json['durationSec'] as num?)?.toInt() ?? 0,
        paceSecPerKm: (json['paceSecPerKm'] as num?)?.toDouble() ?? 0.0,
        elevationDeltaM: (json['elevationDeltaM'] as num?)?.toDouble() ?? 0.0,
        isPartial: json['isPartial'] == true || json['isPartial'] == 1,
      );
}

class LapMarker {
  final int lapNumber;
  final int elapsedSec;
  final double distanceM;
  final double lapPaceSecPerKm;

  const LapMarker({
    required this.lapNumber,
    required this.elapsedSec,
    required this.distanceM,
    required this.lapPaceSecPerKm,
  });

  Map<String, dynamic> toJson() => {
        'lapNumber': lapNumber,
        'elapsedSec': elapsedSec,
        'distanceM': distanceM,
        'lapPaceSecPerKm': lapPaceSecPerKm,
      };

  factory LapMarker.fromJson(Map<String, dynamic> json) => LapMarker(
        lapNumber: (json['lapNumber'] as num?)?.toInt() ?? 1,
        elapsedSec: (json['elapsedSec'] as num?)?.toInt() ?? 0,
        distanceM: (json['distanceM'] as num?)?.toDouble() ?? 0.0,
        lapPaceSecPerKm: (json['lapPaceSecPerKm'] as num?)?.toDouble() ?? 0.0,
      );
}

class Activity {
  final String id;
  final String title;
  final String notes;
  final ActivityType type;
  final DateTime startedAt;
  final double distanceM;
  final int movingTimeSec;
  final int elapsedTimeSec;
  final double elevationGainM;
  final double elevationLossM;
  final double avgPaceSecPerKm;
  final double gapSecPerKm;
  final double maxPaceSecPerKm;
  final int estimatedCalories;
  final int relativeEffort;
  final String? shoeId;
  final bool hasPr;
  final List<TrackPoint> trackPoints;
  final List<ActivitySplit> splits;
  final List<LapMarker> laps;

  const Activity({
    required this.id,
    required this.title,
    this.notes = '',
    required this.type,
    required this.startedAt,
    required this.distanceM,
    required this.movingTimeSec,
    required this.elapsedTimeSec,
    required this.elevationGainM,
    required this.elevationLossM,
    required this.avgPaceSecPerKm,
    required this.gapSecPerKm,
    required this.maxPaceSecPerKm,
    required this.estimatedCalories,
    required this.relativeEffort,
    this.shoeId,
    this.hasPr = false,
    this.trackPoints = const [],
    this.splits = const [],
    this.laps = const [],
  });

  Activity copyWith({
    String? id,
    String? title,
    String? notes,
    ActivityType? type,
    DateTime? startedAt,
    double? distanceM,
    int? movingTimeSec,
    int? elapsedTimeSec,
    double? elevationGainM,
    double? elevationLossM,
    double? avgPaceSecPerKm,
    double? gapSecPerKm,
    double? maxPaceSecPerKm,
    int? estimatedCalories,
    int? relativeEffort,
    Object? shoeId = _unset,
    bool? hasPr,
    List<TrackPoint>? trackPoints,
    List<ActivitySplit>? splits,
    List<LapMarker>? laps,
  }) {
    return Activity(
      id: id ?? this.id,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      type: type ?? this.type,
      startedAt: startedAt ?? this.startedAt,
      distanceM: distanceM ?? this.distanceM,
      movingTimeSec: movingTimeSec ?? this.movingTimeSec,
      elapsedTimeSec: elapsedTimeSec ?? this.elapsedTimeSec,
      elevationGainM: elevationGainM ?? this.elevationGainM,
      elevationLossM: elevationLossM ?? this.elevationLossM,
      avgPaceSecPerKm: avgPaceSecPerKm ?? this.avgPaceSecPerKm,
      gapSecPerKm: gapSecPerKm ?? this.gapSecPerKm,
      maxPaceSecPerKm: maxPaceSecPerKm ?? this.maxPaceSecPerKm,
      estimatedCalories: estimatedCalories ?? this.estimatedCalories,
      relativeEffort: relativeEffort ?? this.relativeEffort,
      shoeId: identical(shoeId, _unset) ? this.shoeId : shoeId as String?,
      hasPr: hasPr ?? this.hasPr,
      trackPoints: trackPoints ?? this.trackPoints,
      splits: splits ?? this.splits,
      laps: laps ?? this.laps,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'notes': notes,
        'type': type.name,
        'startedAt': startedAt.toIso8601String(),
        'distanceM': distanceM,
        'movingTimeSec': movingTimeSec,
        'elapsedTimeSec': elapsedTimeSec,
        'elevationGainM': elevationGainM,
        'elevationLossM': elevationLossM,
        'avgPaceSecPerKm': avgPaceSecPerKm,
        'gapSecPerKm': gapSecPerKm,
        'maxPaceSecPerKm': maxPaceSecPerKm,
        'estimatedCalories': estimatedCalories,
        'relativeEffort': relativeEffort,
        'shoeId': shoeId,
        'hasPr': hasPr,
        'trackPoints': trackPoints.map((p) => p.toJson()).toList(),
        'splits': splits.map((s) => s.toJson()).toList(),
        'laps': laps.map((l) => l.toJson()).toList(),
      };

  factory Activity.fromJson(Map<String, dynamic> json) => Activity(
        id: json['id'] as String? ?? 'act_${DateTime.now().microsecondsSinceEpoch}',
        title: json['title'] as String? ?? 'Untitled Run',
        notes: json['notes'] as String? ?? '',
        type: ActivityType.fromName(json['type'] as String?),
        startedAt: DateTime.tryParse(json['startedAt'] as String? ?? '') ??
            DateTime.now(),
        distanceM: (json['distanceM'] as num?)?.toDouble() ?? 0.0,
        movingTimeSec: (json['movingTimeSec'] as num?)?.toInt() ?? 0,
        elapsedTimeSec: (json['elapsedTimeSec'] as num?)?.toInt() ?? 0,
        elevationGainM: (json['elevationGainM'] as num?)?.toDouble() ?? 0.0,
        elevationLossM: (json['elevationLossM'] as num?)?.toDouble() ?? 0.0,
        avgPaceSecPerKm: (json['avgPaceSecPerKm'] as num?)?.toDouble() ?? 0.0,
        gapSecPerKm: (json['gapSecPerKm'] as num?)?.toDouble() ?? 0.0,
        maxPaceSecPerKm: (json['maxPaceSecPerKm'] as num?)?.toDouble() ?? 0.0,
        estimatedCalories: (json['estimatedCalories'] as num?)?.toInt() ?? 0,
        relativeEffort: (json['relativeEffort'] as num?)?.toInt() ?? 0,
        shoeId: json['shoeId'] as String?,
        hasPr: json['hasPr'] == true || json['hasPr'] == 1,
        trackPoints: ((json['trackPoints'] as List?) ?? const [])
            .map((e) => TrackPoint.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        splits: ((json['splits'] as List?) ?? const [])
            .map(
                (e) => ActivitySplit.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        laps: ((json['laps'] as List?) ?? const [])
            .map((e) => LapMarker.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

const Object _unset = Object();
