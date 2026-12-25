class RunningShoe {
  final String id;
  final String name;
  final String brand;
  final double initialDistanceKm;
  final double maxDistanceKm;
  final bool isRetired;
  final bool isDefault;
  final DateTime createdAt;

  const RunningShoe({
    required this.id,
    required this.name,
    required this.brand,
    this.initialDistanceKm = 0.0,
    this.maxDistanceKm = 650.0,
    this.isRetired = false,
    this.isDefault = false,
    required this.createdAt,
  });

  RunningShoe copyWith({
    String? id,
    String? name,
    String? brand,
    double? initialDistanceKm,
    double? maxDistanceKm,
    bool? isRetired,
    bool? isDefault,
    DateTime? createdAt,
  }) {
    return RunningShoe(
      id: id ?? this.id,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      initialDistanceKm: initialDistanceKm ?? this.initialDistanceKm,
      maxDistanceKm: maxDistanceKm ?? this.maxDistanceKm,
      isRetired: isRetired ?? this.isRetired,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'brand': brand,
        'initialDistanceKm': initialDistanceKm,
        'maxDistanceKm': maxDistanceKm,
        'isRetired': isRetired,
        'isDefault': isDefault,
        'createdAt': createdAt.toIso8601String(),
      };

  factory RunningShoe.fromJson(Map<String, dynamic> json) => RunningShoe(
        id: json['id'] as String? ?? 'shoe_${DateTime.now().microsecondsSinceEpoch}',
        name: json['name'] as String? ?? 'Daily Trainer',
        brand: json['brand'] as String? ?? '',
        initialDistanceKm: (json['initialDistanceKm'] as num?)?.toDouble() ?? 0.0,
        maxDistanceKm: (json['maxDistanceKm'] as num?)?.toDouble() ?? 650.0,
        isRetired: json['isRetired'] == true || json['isRetired'] == 1,
        isDefault: json['isDefault'] == true || json['isDefault'] == 1,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
      );
}
