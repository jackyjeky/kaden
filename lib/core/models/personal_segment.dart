import 'activity.dart';

class PersonalSegment {
  final String id;
  final String name;
  final double distanceM;
  final int bestTimeSec;
  final int attemptCount;
  final List<TrackPoint> points;

  const PersonalSegment({
    required this.id,
    required this.name,
    required this.distanceM,
    required this.bestTimeSec,
    this.attemptCount = 1,
    this.points = const [],
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'distanceM': distanceM,
        'bestTimeSec': bestTimeSec,
        'attemptCount': attemptCount,
        'points': points.map((p) => p.toJson()).toList(),
      };

  factory PersonalSegment.fromJson(Map<String, dynamic> json) =>
      PersonalSegment(
        id: json['id'] as String? ?? 'seg_${DateTime.now().microsecondsSinceEpoch}',
        name: json['name'] as String? ?? 'Personal Segment',
        distanceM: (json['distanceM'] as num?)?.toDouble() ?? 0.0,
        bestTimeSec: (json['bestTimeSec'] as num?)?.toInt() ?? 0,
        attemptCount: (json['attemptCount'] as num?)?.toInt() ?? 1,
        points: ((json['points'] as List?) ?? const [])
            .map((e) => TrackPoint.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}
