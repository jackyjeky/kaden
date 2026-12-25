import 'activity.dart';

class SavedRoute {
  final String id;
  final String name;
  final double distanceM;
  final double elevationGainM;
  final DateTime createdAt;
  final List<TrackPoint> points;

  const SavedRoute({
    required this.id,
    required this.name,
    required this.distanceM,
    required this.elevationGainM,
    required this.createdAt,
    this.points = const [],
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'distanceM': distanceM,
        'elevationGainM': elevationGainM,
        'createdAt': createdAt.toIso8601String(),
        'points': points.map((p) => p.toJson()).toList(),
      };

  factory SavedRoute.fromJson(Map<String, dynamic> json) => SavedRoute(
        id: json['id'] as String? ?? 'rt_${DateTime.now().microsecondsSinceEpoch}',
        name: json['name'] as String? ?? 'Saved Route',
        distanceM: (json['distanceM'] as num?)?.toDouble() ?? 0.0,
        elevationGainM: (json['elevationGainM'] as num?)?.toDouble() ?? 0.0,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
        points: ((json['points'] as List?) ?? const [])
            .map((e) => TrackPoint.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}
