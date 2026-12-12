class ProfileMedal {
  const ProfileMedal({
    required this.code,
    required this.icon,
    required this.label,
  });

  final String code;
  final String icon;
  final String label;

  factory ProfileMedal.fromJson(Map<String, dynamic> json) {
    return ProfileMedal(
      code: (json['code'] as String?) ?? '',
      icon: (json['icon'] as String?) ?? '🏅',
      label: (json['label'] as String?) ?? '',
    );
  }
}

class ProfileCardFamily {
  const ProfileCardFamily({
    required this.id,
    required this.name,
    required this.level,
    this.emblemKey = 'crown',
    this.emblemUrl,
  });

  final String id;
  final String name;
  final int level;
  final String emblemKey;
  final String? emblemUrl;

  factory ProfileCardFamily.fromJson(Map<String, dynamic> json) {
    return ProfileCardFamily(
      id: json['id'] as String,
      name: (json['name'] as String?) ?? 'Klan',
      level: (json['level'] as num?)?.toInt() ?? 1,
      emblemKey: (json['emblem_key'] as String?) ?? 'crown',
      emblemUrl: json['emblem_url'] as String?,
    );
  }
}

class ProfileCardData {
  const ProfileCardData({
    required this.id,
    required this.publicId,
    required this.displayName,
    required this.level,
    required this.wealthLevel,
    required this.charmLevel,
    required this.activityLevel,
    required this.wealthXp,
    required this.charmXp,
    required this.activityXp,
    required this.svipLevel,
    required this.gender,
    required this.countryCode,
    required this.bio,
    required this.medals,
    this.username,
    this.avatarUrl,
    this.luckyId,
    this.family,
  });

  final String id;
  final int publicId;
  final String? username;
  final String displayName;
  final String? avatarUrl;
  final String bio;
  final int level;
  final int wealthXp;
  final int charmXp;
  final int activityXp;
  final int wealthLevel;
  final int charmLevel;
  final int activityLevel;
  final int svipLevel;
  final String gender;
  final String? luckyId;
  final String countryCode;
  final ProfileCardFamily? family;
  final List<ProfileMedal> medals;

  String get countryLabel => switch (countryCode.toUpperCase()) {
        'TR' => 'Turkey',
        'AZ' => 'Azerbaijan',
        'DE' => 'Germany',
        'US' => 'USA',
        _ => countryCode,
      };

  factory ProfileCardData.fromJson(Map<String, dynamic> json) {
    final familyRaw = json['family'];
    final medalsRaw = json['medals'];
    return ProfileCardData(
      id: json['id'] as String,
      publicId: (json['public_id'] as num?)?.toInt() ?? 0,
      username: json['username'] as String?,
      displayName: (json['display_name'] as String?) ?? 'Üye',
      avatarUrl: json['avatar_url'] as String?,
      bio: (json['bio'] as String?) ?? '',
      level: (json['level'] as num?)?.toInt() ?? 1,
      wealthXp: (json['wealth_xp'] as num?)?.toInt() ?? 0,
      charmXp: (json['charm_xp'] as num?)?.toInt() ?? 0,
      activityXp: (json['activity_xp'] as num?)?.toInt() ?? 0,
      wealthLevel: (json['wealth_level'] as num?)?.toInt() ?? 1,
      charmLevel: (json['charm_level'] as num?)?.toInt() ?? 1,
      activityLevel: (json['activity_level'] as num?)?.toInt() ?? 1,
      svipLevel: (json['svip_level'] as num?)?.toInt() ?? 0,
      gender: (json['gender'] as String?) ?? 'belirtilmedi',
      luckyId: json['lucky_id'] as String?,
      countryCode: (json['country_code'] as String?) ?? 'TR',
      family: familyRaw is Map
          ? ProfileCardFamily.fromJson(Map<String, dynamic>.from(familyRaw))
          : null,
      medals: medalsRaw is List
          ? medalsRaw
              .whereType<Map>()
              .map((e) => ProfileMedal.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : const [],
    );
  }
}
