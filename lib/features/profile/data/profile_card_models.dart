import 'package:hadikonus/features/rooms/data/room_models.dart';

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
    final wealthXp = (json['wealth_xp'] as num?)?.toInt() ?? 0;
    final charmXp = (json['charm_xp'] as num?)?.toInt() ?? 0;
    final activityXp = (json['activity_xp'] as num?)?.toInt() ?? 0;
    return ProfileCardData(
      id: json['id'] as String,
      publicId: (json['public_id'] as num?)?.toInt() ?? 0,
      username: json['username'] as String?,
      displayName: (json['display_name'] as String?) ?? 'Üye',
      avatarUrl: json['avatar_url'] as String?,
      bio: (json['bio'] as String?) ?? '',
      level: (json['level'] as num?)?.toInt() ?? 1,
      wealthXp: wealthXp,
      charmXp: charmXp,
      activityXp: activityXp,
      wealthLevel: (json['wealth_level'] as num?)?.toInt() ??
          badgeLevelFromXp(wealthXp),
      charmLevel: (json['charm_level'] as num?)?.toInt() ??
          badgeLevelFromXp(charmXp),
      activityLevel: (json['activity_level'] as num?)?.toInt() ??
          badgeLevelFromXp(activityXp),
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

  /// RPC yoksa `profiles` satırından kart üret.
  factory ProfileCardData.fromProfileRow(Map<String, dynamic> json) {
    final wealthXp = (json['wealth_xp'] as num?)?.toInt() ?? 0;
    final charmXp = (json['charm_xp'] as num?)?.toInt() ?? 0;
    final activityXp = (json['activity_xp'] as num?)?.toInt() ?? 0;
    final wealthLevel = badgeLevelFromXp(wealthXp);
    final charmLevel = badgeLevelFromXp(charmXp);
    final activityLevel = badgeLevelFromXp(activityXp);
    final medals = <ProfileMedal>[
      if (wealthLevel >= 5)
        const ProfileMedal(code: 'wealth5', icon: '💎', label: 'Zengin 5'),
      if (wealthLevel >= 20)
        const ProfileMedal(code: 'wealth20', icon: '👑', label: 'Zengin 20'),
      if (charmLevel >= 5)
        const ProfileMedal(code: 'charm5', icon: '❤️', label: 'Cazibe 5'),
      if (charmLevel >= 20)
        const ProfileMedal(code: 'charm20', icon: '💖', label: 'Cazibe 20'),
      if (activityLevel >= 5)
        const ProfileMedal(code: 'act5', icon: '⭐', label: 'Aktif 5'),
      if (activityLevel >= 20)
        const ProfileMedal(code: 'act20', icon: '🌟', label: 'Aktif 20'),
      if (((json['svip_level'] as num?)?.toInt() ?? 0) > 0)
        const ProfileMedal(code: 'svip', icon: '🛡️', label: 'SVIP'),
      if ((json['lucky_id'] as String?)?.isNotEmpty == true)
        const ProfileMedal(code: 'lucky', icon: '🎯', label: 'Özel ID'),
    ];
    return ProfileCardData(
      id: json['id'] as String,
      publicId: (json['public_id'] as num?)?.toInt() ?? 0,
      username: json['username'] as String?,
      displayName: (json['display_name'] as String?) ?? 'Üye',
      avatarUrl: json['avatar_url'] as String?,
      bio: (json['bio'] as String?) ?? '',
      level: (json['level'] as num?)?.toInt() ?? 1,
      wealthXp: wealthXp,
      charmXp: charmXp,
      activityXp: activityXp,
      wealthLevel: wealthLevel,
      charmLevel: charmLevel,
      activityLevel: activityLevel,
      svipLevel: (json['svip_level'] as num?)?.toInt() ?? 0,
      gender: (json['gender'] as String?) ?? 'belirtilmedi',
      luckyId: json['lucky_id'] as String?,
      countryCode: (json['country_code'] as String?) ?? 'TR',
      medals: medals,
    );
  }
}
