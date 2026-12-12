class DmThreadSummary {
  const DmThreadSummary({
    required this.id,
    required this.otherUserId,
    required this.otherDisplayName,
    this.otherAvatarUrl,
    this.lastBody,
    this.lastAt,
  });

  final String id;
  final String otherUserId;
  final String otherDisplayName;
  final String? otherAvatarUrl;
  final String? lastBody;
  final DateTime? lastAt;
}

class DmMessage {
  const DmMessage({
    required this.id,
    required this.threadId,
    required this.senderId,
    required this.kind,
    required this.body,
    required this.createdAt,
    this.mediaPath,
    this.bubbleId,
  });

  final String id;
  final String threadId;
  final String senderId;
  final String kind;
  final String body;
  final String? mediaPath;
  final String? bubbleId;
  final DateTime createdAt;

  factory DmMessage.fromJson(Map<String, dynamic> json) {
    return DmMessage(
      id: json['id'] as String,
      threadId: json['thread_id'] as String,
      senderId: json['sender_id'] as String,
      kind: (json['kind'] as String?) ?? 'text',
      body: (json['body'] as String?) ?? '',
      mediaPath: json['media_path'] as String?,
      bubbleId: json['bubble_id'] as String?,
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class MomentPost {
  const MomentPost({
    required this.id,
    required this.authorId,
    required this.kind,
    required this.body,
    required this.createdAt,
    required this.likeCount,
    required this.commentCount,
    required this.likedByMe,
    this.mediaPath,
    this.authorName,
    this.authorAvatar,
  });

  final String id;
  final String authorId;
  final String kind;
  final String body;
  final String? mediaPath;
  final DateTime createdAt;
  final int likeCount;
  final int commentCount;
  final bool likedByMe;
  final String? authorName;
  final String? authorAvatar;
}

class MomentComment {
  const MomentComment({
    required this.id,
    required this.momentId,
    required this.authorId,
    required this.body,
    required this.createdAt,
    this.authorName,
  });

  final String id;
  final String momentId;
  final String authorId;
  final String body;
  final DateTime createdAt;
  final String? authorName;

  factory MomentComment.fromJson(Map<String, dynamic> json) {
    final profile = json['profiles'];
    Map<String, dynamic>? map;
    if (profile is Map<String, dynamic>) {
      map = profile;
    }
    return MomentComment(
      id: json['id'] as String,
      momentId: json['moment_id'] as String,
      authorId: json['author_id'] as String,
      body: (json['body'] as String?) ?? '',
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      authorName: map?['display_name'] as String?,
    );
  }
}

class FamilyInfo {
  const FamilyInfo({
    required this.id,
    required this.name,
    required this.leaderId,
    required this.level,
    required this.xp,
    required this.memberCount,
    this.bio = '',
    this.emblemKey = 'crown',
    this.emblemUrl,
    this.myRole,
  });

  final String id;
  final String name;
  final String leaderId;
  final int level;
  final int xp;
  final int memberCount;
  final String bio;
  final String emblemKey;
  final String? emblemUrl;
  final String? myRole;

  bool get canManage => myRole == 'leader' || myRole == 'elder';
  bool get isLeader => myRole == 'leader';
  bool get hasMediaEmblem =>
      emblemUrl != null && emblemUrl!.trim().isNotEmpty;

  factory FamilyInfo.fromJson(
    Map<String, dynamic> json, {
    int memberCount = 0,
    String? myRole,
  }) {
    return FamilyInfo(
      id: json['id'] as String,
      name: (json['name'] as String?) ?? 'Aile',
      leaderId: json['leader_id'] as String,
      level: (json['level'] as num?)?.toInt() ?? 1,
      xp: (json['xp'] as num?)?.toInt() ?? 0,
      memberCount: memberCount,
      bio: (json['bio'] as String?) ?? '',
      emblemKey: (json['emblem_key'] as String?) ?? 'crown',
      emblemUrl: json['emblem_url'] as String?,
      myRole: myRole,
    );
  }
}

class FamilyMemberInfo {
  const FamilyMemberInfo({
    required this.userId,
    required this.role,
    required this.displayName,
    this.avatarUrl,
    this.joinedAt,
  });

  final String userId;
  final String role;
  final String displayName;
  final String? avatarUrl;
  final DateTime? joinedAt;

  bool get isLeader => role == 'leader';
  bool get isElder => role == 'elder';
}

class FamilyMessage {
  const FamilyMessage({
    required this.id,
    required this.familyId,
    required this.senderId,
    required this.body,
    required this.createdAt,
    this.senderName,
  });

  final String id;
  final String familyId;
  final String senderId;
  final String body;
  final DateTime createdAt;
  final String? senderName;

  factory FamilyMessage.fromJson(Map<String, dynamic> json) {
    final profile = json['profiles'];
    Map<String, dynamic>? map;
    if (profile is Map<String, dynamic>) {
      map = profile;
    }
    return FamilyMessage(
      id: json['id'] as String,
      familyId: json['family_id'] as String,
      senderId: json['sender_id'] as String,
      body: (json['body'] as String?) ?? '',
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      senderName: map?['display_name'] as String?,
    );
  }
}

class FamilyMemberRoom {
  const FamilyMemberRoom({
    required this.roomId,
    required this.title,
    required this.ownerId,
    required this.ownerName,
    this.coverUrl,
    this.isLocked = false,
  });

  final String roomId;
  final String title;
  final String ownerId;
  final String ownerName;
  final String? coverUrl;
  final bool isLocked;
}

/// Klan sembol anahtarları (özel aile arması).
abstract final class FamilyEmblems {
  static const keys = <String>[
    'crown',
    'star',
    'fire',
    'moon',
    'wolf',
    'rose',
    'sword',
    'diamond',
  ];

  static String labelTr(String key) {
    return switch (key) {
      'star' => 'Yıldız',
      'fire' => 'Ateş',
      'moon' => 'Ay',
      'wolf' => 'Kurt',
      'rose' => 'Gül',
      'sword' => 'Kılıç',
      'diamond' => 'Elmas',
      _ => 'Taç',
    };
  }
}

class CpBond {
  const CpBond({
    required this.id,
    required this.otherUserId,
    required this.otherDisplayName,
    required this.formedAt,
  });

  final String id;
  final String otherUserId;
  final String otherDisplayName;
  final DateTime formedAt;
}

class PkMatch {
  const PkMatch({
    required this.id,
    required this.roomId,
    required this.status,
    required this.redScore,
    required this.blueScore,
    required this.endsAt,
    this.winner,
    this.starterId,
    this.redUserId,
    this.blueUserId,
    this.stakeCoins = 0,
    this.scoreGiftId,
    this.opponentRoomId,
  });

  final String id;
  final String roomId;
  final String status;
  final int redScore;
  final int blueScore;
  final DateTime endsAt;
  final String? winner;
  final String? starterId;
  final String? redUserId;
  final String? blueUserId;
  final int stakeCoins;
  final String? scoreGiftId;
  final String? opponentRoomId;

  bool get isLive => status == 'live' && endsAt.isAfter(DateTime.now());

  bool get awaitingOpponent => status == 'live' && blueUserId == null;

  bool get bothSidesReady =>
      redUserId != null && blueUserId != null;

  factory PkMatch.fromJson(Map<String, dynamic> json) {
    return PkMatch(
      id: json['id'] as String,
      roomId: json['room_id'] as String,
      status: (json['status'] as String?) ?? 'live',
      redScore: (json['red_score'] as num?)?.toInt() ?? 0,
      blueScore: (json['blue_score'] as num?)?.toInt() ?? 0,
      endsAt:
          DateTime.tryParse(json['ends_at'] as String? ?? '') ?? DateTime.now(),
      winner: json['winner'] as String?,
      starterId: json['starter_id'] as String?,
      redUserId: json['red_user_id'] as String?,
      blueUserId: json['blue_user_id'] as String?,
      stakeCoins: (json['stake_coins'] as num?)?.toInt() ?? 0,
      scoreGiftId: json['score_gift_id'] as String?,
      opponentRoomId: json['opponent_room_id'] as String?,
    );
  }
}

class ProfileSearchHit {
  const ProfileSearchHit({
    required this.id,
    required this.displayName,
    this.username,
    this.avatarUrl,
  });

  final String id;
  final String displayName;
  final String? username;
  final String? avatarUrl;

  factory ProfileSearchHit.fromJson(Map<String, dynamic> json) {
    return ProfileSearchHit(
      id: json['id'] as String,
      displayName: (json['display_name'] as String?) ?? 'Üye',
      username: json['username'] as String?,
      avatarUrl: json['avatar_url'] as String?,
    );
  }
}
