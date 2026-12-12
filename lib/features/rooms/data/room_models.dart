import 'dart:math' as math;

class VoiceRoom {
  const VoiceRoom({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.micSeatCount,
    required this.isLocked,
    required this.isActive,
    required this.backgroundKey,
    this.coverUrl,
    this.announcement = '',
    this.musicUrl,
    this.displayId,
    this.micLayout = 'ten',
    this.throneUnlocked = false,
    this.vipUnlocked = false,
    this.specialUnlocked = false,
    this.inviteCode,
    this.createdAt,
    this.liveMemberCount = 0,
    this.giftHeat = 0,
  });

  final String id;
  final String ownerId;
  final String title;
  final String? coverUrl;
  final String announcement;
  final int micSeatCount;
  final bool isLocked;
  final bool isActive;
  final String backgroundKey;
  final String? musicUrl;
  final int? displayId;
  final String micLayout;
  final bool throneUnlocked;
  final bool vipUnlocked;
  final bool specialUnlocked;
  final String? inviteCode;
  final DateTime? createdAt;

  /// Odada şu an bulunan üye (left_at null).
  final int liveMemberCount;

  /// Son 24s hediye altını toplamı (lobi ısı).
  final int giftHeat;

  bool get hasThrones => micLayout == 'throne';
  bool get isVipLayout => micLayout == 'vip';
  bool get isSpecialLayout => micLayout == 'special';

  /// 0–3 ısı seviyesi (lobi chip rengi).
  int get heatLevel {
    if (giftHeat >= 500000 || liveMemberCount >= 20) {
      return 3;
    }
    if (giftHeat >= 50000 || liveMemberCount >= 8) {
      return 2;
    }
    if (giftHeat > 0 || liveMemberCount >= 2) {
      return 1;
    }
    return 0;
  }

  VoiceRoom copyWith({
    int? liveMemberCount,
    int? giftHeat,
  }) {
    return VoiceRoom(
      id: id,
      ownerId: ownerId,
      title: title,
      coverUrl: coverUrl,
      announcement: announcement,
      micSeatCount: micSeatCount,
      isLocked: isLocked,
      isActive: isActive,
      backgroundKey: backgroundKey,
      musicUrl: musicUrl,
      displayId: displayId,
      micLayout: micLayout,
      throneUnlocked: throneUnlocked,
      vipUnlocked: vipUnlocked,
      specialUnlocked: specialUnlocked,
      inviteCode: inviteCode,
      createdAt: createdAt,
      liveMemberCount: liveMemberCount ?? this.liveMemberCount,
      giftHeat: giftHeat ?? this.giftHeat,
    );
  }

  factory VoiceRoom.fromJson(Map<String, dynamic> json) {
    return VoiceRoom(
      id: json['id'] as String,
      ownerId: json['owner_id'] as String,
      title: (json['title'] as String?) ?? 'Oda',
      coverUrl: json['cover_url'] as String?,
      announcement: (json['announcement'] as String?) ?? '',
      micSeatCount: (json['mic_seat_count'] as num?)?.toInt() ?? 10,
      isLocked: json['is_locked'] as bool? ?? false,
      isActive: json['is_active'] as bool? ?? true,
      backgroundKey: (json['background_key'] as String?) ?? 'night',
      musicUrl: json['music_url'] as String?,
      displayId: (json['display_id'] as num?)?.toInt(),
      micLayout: (json['mic_layout'] as String?) ?? 'ten',
      throneUnlocked: json['throne_unlocked'] as bool? ?? false,
      vipUnlocked: json['vip_unlocked'] as bool? ?? false,
      specialUnlocked: json['special_unlocked'] as bool? ?? false,
      inviteCode: json['invite_code'] as String?,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.tryParse(json['created_at'] as String),
      liveMemberCount: (json['live_member_count'] as num?)?.toInt() ?? 0,
      giftHeat: (json['gift_heat'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Oda hediye tepsisi / burst için combo durumu.
class GiftBurstEvent {
  const GiftBurstEvent({
    required this.gift,
    required this.quantity,
    required this.combo,
    this.receiverName,
  });

  final GiftCatalogItem gift;
  final int quantity;
  final int combo;
  final String? receiverName;

  String get trayLabel {
    final base = gift.nameTr;
    if (combo > 1) {
      return '$base  x$combo';
    }
    if (quantity > 1) {
      return '$base  x$quantity';
    }
    return base;
  }
}

class MicSeat {
  const MicSeat({
    required this.roomId,
    required this.seatIndex,
    required this.isLocked,
    required this.isMuted,
    this.userId,
    this.displayName,
    this.avatarUrl,
    this.activeFrameId,
    this.luckyId,
    this.gender,
  });

  final String roomId;
  final int seatIndex;
  final String? userId;
  final bool isLocked;
  final bool isMuted;
  final String? displayName;
  final String? avatarUrl;
  final String? activeFrameId;
  final String? luckyId;
  final String? gender;

  bool get isEmpty => userId == null;
  bool get hasFrame => activeFrameId != null && activeFrameId!.isNotEmpty;

  MicSeat copyWith({String? gender}) {
    return MicSeat(
      roomId: roomId,
      seatIndex: seatIndex,
      isLocked: isLocked,
      isMuted: isMuted,
      userId: userId,
      displayName: displayName,
      avatarUrl: avatarUrl,
      activeFrameId: activeFrameId,
      luckyId: luckyId,
      gender: gender ?? this.gender,
    );
  }

  factory MicSeat.fromJson(Map<String, dynamic> json) {
    final profile = json['profiles'];
    Map<String, dynamic>? profileMap;
    if (profile is Map<String, dynamic>) {
      profileMap = profile;
    }
    return MicSeat(
      roomId: json['room_id'] as String,
      seatIndex: (json['seat_index'] as num).toInt(),
      userId: json['user_id'] as String?,
      isLocked: json['is_locked'] as bool? ?? false,
      isMuted: json['is_muted'] as bool? ?? false,
      displayName: profileMap?['display_name'] as String?,
      avatarUrl: profileMap?['avatar_url'] as String?,
      activeFrameId: profileMap?['active_frame_id'] as String?,
      luckyId: profileMap?['lucky_id'] as String?,
      gender: profileMap?['gender'] as String?,
    );
  }
}

class RoomMember {
  const RoomMember({
    required this.roomId,
    required this.userId,
    required this.role,
    required this.isMuted,
    this.displayName,
    this.avatarUrl,
  });

  final String roomId;
  final String userId;
  final String role;
  final bool isMuted;
  final String? displayName;
  final String? avatarUrl;

  bool get isStaff => role == 'owner' || role == 'room_admin';
  bool get isOwner => role == 'owner';

  factory RoomMember.fromJson(Map<String, dynamic> json) {
    final profile = json['profiles'];
    Map<String, dynamic>? profileMap;
    if (profile is Map<String, dynamic>) {
      profileMap = profile;
    }
    return RoomMember(
      roomId: json['room_id'] as String,
      userId: json['user_id'] as String,
      role: (json['role'] as String?) ?? 'member',
      isMuted: json['is_muted'] as bool? ?? false,
      displayName: profileMap?['display_name'] as String?,
      avatarUrl: profileMap?['avatar_url'] as String?,
    );
  }
}

class RoomChatMessage {
  const RoomChatMessage({
    required this.id,
    required this.roomId,
    required this.kind,
    required this.body,
    required this.createdAt,
    this.senderId,
    this.senderName,
    this.senderAvatarUrl,
    this.bubbleId,
    this.wealthLevel = 1,
    this.charmLevel = 1,
    this.activityLevel = 1,
  });

  final String id;
  final String roomId;
  final String? senderId;
  final String kind;
  final String body;
  final DateTime createdAt;
  final String? senderName;
  final String? senderAvatarUrl;
  final String? bubbleId;
  final int wealthLevel;
  final int charmLevel;
  final int activityLevel;

  bool get isGift => kind == 'gift';
  bool get isSystem => kind == 'system';
  bool get hasFancyBubble => bubbleId != null && bubbleId!.isNotEmpty;

  factory RoomChatMessage.fromJson(Map<String, dynamic> json) {
    final profile = json['profiles'];
    Map<String, dynamic>? profileMap;
    if (profile is Map) {
      profileMap = Map<String, dynamic>.from(profile);
    }
    final bubbleId = (json['bubble_id'] as String?) ??
        profileMap?['active_bubble_id'] as String?;
    final wealthXp = (profileMap?['wealth_xp'] as num?)?.toInt() ?? 0;
    final charmXp = (profileMap?['charm_xp'] as num?)?.toInt() ?? 0;
    final activityXp = (profileMap?['activity_xp'] as num?)?.toInt() ?? 0;
    return RoomChatMessage(
      id: json['id'] as String,
      roomId: json['room_id'] as String,
      senderId: json['sender_id'] as String?,
      kind: (json['kind'] as String?) ?? 'text',
      body: (json['body'] as String?) ?? '',
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      senderName: profileMap?['display_name'] as String?,
      senderAvatarUrl: profileMap?['avatar_url'] as String?,
      bubbleId: bubbleId,
      wealthLevel: badgeLevelFromXp(wealthXp),
      charmLevel: badgeLevelFromXp(charmXp),
      activityLevel: badgeLevelFromXp(activityXp),
    );
  }
}

/// Sunucu `badge_level_from_xp` ile aynı: 1 + floor(sqrt(xp/100)), tavan 250.
int badgeLevelFromXp(int xp) {
  if (xp <= 0) {
    return 1;
  }
  final level = 1 + math.sqrt(xp / 100.0).floor();
  if (level < 1) {
    return 1;
  }
  if (level > 250) {
    return 250;
  }
  return level;
}

/// Seviye N için gereken minimum XP (N = 1 + floor(sqrt(xp/100))).
int badgeXpFloorForLevel(int level) {
  final lv = level.clamp(1, 250);
  if (lv <= 1) {
    return 0;
  }
  final step = lv - 1;
  return 100 * step * step;
}

/// Mevcut XP'nin bir sonraki seviyeye progress'i (0–1). Tavan 250'de 1.
double badgeProgress(int xp) {
  final level = badgeLevelFromXp(xp);
  if (level >= 250) {
    return 1;
  }
  final floorXp = badgeXpFloorForLevel(level);
  final nextXp = badgeXpFloorForLevel(level + 1);
  final span = nextXp - floorXp;
  if (span <= 0) {
    return 1;
  }
  return ((xp - floorXp) / span).clamp(0.0, 1.0);
}

class GiftCatalogItem {
  const GiftCatalogItem({
    required this.id,
    required this.code,
    required this.nameTr,
    required this.nameEn,
    required this.coinPrice,
    required this.isFullscreen,
    this.assetKey,
    this.category = 'gift',
  });

  final String id;
  final String code;
  final String nameTr;
  final String nameEn;
  final int coinPrice;
  final bool isFullscreen;
  final String? assetKey;
  final String category;

  factory GiftCatalogItem.fromJson(Map<String, dynamic> json) {
    return GiftCatalogItem(
      id: json['id'] as String,
      code: (json['code'] as String?) ?? '',
      nameTr: (json['name_tr'] as String?) ?? 'Hediye',
      nameEn: (json['name_en'] as String?) ?? 'Gift',
      coinPrice: (json['coin_price'] as num?)?.toInt() ?? 0,
      isFullscreen: json['is_fullscreen'] as bool? ?? false,
      assetKey: json['asset_key'] as String?,
      category: (json['category'] as String?) ?? 'gift',
    );
  }
}

class LuckyPacket {
  const LuckyPacket({
    required this.id,
    required this.roomId,
    required this.senderId,
    required this.totalCoins,
    required this.remainingCoins,
    required this.totalCount,
    required this.remainingCount,
    required this.expiresAt,
  });

  final String id;
  final String roomId;
  final String senderId;
  final int totalCoins;
  final int remainingCoins;
  final int totalCount;
  final int remainingCount;
  final DateTime expiresAt;

  bool get isOpen =>
      remainingCount > 0 &&
      remainingCoins > 0 &&
      expiresAt.isAfter(DateTime.now());

  factory LuckyPacket.fromJson(Map<String, dynamic> json) {
    return LuckyPacket(
      id: json['id'] as String,
      roomId: json['room_id'] as String,
      senderId: json['sender_id'] as String,
      totalCoins: (json['total_coins'] as num?)?.toInt() ?? 0,
      remainingCoins: (json['remaining_coins'] as num?)?.toInt() ?? 0,
      totalCount: (json['total_count'] as num?)?.toInt() ?? 0,
      remainingCount: (json['remaining_count'] as num?)?.toInt() ?? 0,
      expiresAt:
          DateTime.tryParse(json['expires_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
