import 'activity.dart';

class ClubMemberStat {
  final String name;
  final String initials;
  final int avatarColorHex;
  final double weeklyKm;
  final double avgPaceSecPerKm;
  final double elevationM;
  final int runsCount;
  final bool isMe;

  const ClubMemberStat({
    required this.name,
    required this.initials,
    required this.avatarColorHex,
    required this.weeklyKm,
    required this.avgPaceSecPerKm,
    required this.elevationM,
    required this.runsCount,
    this.isMe = false,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'initials': initials,
        'avatarColorHex': avatarColorHex,
        'weeklyKm': weeklyKm,
        'avgPaceSecPerKm': avgPaceSecPerKm,
        'elevationM': elevationM,
        'runsCount': runsCount,
        'isMe': isMe,
      };

  factory ClubMemberStat.fromJson(Map<String, dynamic> json) => ClubMemberStat(
        name: json['name'] as String,
        initials: json['initials'] as String? ?? 'VR',
        avatarColorHex: json['avatarColorHex'] as int? ?? 0xFFC8FF00,
        weeklyKm: (json['weeklyKm'] as num).toDouble(),
        avgPaceSecPerKm: (json['avgPaceSecPerKm'] as num).toDouble(),
        elevationM: (json['elevationM'] as num?)?.toDouble() ?? 0,
        runsCount: json['runsCount'] as int? ?? 1,
        isMe: json['isMe'] as bool? ?? false,
      );
}

class Club {
  final String id;
  final String name;
  final String location;
  final String description;
  final SportType sportType;
  final int memberCount;
  final int accentColorHex;
  final bool isJoined;
  final String weeklyEvent;
  final List<ClubMemberStat> leaderboard;

  const Club({
    required this.id,
    required this.name,
    required this.location,
    required this.description,
    required this.sportType,
    required this.memberCount,
    required this.accentColorHex,
    this.isJoined = false,
    this.weeklyEvent = 'Sunday 6:00 AM Group Run',
    this.leaderboard = const [],
  });

  Club copyWith({bool? isJoined, int? memberCount}) => Club(
        id: id,
        name: name,
        location: location,
        description: description,
        sportType: sportType,
        memberCount: memberCount ?? this.memberCount,
        accentColorHex: accentColorHex,
        isJoined: isJoined ?? this.isJoined,
        weeklyEvent: weeklyEvent,
        leaderboard: leaderboard,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'location': location,
        'description': description,
        'sportType': sportType.name,
        'memberCount': memberCount,
        'accentColorHex': accentColorHex,
        'isJoined': isJoined,
        'weeklyEvent': weeklyEvent,
        'leaderboard': leaderboard.map((e) => e.toJson()).toList(),
      };

  factory Club.fromJson(Map<String, dynamic> json) => Club(
        id: json['id'] as String,
        name: json['name'] as String,
        location: json['location'] as String,
        description: json['description'] as String? ?? '',
        sportType: SportType.values.firstWhere(
          (e) => e.name == json['sportType'],
          orElse: () => SportType.run,
        ),
        memberCount: json['memberCount'] as int? ?? 120,
        accentColorHex: json['accentColorHex'] as int? ?? 0xFFC8FF00,
        isJoined: json['isJoined'] as bool? ?? false,
        weeklyEvent: json['weeklyEvent'] as String? ?? 'Weekly Social Run',
        leaderboard: (json['leaderboard'] as List<dynamic>? ?? [])
            .map((e) => ClubMemberStat.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

enum ChallengeMetric { distanceKm, elevationM, activitiesCount, singleRunKm }

class Challenge {
  final String id;
  final String title;
  final String subtitle;
  final String badgeLabel;
  final ChallengeMetric metric;
  final double targetValue;
  final double currentProgress;
  final int participantsCount;
  final int daysRemaining;
  final bool isJoined;
  final int accentColorHex;

  const Challenge({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.badgeLabel,
    required this.metric,
    required this.targetValue,
    this.currentProgress = 0,
    this.participantsCount = 12400,
    this.daysRemaining = 7,
    this.isJoined = false,
    this.accentColorHex = 0xFFC8FF00,
  });

  double get completionRatio =>
      targetValue <= 0 ? 0 : (currentProgress / targetValue).clamp(0.0, 1.0);

  bool get isCompleted => currentProgress >= targetValue;

  Challenge copyWith({bool? isJoined, double? currentProgress, int? participantsCount}) =>
      Challenge(
        id: id,
        title: title,
        subtitle: subtitle,
        badgeLabel: badgeLabel,
        metric: metric,
        targetValue: targetValue,
        currentProgress: currentProgress ?? this.currentProgress,
        participantsCount: participantsCount ?? this.participantsCount,
        daysRemaining: daysRemaining,
        isJoined: isJoined ?? this.isJoined,
        accentColorHex: accentColorHex,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'badgeLabel': badgeLabel,
        'metric': metric.name,
        'targetValue': targetValue,
        'currentProgress': currentProgress,
        'participantsCount': participantsCount,
        'daysRemaining': daysRemaining,
        'isJoined': isJoined,
        'accentColorHex': accentColorHex,
      };

  factory Challenge.fromJson(Map<String, dynamic> json) => Challenge(
        id: json['id'] as String,
        title: json['title'] as String,
        subtitle: json['subtitle'] as String,
        badgeLabel: json['badgeLabel'] as String? ?? 'TROPHY',
        metric: ChallengeMetric.values.firstWhere(
          (e) => e.name == json['metric'],
          orElse: () => ChallengeMetric.distanceKm,
        ),
        targetValue: (json['targetValue'] as num).toDouble(),
        currentProgress: (json['currentProgress'] as num?)?.toDouble() ?? 0,
        participantsCount: json['participantsCount'] as int? ?? 1000,
        daysRemaining: json['daysRemaining'] as int? ?? 7,
        isJoined: json['isJoined'] as bool? ?? false,
        accentColorHex: json['accentColorHex'] as int? ?? 0xFFC8FF00,
      );
}

enum GearType { shoe, bike }

class GearItem {
  final String id;
  final GearType type;
  final String brand;
  final String model;
  final String nickname;
  final double currentKm;
  final double maxKm;
  final bool isDefault;
  final bool isRetired;

  const GearItem({
    required this.id,
    required this.type,
    required this.brand,
    required this.model,
    required this.nickname,
    this.currentKm = 0,
    this.maxKm = 650,
    this.isDefault = false,
    this.isRetired = false,
  });

  double get wearRatio => maxKm <= 0 ? 0 : (currentKm / maxKm).clamp(0.0, 1.0);
  bool get needsReplacementWarning => wearRatio >= 0.8 && !isRetired;

  GearItem copyWith({
    String? brand,
    String? model,
    String? nickname,
    double? currentKm,
    double? maxKm,
    bool? isDefault,
    bool? isRetired,
  }) =>
      GearItem(
        id: id,
        type: type,
        brand: brand ?? this.brand,
        model: model ?? this.model,
        nickname: nickname ?? this.nickname,
        currentKm: currentKm ?? this.currentKm,
        maxKm: maxKm ?? this.maxKm,
        isDefault: isDefault ?? this.isDefault,
        isRetired: isRetired ?? this.isRetired,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'brand': brand,
        'model': model,
        'nickname': nickname,
        'currentKm': currentKm,
        'maxKm': maxKm,
        'isDefault': isDefault,
        'isRetired': isRetired,
      };

  factory GearItem.fromJson(Map<String, dynamic> json) => GearItem(
        id: json['id'] as String,
        type: GearType.values.firstWhere(
          (e) => e.name == json['type'],
          orElse: () => GearType.shoe,
        ),
        brand: json['brand'] as String,
        model: json['model'] as String,
        nickname: json['nickname'] as String,
        currentKm: (json['currentKm'] as num?)?.toDouble() ?? 0,
        maxKm: (json['maxKm'] as num?)?.toDouble() ?? 650,
        isDefault: json['isDefault'] as bool? ?? false,
        isRetired: json['isRetired'] as bool? ?? false,
      );
}

enum GoalPeriod { weekly, yearly }

enum GoalMetric { distanceKm, timeHours, elevationM }

class TrainingGoal {
  final String id;
  final GoalPeriod period;
  final GoalMetric metric;
  final double targetValue;
  final SportType sportType;

  const TrainingGoal({
    required this.id,
    required this.period,
    required this.metric,
    required this.targetValue,
    this.sportType = SportType.run,
  });

  TrainingGoal copyWith({
    GoalPeriod? period,
    GoalMetric? metric,
    double? targetValue,
    SportType? sportType,
  }) =>
      TrainingGoal(
        id: id,
        period: period ?? this.period,
        metric: metric ?? this.metric,
        targetValue: targetValue ?? this.targetValue,
        sportType: sportType ?? this.sportType,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'period': period.name,
        'metric': metric.name,
        'targetValue': targetValue,
        'sportType': sportType.name,
      };

  factory TrainingGoal.fromJson(Map<String, dynamic> json) => TrainingGoal(
        id: json['id'] as String,
        period: GoalPeriod.values.firstWhere(
          (e) => e.name == json['period'],
          orElse: () => GoalPeriod.weekly,
        ),
        metric: GoalMetric.values.firstWhere(
          (e) => e.name == json['metric'],
          orElse: () => GoalMetric.distanceKm,
        ),
        targetValue: (json['targetValue'] as num).toDouble(),
        sportType: SportType.values.firstWhere(
          (e) => e.name == json['sportType'],
          orElse: () => SportType.run,
        ),
      );
}

enum NotificationType { kudos, comment, kom, challenge, club, pr }

class AppNotification {
  final String id;
  final NotificationType type;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool isRead;
  final String? relatedActivityId;

  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    this.isRead = false,
    this.relatedActivityId,
  });

  AppNotification copyWith({bool? isRead}) => AppNotification(
        id: id,
        type: type,
        title: title,
        body: body,
        createdAt: createdAt,
        isRead: isRead ?? this.isRead,
        relatedActivityId: relatedActivityId,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'title': title,
        'body': body,
        'createdAt': createdAt.toIso8601String(),
        'isRead': isRead,
        'relatedActivityId': relatedActivityId,
      };

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: json['id'] as String,
        type: NotificationType.values.firstWhere(
          (e) => e.name == json['type'],
          orElse: () => NotificationType.kudos,
        ),
        title: json['title'] as String,
        body: json['body'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        isRead: json['isRead'] as bool? ?? false,
        relatedActivityId: json['relatedActivityId'] as String?,
      );
}
