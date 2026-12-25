import 'activity.dart';

class SavedRoute {
  final String id;
  final String name;
  final String description;
  final String location;
  final SportType sportType;
  final List<TrackPoint> points;
  final double distanceM;
  final double elevationGainM;
  final int estimatedTimeSec;
  final int surfacePavedPct;
  final String difficulty; // Easy, Moderate, Hard
  final bool isStarred;
  final DateTime createdAt;

  const SavedRoute({
    required this.id,
    required this.name,
    required this.description,
    required this.location,
    required this.sportType,
    required this.points,
    required this.distanceM,
    required this.elevationGainM,
    required this.estimatedTimeSec,
    this.surfacePavedPct = 95,
    this.difficulty = 'Moderate',
    this.isStarred = false,
    required this.createdAt,
  });

  SavedRoute copyWith({
    String? name,
    String? description,
    bool? isStarred,
  }) {
    return SavedRoute(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      location: location,
      sportType: sportType,
      points: points,
      distanceM: distanceM,
      elevationGainM: elevationGainM,
      estimatedTimeSec: estimatedTimeSec,
      surfacePavedPct: surfacePavedPct,
      difficulty: difficulty,
      isStarred: isStarred ?? this.isStarred,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'location': location,
        'sportType': sportType.name,
        'points': points.map((e) => e.toJson()).toList(),
        'distanceM': distanceM,
        'elevationGainM': elevationGainM,
        'estimatedTimeSec': estimatedTimeSec,
        'surfacePavedPct': surfacePavedPct,
        'difficulty': difficulty,
        'isStarred': isStarred,
        'createdAt': createdAt.toIso8601String(),
      };

  factory SavedRoute.fromJson(Map<String, dynamic> json) => SavedRoute(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String? ?? '',
        location: json['location'] as String? ?? 'Jakarta',
        sportType: SportType.values.firstWhere(
          (e) => e.name == json['sportType'],
          orElse: () => SportType.run,
        ),
        points: (json['points'] as List<dynamic>? ?? [])
            .map((e) => TrackPoint.fromJson(e as Map<String, dynamic>))
            .toList(),
        distanceM: (json['distanceM'] as num).toDouble(),
        elevationGainM: (json['elevationGainM'] as num?)?.toDouble() ?? 0,
        estimatedTimeSec: json['estimatedTimeSec'] as int? ?? 1800,
        surfacePavedPct: json['surfacePavedPct'] as int? ?? 95,
        difficulty: json['difficulty'] as String? ?? 'Moderate',
        isStarred: json['isStarred'] as bool? ?? false,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}
