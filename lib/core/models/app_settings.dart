enum KadenThemeMode {
  dark,
  light;

  String get label => switch (this) {
        KadenThemeMode.dark => 'Dark',
        KadenThemeMode.light => 'Light',
      };

  static KadenThemeMode fromName(String? value) {
    return value == 'light' ? KadenThemeMode.light : KadenThemeMode.dark;
  }
}

enum DistanceUnit {
  km,
  mi;

  String get shortLabel => switch (this) {
        DistanceUnit.km => 'km',
        DistanceUnit.mi => 'mi',
      };

  static DistanceUnit fromName(String? value) {
    return value == 'mi' ? DistanceUnit.mi : DistanceUnit.km;
  }
}

class AppSettings {
  final KadenThemeMode themeMode;
  final DistanceUnit unit;
  final bool autoPauseEnabled;
  final bool audioCuesEnabled;
  final String? defaultShoeId;
  final double weightKg;
  final String displayName;
  final String avatarInitials;
  final int avatarColorValue;

  const AppSettings({
    this.themeMode = KadenThemeMode.dark,
    this.unit = DistanceUnit.km,
    this.autoPauseEnabled = true,
    this.audioCuesEnabled = true,
    this.defaultShoeId,
    this.weightKg = 68.0,
    this.displayName = 'Kaden Athlete',
    this.avatarInitials = 'KA',
    this.avatarColorValue = 0xFFFC4C02,
  });

  AppSettings copyWith({
    KadenThemeMode? themeMode,
    DistanceUnit? unit,
    bool? autoPauseEnabled,
    bool? audioCuesEnabled,
    Object? defaultShoeId = _unset,
    double? weightKg,
    String? displayName,
    String? avatarInitials,
    int? avatarColorValue,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      unit: unit ?? this.unit,
      autoPauseEnabled: autoPauseEnabled ?? this.autoPauseEnabled,
      audioCuesEnabled: audioCuesEnabled ?? this.audioCuesEnabled,
      defaultShoeId: identical(defaultShoeId, _unset)
          ? this.defaultShoeId
          : defaultShoeId as String?,
      weightKg: weightKg ?? this.weightKg,
      displayName: displayName ?? this.displayName,
      avatarInitials: avatarInitials ?? this.avatarInitials,
      avatarColorValue: avatarColorValue ?? this.avatarColorValue,
    );
  }

  Map<String, dynamic> toJson() => {
        'themeMode': themeMode.name,
        'unit': unit.name,
        'autoPauseEnabled': autoPauseEnabled,
        'audioCuesEnabled': audioCuesEnabled,
        'defaultShoeId': defaultShoeId,
        'weightKg': weightKg,
        'displayName': displayName,
        'avatarInitials': avatarInitials,
        'avatarColorValue': avatarColorValue,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        themeMode: KadenThemeMode.fromName(json['themeMode'] as String?),
        unit: DistanceUnit.fromName(json['unit'] as String?),
        autoPauseEnabled: json['autoPauseEnabled'] as bool? ?? true,
        audioCuesEnabled: json['audioCuesEnabled'] as bool? ?? true,
        defaultShoeId: json['defaultShoeId'] as String?,
        weightKg: (json['weightKg'] as num?)?.toDouble() ?? 68.0,
        displayName: (json['displayName'] as String?)?.trim().isNotEmpty == true
            ? (json['displayName'] as String).trim()
            : 'Kaden Athlete',
        avatarInitials:
            (json['avatarInitials'] as String?)?.trim().isNotEmpty == true
                ? (json['avatarInitials'] as String).trim().toUpperCase()
                : 'KA',
        avatarColorValue:
            (json['avatarColorValue'] as num?)?.toInt() ?? 0xFFFC4C02,
      );
}

const Object _unset = Object();
