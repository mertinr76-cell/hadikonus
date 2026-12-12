class UserProfile {
  const UserProfile({
    required this.id,
    required this.displayName,
    required this.level,
    required this.xp,
    required this.role,
    required this.publicId,
    this.username,
    this.avatarUrl,
    this.coverUrl,
    this.bio = '',
    this.luckyId,
    this.activeBubbleId,
    this.activeFrameId,
    this.activeEntranceId,
    this.svipPoints = 0,
    this.svipLevel = 0,
    this.gender = 'belirtilmedi',
  });

  final String id;
  final int publicId;
  final String? username;
  final String displayName;
  final String? avatarUrl;
  final String? coverUrl;
  final String bio;
  final int level;
  final int xp;
  final String role;
  final String? luckyId;
  final String? activeBubbleId;
  final String? activeFrameId;
  final String? activeEntranceId;
  final int svipPoints;
  final int svipLevel;
  final String gender;

  bool get isSuperAdmin => role == 'super_admin';
  bool get hasLuckyId => luckyId != null && luckyId!.trim().isNotEmpty;
  bool get isSvip => svipLevel > 0;
  String get svipBadge => svipLevel > 0 ? 'SVIP$svipLevel' : 'SVIP';

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      publicId: (json['public_id'] as num?)?.toInt() ?? 0,
      username: json['username'] as String?,
      displayName: (json['display_name'] as String?) ?? 'Üye',
      avatarUrl: json['avatar_url'] as String?,
      coverUrl: json['cover_url'] as String?,
      bio: (json['bio'] as String?) ?? '',
      level: (json['level'] as num?)?.toInt() ?? 1,
      xp: (json['xp'] as num?)?.toInt() ?? 0,
      role: (json['role'] as String?) ?? 'user',
      luckyId: json['lucky_id'] as String?,
      activeBubbleId: json['active_bubble_id'] as String?,
      activeFrameId: json['active_frame_id'] as String?,
      activeEntranceId: json['active_entrance_id'] as String?,
      svipPoints: (json['svip_points'] as num?)?.toInt() ?? 0,
      svipLevel: (json['svip_level'] as num?)?.toInt() ?? 0,
      gender: (json['gender'] as String?) ?? 'belirtilmedi',
    );
  }
}

class WalletBalances {
  const WalletBalances({required this.coins, required this.diamonds});

  final int coins;
  final int diamonds;

  factory WalletBalances.fromJson(Map<String, dynamic> json) {
    return WalletBalances(
      coins: (json['coin_balance'] as num?)?.toInt() ?? 0,
      diamonds: (json['diamond_balance'] as num?)?.toInt() ?? 0,
    );
  }
}
