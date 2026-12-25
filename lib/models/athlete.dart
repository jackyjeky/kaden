enum UnitSystem { metric, imperial }

enum AppThemeMode { dark, light, system }

class PrivacyZone {
  final String id;
  final String name;
  final double lat;
  final double lng;
  final double radiusMeters;
  final bool enabled;

  const PrivacyZone({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
    this.radiusMeters = 400,
    this.enabled = true,
  });

  PrivacyZone copyWith({
    String? id,
    String? name,
    double? lat,
    double? lng,
    double? radiusMeters,
    bool? enabled,
  }) {
    return PrivacyZone(
      id: id ?? this.id,
      name: name ?? this.name,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      radiusMeters: radiusMeters ?? this.radiusMeters,
      enabled: enabled ?? this.enabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'lat': lat,
        'lng': lng,
        'radiusMeters': radiusMeters,
        'enabled': enabled,
      };

  factory PrivacyZone.fromJson(Map<String, dynamic> json) => PrivacyZone(
        id: json['id'] as String,
        name: json['name'] as String,
        lat: (json['lat'] as num).toDouble(),
        lng: (json['lng'] as num).toDouble(),
        radiusMeters: (json['radiusMeters'] as num?)?.toDouble() ?? 400,
        enabled: json['enabled'] as bool? ?? true,
      );
}

class Athlete {
  final String id;
  final String name;
  final String handle;
  final String location;
  final String bio;
  final String initials;
  final int avatarColorHex;
  final bool isPro;
  final int followersCount;
  final int followingCount;
  final double weightKg;

  const Athlete({
    required this.id,
    required this.name,
    required this.handle,
    required this.location,
    required this.bio,
    required this.initials,
    required this.avatarColorHex,
    this.isPro = true,
    this.followersCount = 248,
    this.followingCount = 132,
    this.weightKg = 66,
  });

  Athlete copyWith({
    String? id,
    String? name,
    String? handle,
    String? location,
    String? bio,
    String? initials,
    int? avatarColorHex,
    bool? isPro,
    int? followersCount,
    int? followingCount,
    double? weightKg,
  }) {
    return Athlete(
      id: id ?? this.id,
      name: name ?? this.name,
      handle: handle ?? this.handle,
      location: location ?? this.location,
      bio: bio ?? this.bio,
      initials: initials ?? this.initials,
      avatarColorHex: avatarColorHex ?? this.avatarColorHex,
      isPro: isPro ?? this.isPro,
      followersCount: followersCount ?? this.followersCount,
      followingCount: followingCount ?? this.followingCount,
      weightKg: weightKg ?? this.weightKg,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'handle': handle,
        'location': location,
        'bio': bio,
        'initials': initials,
        'avatarColorHex': avatarColorHex,
        'isPro': isPro,
        'followersCount': followersCount,
        'followingCount': followingCount,
        'weightKg': weightKg,
      };

  factory Athlete.fromJson(Map<String, dynamic> json) => Athlete(
        id: json['id'] as String,
        name: json['name'] as String,
        handle: json['handle'] as String? ?? '@runner',
        location: json['location'] as String? ?? 'Jakarta, ID',
        bio: json['bio'] as String? ?? '',
        initials: json['initials'] as String? ?? 'VR',
        avatarColorHex: json['avatarColorHex'] as int? ?? 0xFFC8FF00,
        isPro: json['isPro'] as bool? ?? true,
        followersCount: json['followersCount'] as int? ?? 0,
        followingCount: json['followingCount'] as int? ?? 0,
        weightKg: (json['weightKg'] as num?)?.toDouble() ?? 66,
      );
}

class UserAccount {
  final String id;
  final String email;
  final String passwordHash;
  final String displayName;
  final String handle;
  final DateTime createdAt;

  const UserAccount({
    required this.id,
    required this.email,
    required this.passwordHash,
    required this.displayName,
    required this.handle,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'passwordHash': passwordHash,
        'displayName': displayName,
        'handle': handle,
        'createdAt': createdAt.toIso8601String(),
      };

  factory UserAccount.fromJson(Map<String, dynamic> json) => UserAccount(
        id: json['id'] as String,
        email: json['email'] as String,
        passwordHash: json['passwordHash'] as String,
        displayName: json['displayName'] as String,
        handle: json['handle'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

class AthleteSettings {
  final int maxHr;
  final int restingHr;
  final int thresholdPaceSecPerKm;
  final UnitSystem units;
  final AppThemeMode themeMode;
  final bool autoPause;
  final bool audioCues;
  final List<PrivacyZone> privacyZones;

  const AthleteSettings({
    this.maxHr = 192,
    this.restingHr = 50,
    this.thresholdPaceSecPerKm = 275, // 4:35/km
    this.units = UnitSystem.metric,
    this.themeMode = AppThemeMode.dark,
    this.autoPause = true,
    this.audioCues = true,
    this.privacyZones = const [],
  });

  AthleteSettings copyWith({
    int? maxHr,
    int? restingHr,
    int? thresholdPaceSecPerKm,
    UnitSystem? units,
    AppThemeMode? themeMode,
    bool? autoPause,
    bool? audioCues,
    List<PrivacyZone>? privacyZones,
  }) {
    return AthleteSettings(
      maxHr: maxHr ?? this.maxHr,
      restingHr: restingHr ?? this.restingHr,
      thresholdPaceSecPerKm:
          thresholdPaceSecPerKm ?? this.thresholdPaceSecPerKm,
      units: units ?? this.units,
      themeMode: themeMode ?? this.themeMode,
      autoPause: autoPause ?? this.autoPause,
      audioCues: audioCues ?? this.audioCues,
      privacyZones: privacyZones ?? this.privacyZones,
    );
  }

  Map<String, dynamic> toJson() => {
        'maxHr': maxHr,
        'restingHr': restingHr,
        'thresholdPaceSecPerKm': thresholdPaceSecPerKm,
        'units': units.name,
        'themeMode': themeMode.name,
        'autoPause': autoPause,
        'audioCues': audioCues,
        'privacyZones': privacyZones.map((e) => e.toJson()).toList(),
      };

  factory AthleteSettings.fromJson(Map<String, dynamic> json) =>
      AthleteSettings(
        maxHr: json['maxHr'] as int? ?? 192,
        restingHr: json['restingHr'] as int? ?? 50,
        thresholdPaceSecPerKm: json['thresholdPaceSecPerKm'] as int? ?? 275,
        units: UnitSystem.values.firstWhere(
          (e) => e.name == json['units'],
          orElse: () => UnitSystem.metric,
        ),
        themeMode: AppThemeMode.values.firstWhere(
          (e) => e.name == json['themeMode'],
          orElse: () => AppThemeMode.dark,
        ),
        autoPause: json['autoPause'] as bool? ?? true,
        audioCues: json['audioCues'] as bool? ?? true,
        privacyZones: (json['privacyZones'] as List<dynamic>? ?? [])
            .map((e) => PrivacyZone.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
