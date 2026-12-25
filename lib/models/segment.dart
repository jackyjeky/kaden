import 'activity.dart';

enum LeaderboardFilter {
  overall('Overall'),
  following('Following'),
  myResults('My Results'),
  club('Club'),
  ageGroup('Age 25–34'),
  thisYear('This Year');

  final String label;
  const LeaderboardFilter(this.label);
}

class SegmentEffort {
  final String athleteName;
  final String athleteInitials;
  final int avatarColorHex;
  final int timeSec;
  final double paceSecPerKm;
  final DateTime date;
  final String ageGroup;
  final String clubName;
  final bool isFollowing;
  final bool isMe;

  const SegmentEffort({
    required this.athleteName,
    required this.athleteInitials,
    required this.avatarColorHex,
    required this.timeSec,
    required this.paceSecPerKm,
    required this.date,
    this.ageGroup = '25-34',
    this.clubName = 'GBK Dawn Pacers',
    this.isFollowing = false,
    this.isMe = false,
  });

  Map<String, dynamic> toJson() => {
        'athleteName': athleteName,
        'athleteInitials': athleteInitials,
        'avatarColorHex': avatarColorHex,
        'timeSec': timeSec,
        'paceSecPerKm': paceSecPerKm,
        'date': date.toIso8601String(),
        'ageGroup': ageGroup,
        'clubName': clubName,
        'isFollowing': isFollowing,
        'isMe': isMe,
      };

  factory SegmentEffort.fromJson(Map<String, dynamic> json) => SegmentEffort(
        athleteName: json['athleteName'] as String,
        athleteInitials: json['athleteInitials'] as String? ?? 'VR',
        avatarColorHex: json['avatarColorHex'] as int? ?? 0xFFC8FF00,
        timeSec: json['timeSec'] as int,
        paceSecPerKm: (json['paceSecPerKm'] as num).toDouble(),
        date: DateTime.parse(json['date'] as String),
        ageGroup: json['ageGroup'] as String? ?? '25-34',
        clubName: json['clubName'] as String? ?? 'GBK Dawn Pacers',
        isFollowing: json['isFollowing'] as bool? ?? false,
        isMe: json['isMe'] as bool? ?? false,
      );
}

class Segment {
  final String id;
  final String name;
  final String location;
  final SportType sportType;
  final List<TrackPoint> points;
  final double distanceM;
  final double avgGradePct;
  final double elevationGainM;
  final String komName;
  final int komTimeSec;
  final String qomName;
  final int qomTimeSec;
  final int? myBestTimeSec;
  final int? myRank;
  final int attemptsCount;
  final bool isStarred;
  final List<SegmentEffort> leaderboardEntries;

  const Segment({
    required this.id,
    required this.name,
    required this.location,
    required this.sportType,
    required this.points,
    required this.distanceM,
    required this.avgGradePct,
    required this.elevationGainM,
    required this.komName,
    required this.komTimeSec,
    required this.qomName,
    required this.qomTimeSec,
    this.myBestTimeSec,
    this.myRank,
    this.attemptsCount = 0,
    this.isStarred = false,
    this.leaderboardEntries = const [],
  });

  Segment copyWith({
    bool? isStarred,
    int? myBestTimeSec,
    int? myRank,
    int? attemptsCount,
    List<SegmentEffort>? leaderboardEntries,
  }) {
    return Segment(
      id: id,
      name: name,
      location: location,
      sportType: sportType,
      points: points,
      distanceM: distanceM,
      avgGradePct: avgGradePct,
      elevationGainM: elevationGainM,
      komName: komName,
      komTimeSec: komTimeSec,
      qomName: qomName,
      qomTimeSec: qomTimeSec,
      myBestTimeSec: myBestTimeSec ?? this.myBestTimeSec,
      myRank: myRank ?? this.myRank,
      attemptsCount: attemptsCount ?? this.attemptsCount,
      isStarred: isStarred ?? this.isStarred,
      leaderboardEntries: leaderboardEntries ?? this.leaderboardEntries,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'location': location,
        'sportType': sportType.name,
        'points': points.map((e) => e.toJson()).toList(),
        'distanceM': distanceM,
        'avgGradePct': avgGradePct,
        'elevationGainM': elevationGainM,
        'komName': komName,
        'komTimeSec': komTimeSec,
        'qomName': qomName,
        'qomTimeSec': qomTimeSec,
        'myBestTimeSec': myBestTimeSec,
        'myRank': myRank,
        'attemptsCount': attemptsCount,
        'isStarred': isStarred,
        'leaderboardEntries':
            leaderboardEntries.map((e) => e.toJson()).toList(),
      };

  factory Segment.fromJson(Map<String, dynamic> json) => Segment(
        id: json['id'] as String,
        name: json['name'] as String,
        location: json['location'] as String,
        sportType: SportType.values.firstWhere(
          (e) => e.name == json['sportType'],
          orElse: () => SportType.run,
        ),
        points: (json['points'] as List<dynamic>? ?? [])
            .map((e) => TrackPoint.fromJson(e as Map<String, dynamic>))
            .toList(),
        distanceM: (json['distanceM'] as num).toDouble(),
        avgGradePct: (json['avgGradePct'] as num?)?.toDouble() ?? 0,
        elevationGainM: (json['elevationGainM'] as num?)?.toDouble() ?? 0,
        komName: json['komName'] as String,
        komTimeSec: json['komTimeSec'] as int,
        qomName: json['qomName'] as String,
        qomTimeSec: json['qomTimeSec'] as int,
        myBestTimeSec: json['myBestTimeSec'] as int?,
        myRank: json['myRank'] as int?,
        attemptsCount: json['attemptsCount'] as int? ?? 0,
        isStarred: json['isStarred'] as bool? ?? false,
        leaderboardEntries: (json['leaderboardEntries'] as List<dynamic>? ?? [])
            .map((e) => SegmentEffort.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
