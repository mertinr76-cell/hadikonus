import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:hadikonus/core/supabase/supabase_providers.dart';
import 'package:hadikonus/features/auth/presentation/auth_controller.dart';
import 'package:hadikonus/features/social/data/social_models.dart';

class SocialRepository {
  SocialRepository(this._client);

  final SupabaseClient _client;

  Future<List<ProfileSearchHit>> searchProfiles(String query) async {
    final q = query.trim();
    if (q.isEmpty) {
      return const [];
    }
    final rows = await _client
        .from('profiles')
        .select('id, display_name, username, avatar_url')
        .or('display_name.ilike.%$q%,username.ilike.%$q%')
        .limit(20);
    return rows.map(ProfileSearchHit.fromJson).toList();
  }

  Future<List<DmThreadSummary>> listThreads(String myId) async {
    final threads = await _client
        .from('dm_threads')
        .select('id, user_low, user_high, created_at')
        .or('user_low.eq.$myId,user_high.eq.$myId')
        .order('created_at', ascending: false);

    final result = <DmThreadSummary>[];
    for (final thread in threads) {
      final low = thread['user_low'] as String;
      final high = thread['user_high'] as String;
      final otherId = low == myId ? high : low;
      final profile = await _client
          .from('profiles')
          .select('display_name, avatar_url')
          .eq('id', otherId)
          .maybeSingle();
      final last = await _client
          .from('dm_messages')
          .select('body, created_at, kind')
          .eq('thread_id', thread['id'] as String)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();
      result.add(
        DmThreadSummary(
          id: thread['id'] as String,
          otherUserId: otherId,
          otherDisplayName:
              (profile?['display_name'] as String?) ?? 'Üye',
          otherAvatarUrl: profile?['avatar_url'] as String?,
          lastBody: last == null
              ? null
              : () {
                  final kind = last['kind'] as String?;
                  final body = last['body'] as String?;
                  if (kind == 'text' &&
                      body != null &&
                      body.startsWith('ROOM_INVITE|')) {
                    final parts = body.split('|');
                    final title =
                        parts.length > 2 ? parts[2] : 'Oda';
                    return 'Oda daveti: $title';
                  }
                  return kind == 'text' ? body : kind;
                }(),
          lastAt: last == null
              ? null
              : DateTime.tryParse(last['created_at'] as String? ?? ''),
        ),
      );
    }
    result.sort((a, b) {
      final aAt = a.lastAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bAt = b.lastAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bAt.compareTo(aAt);
    });
    return result;
  }

  Future<List<DmMessage>> listMessages(String threadId) async {
    final rows = await _client
        .from('dm_messages')
        .select()
        .eq('thread_id', threadId)
        .order('created_at')
        .limit(200);
    return rows.map(DmMessage.fromJson).toList();
  }

  Future<String> sendDm({
    required String otherUserId,
    required String kind,
    String body = '',
    String? mediaPath,
  }) async {
    final result = await _client.rpc(
      'send_dm',
      params: {
        'p_other': otherUserId,
        'p_kind': kind,
        'p_body': body,
        'p_media_path': mediaPath,
      },
    );
    return '$result';
  }

  Future<String> uploadMessageMedia({
    required String userId,
    required String localPath,
    required String ext,
  }) async {
    final bytes = await File(localPath).readAsBytes();
    final path =
        '$userId/${DateTime.now().millisecondsSinceEpoch}.$ext';
    await _client.storage.from('messages').uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(
        upsert: true,
        contentType: ext == 'm4a' || ext == 'aac'
            ? 'audio/mp4'
            : 'image/$ext',
      ),
    );
    return path;
  }

  Future<String> uploadMomentMedia({
    required String userId,
    required String localPath,
    required String ext,
  }) async {
    final bytes = await File(localPath).readAsBytes();
    final path =
        '$userId/${DateTime.now().millisecondsSinceEpoch}.$ext';
    await _client.storage.from('moments').uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(upsert: true, contentType: 'image/$ext'),
    );
    return _client.storage.from('moments').getPublicUrl(path);
  }

  Future<String?> messageMediaUrl(String? path) async {
    if (path == null || path.isEmpty) {
      return null;
    }
    if (path.startsWith('http')) {
      return path;
    }
    return _client.storage.from('messages').createSignedUrl(path, 3600);
  }

  Future<List<MomentPost>> listMoments(String? myId) async {
    final rows = await _client
        .from('moments')
        .select(
          'id, author_id, kind, body, media_path, created_at, profiles!moments_author_id_fkey(display_name, avatar_url)',
        )
        .order('created_at', ascending: false)
        .limit(50);

    final result = <MomentPost>[];
    for (final row in rows) {
      final id = row['id'] as String;
      final likes = await _client
          .from('moment_likes')
          .select('user_id')
          .eq('moment_id', id);
      final comments = await _client
          .from('moment_comments')
          .select('id')
          .eq('moment_id', id);
      final profile = row['profiles'];
      Map<String, dynamic>? map;
      if (profile is Map<String, dynamic>) {
        map = profile;
      }
      final likeUsers = likes
          .map((item) => item['user_id'] as String)
          .toList();
      result.add(
        MomentPost(
          id: id,
          authorId: row['author_id'] as String,
          kind: (row['kind'] as String?) ?? 'text',
          body: (row['body'] as String?) ?? '',
          mediaPath: row['media_path'] as String?,
          createdAt:
              DateTime.tryParse(row['created_at'] as String? ?? '') ??
              DateTime.now(),
          likeCount: likeUsers.length,
          commentCount: comments.length,
          likedByMe: myId != null && likeUsers.contains(myId),
          authorName: map?['display_name'] as String?,
          authorAvatar: map?['avatar_url'] as String?,
        ),
      );
    }
    return result;
  }

  Future<void> createMoment({
    required String authorId,
    required String kind,
    required String body,
    String? mediaPath,
  }) {
    return _client.from('moments').insert({
      'author_id': authorId,
      'kind': kind,
      'body': body,
      'media_path': mediaPath,
    });
  }

  Future<void> toggleLike({
    required String momentId,
    required String userId,
    required bool currentlyLiked,
  }) async {
    if (currentlyLiked) {
      await _client
          .from('moment_likes')
          .delete()
          .eq('moment_id', momentId)
          .eq('user_id', userId);
    } else {
      await _client.from('moment_likes').insert({
        'moment_id': momentId,
        'user_id': userId,
      });
    }
  }

  Future<List<MomentComment>> listComments(String momentId) async {
    final rows = await _client
        .from('moment_comments')
        .select('id, moment_id, author_id, body, created_at, profiles(display_name)')
        .eq('moment_id', momentId)
        .order('created_at');
    return rows.map(MomentComment.fromJson).toList();
  }

  Future<void> addComment({
    required String momentId,
    required String authorId,
    required String body,
  }) {
    return _client.from('moment_comments').insert({
      'moment_id': momentId,
      'author_id': authorId,
      'body': body.trim(),
    });
  }

  Future<void> giftMoment({
    required String giftId,
    required String receiverId,
    required String momentId,
  }) {
    return _client.rpc(
      'send_gift',
      params: {
        'p_gift_id': giftId,
        'p_receiver_id': receiverId,
        'p_quantity': 1,
        'p_moment_id': momentId,
      },
    );
  }

  Future<List<FamilyInfo>> listFamilies() async {
    final rows = await _client
        .from('families')
        .select()
        .order('level', ascending: false)
        .limit(40);
    final result = <FamilyInfo>[];
    for (final row in rows) {
      final members = await _client
          .from('family_members')
          .select('user_id')
          .eq('family_id', row['id'] as String);
      result.add(FamilyInfo.fromJson(row, memberCount: members.length));
    }
    return result;
  }

  Future<FamilyInfo?> myFamily(String userId) async {
    final membership = await _client
        .from('family_members')
        .select('family_id, role')
        .eq('user_id', userId)
        .maybeSingle();
    if (membership == null) {
      return null;
    }
    final family = await _client
        .from('families')
        .select()
        .eq('id', membership['family_id'] as String)
        .single();
    final members = await _client
        .from('family_members')
        .select('user_id')
        .eq('family_id', family['id'] as String);
    return FamilyInfo.fromJson(
      family,
      memberCount: members.length,
      myRole: membership['role'] as String?,
    );
  }

  Future<List<FamilyMemberInfo>> listFamilyMembers(String familyId) async {
    final rows = await _client
        .from('family_members')
        .select('user_id, role, joined_at, profiles(display_name, avatar_url)')
        .eq('family_id', familyId)
        .order('joined_at');
    final result = <FamilyMemberInfo>[];
    for (final row in rows) {
      final profile = row['profiles'];
      Map<String, dynamic>? map;
      if (profile is Map<String, dynamic>) {
        map = profile;
      }
      result.add(
        FamilyMemberInfo(
          userId: row['user_id'] as String,
          role: (row['role'] as String?) ?? 'member',
          displayName: (map?['display_name'] as String?) ?? 'Üye',
          avatarUrl: map?['avatar_url'] as String?,
          joinedAt: DateTime.tryParse(row['joined_at'] as String? ?? ''),
        ),
      );
    }
    return result;
  }

  Future<List<FamilyMemberRoom>> listFamilyMemberRooms(String familyId) async {
    final members = await _client
        .from('family_members')
        .select('user_id, profiles(display_name)')
        .eq('family_id', familyId);
    final result = <FamilyMemberRoom>[];
    for (final m in members) {
      final userId = m['user_id'] as String;
      final profile = m['profiles'];
      final ownerName = profile is Map<String, dynamic>
          ? (profile['display_name'] as String?) ?? 'Üye'
          : 'Üye';
      final rooms = await _client
          .from('rooms_public')
          .select('id, title, cover_url, is_locked, owner_id')
          .eq('owner_id', userId)
          .eq('is_active', true)
          .limit(3);
      for (final r in rooms) {
        result.add(
          FamilyMemberRoom(
            roomId: r['id'] as String,
            title: (r['title'] as String?) ?? 'Oda',
            ownerId: userId,
            ownerName: ownerName,
            coverUrl: r['cover_url'] as String?,
            isLocked: r['is_locked'] as bool? ?? false,
          ),
        );
      }
    }
    return result;
  }

  Future<List<FamilyMessage>> listFamilyMessages(String familyId) async {
    final rows = await _client
        .from('family_messages')
        .select('id, family_id, sender_id, body, created_at, profiles(display_name)')
        .eq('family_id', familyId)
        .order('created_at', ascending: false)
        .limit(80);
    return rows
        .map((e) => FamilyMessage.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList()
        .reversed
        .toList();
  }

  Future<FamilyMessage?> latestFamilyMessage(String familyId) async {
    final row = await _client
        .from('family_messages')
        .select('id, family_id, sender_id, body, created_at, profiles(display_name)')
        .eq('family_id', familyId)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    if (row == null) {
      return null;
    }
    return FamilyMessage.fromJson(row);
  }

  Future<String> createFamily(String name) async {
    final result = await _client.rpc(
      'create_family',
      params: {'p_name': name},
    );
    return '$result';
  }

  Future<void> joinFamily(String familyId) {
    return _client.rpc('join_family', params: {'p_family_id': familyId});
  }

  Future<void> leaveFamily() {
    return _client.rpc('leave_family');
  }

  Future<void> updateFamilyProfile({
    required String familyId,
    String? name,
    String? bio,
    String? emblemKey,
    String? emblemUrl,
  }) {
    return _client.rpc(
      'update_family_profile',
      params: {
        'p_family_id': familyId,
        'p_name': name,
        'p_bio': bio,
        'p_emblem_key': emblemKey,
        'p_emblem_url': emblemUrl,
      },
    );
  }

  Future<String> uploadFamilyEmblem({
    required String familyId,
    required List<int> bytes,
    required String ext,
    String? mimeType,
  }) async {
    final session = _client.auth.currentSession;
    if (session == null) {
      throw StateError('Oturum yok. Tekrar giriş yap.');
    }
    final userId = session.user.id;
    var clean = ext.replaceAll('.', '').toLowerCase().trim();
    if (clean == 'jpeg') clean = 'jpg';
    if (clean.isEmpty) {
      clean = switch (mimeType) {
        'image/png' => 'png',
        'image/webp' => 'webp',
        'image/gif' => 'gif',
        _ => 'jpg',
      };
    }
    final path =
        '$userId/clan-$familyId-${DateTime.now().millisecondsSinceEpoch}.$clean';
    final contentType = switch (clean) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      _ => 'image/jpeg',
    };
    final data = bytes is Uint8List ? bytes : Uint8List.fromList(bytes);
    try {
      await _client.storage.from('covers').uploadBinary(
        path,
        data,
        fileOptions: FileOptions(upsert: true, contentType: contentType),
      );
    } on StorageException catch (error) {
      throw StateError(error.message);
    }
    final publicUrl = _client.storage.from('covers').getPublicUrl(path);
    return '$publicUrl?v=${DateTime.now().millisecondsSinceEpoch}';
  }

  Future<void> setFamilyMemberRole({
    required String familyId,
    required String userId,
    required String role,
  }) {
    return _client.rpc(
      'set_family_member_role',
      params: {
        'p_family_id': familyId,
        'p_user_id': userId,
        'p_role': role,
      },
    );
  }

  Future<void> sendFamilyMessage({
    required String familyId,
    required String body,
  }) {
    return _client.rpc(
      'send_family_message',
      params: {
        'p_family_id': familyId,
        'p_body': body,
      },
    );
  }

  Future<CpBond?> myCp(String userId) async {
    final row = await _client
        .from('cp_bonds')
        .select('id, user_low, user_high, formed_at')
        .eq('status', 'active')
        .or('user_low.eq.$userId,user_high.eq.$userId')
        .maybeSingle();
    if (row == null) {
      return null;
    }
    final other =
        row['user_low'] == userId ? row['user_high'] as String : row['user_low'] as String;
    final profile = await _client
        .from('profiles')
        .select('display_name')
        .eq('id', other)
        .maybeSingle();
    return CpBond(
      id: row['id'] as String,
      otherUserId: other,
      otherDisplayName: (profile?['display_name'] as String?) ?? 'Üye',
      formedAt:
          DateTime.tryParse(row['formed_at'] as String? ?? '') ?? DateTime.now(),
    );
  }

  Future<void> sendFriendRequest(String otherId) {
    return _client.rpc(
      'send_friend_request',
      params: {'p_other': otherId},
    );
  }

  Future<void> followUser(String userId) async {
    final me = _client.auth.currentUser?.id;
    if (me == null || me == userId) {
      return;
    }
    await _client.from('follows').upsert({
      'follower_id': me,
      'following_id': userId,
    });
  }

  Future<void> unfollowUser(String userId) async {
    final me = _client.auth.currentUser?.id;
    if (me == null) {
      return;
    }
    await _client
        .from('follows')
        .delete()
        .eq('follower_id', me)
        .eq('following_id', userId);
  }

  Future<bool> isFollowing(String userId) async {
    final me = _client.auth.currentUser?.id;
    if (me == null) {
      return false;
    }
    final row = await _client
        .from('follows')
        .select('follower_id')
        .eq('follower_id', me)
        .eq('following_id', userId)
        .maybeSingle();
    return row != null;
  }

  Future<({int followers, int following, int visitors})> socialCounts(
    String userId,
  ) async {
    final followers = await _client
        .from('follows')
        .select('follower_id')
        .eq('following_id', userId);
    final following = await _client
        .from('follows')
        .select('following_id')
        .eq('follower_id', userId);
    var visitors = 0;
    try {
      final visits = await _client
          .from('profile_visits')
          .select('visitor_id')
          .eq('profile_id', userId);
      visitors = (visits as List).length;
    } on Object {
      visitors = 0;
    }
    return (
      followers: (followers as List).length,
      following: (following as List).length,
      visitors: visitors,
    );
  }

  Future<void> recordProfileVisit(String profileId) {
    return _client.rpc(
      'record_profile_visit',
      params: {'p_profile_id': profileId},
    );
  }

  Future<List<ProfileSearchHit>> listFollowers(String userId) async {
    final rows = await _client
        .from('follows')
        .select('follower_id')
        .eq('following_id', userId)
        .limit(100);
    final ids = [
      for (final row in rows) row['follower_id'] as String,
    ];
    return _profilesByIds(ids);
  }

  Future<List<ProfileSearchHit>> listFollowing(String userId) async {
    final rows = await _client
        .from('follows')
        .select('following_id')
        .eq('follower_id', userId)
        .limit(100);
    final ids = [
      for (final row in rows) row['following_id'] as String,
    ];
    return _profilesByIds(ids);
  }

  Future<List<ProfileSearchHit>> _profilesByIds(List<String> ids) async {
    if (ids.isEmpty) {
      return const [];
    }
    final profiles = await _client
        .from('profiles')
        .select('id, display_name, username, avatar_url')
        .inFilter('id', ids);
    return profiles.map(ProfileSearchHit.fromJson).toList();
  }

  Future<List<ProfileSearchHit>> listFriends() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) {
      return const [];
    }
    final rows = await _client
        .from('friendships')
        .select('requester_id, addressee_id')
        .eq('status', 'accepted')
        .or('requester_id.eq.$uid,addressee_id.eq.$uid')
        .limit(100);
    final otherIds = <String>{};
    for (final row in rows) {
      final low = row['requester_id'] as String;
      final high = row['addressee_id'] as String;
      otherIds.add(low == uid ? high : low);
    }
    if (otherIds.isEmpty) {
      return const [];
    }
    final profiles = await _client
        .from('profiles')
        .select('id, display_name, username, avatar_url')
        .inFilter('id', otherIds.toList());
    return profiles.map(ProfileSearchHit.fromJson).toList();
  }

  Future<PkMatch?> livePk(String roomId) async {
    final row = await _client
        .from('pk_matches')
        .select()
        .eq('room_id', roomId)
        .eq('status', 'live')
        .maybeSingle();
    if (row == null) {
      return null;
    }
    return PkMatch.fromJson(row);
  }

  Future<String> startPk({
    required String roomId,
    required int seconds,
    String? opponentId,
    String? giftId,
    String? opponentRoomId,
  }) async {
    final result = await _client.rpc(
      'start_pk',
      params: {
        'p_room_id': roomId,
        'p_seconds': seconds,
        'p_opponent_id': opponentId,
        'p_gift_id': giftId,
        'p_opponent_room_id': opponentRoomId,
      },
    );
    return '$result';
  }

  Future<void> joinPk(String matchId) {
    return _client.rpc('join_pk', params: {'p_match_id': matchId});
  }

  Future<void> addPkScore({
    required String matchId,
    required String side,
    required int points,
  }) {
    return _client.rpc(
      'add_pk_score',
      params: {
        'p_match_id': matchId,
        'p_side': side,
        'p_points': points,
      },
    );
  }

  Future<void> finishPk(String matchId) {
    return _client.rpc('finish_pk', params: {'p_match_id': matchId});
  }
}

final socialRepositoryProvider = Provider<SocialRepository?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) {
    return null;
  }
  return SocialRepository(client);
});

final dmThreadsProvider = FutureProvider<List<DmThreadSummary>>((ref) async {
  final user = ref.watch(authUserProvider);
  final repo = ref.watch(socialRepositoryProvider);
  if (user == null || repo == null) {
    return const [];
  }
  return repo.listThreads(user.id);
});

final momentsProvider = FutureProvider<List<MomentPost>>((ref) async {
  final user = ref.watch(authUserProvider);
  final repo = ref.watch(socialRepositoryProvider);
  if (repo == null) {
    return const [];
  }
  return repo.listMoments(user?.id);
});

final familiesProvider = FutureProvider<List<FamilyInfo>>((ref) async {
  final repo = ref.watch(socialRepositoryProvider);
  if (repo == null) {
    return const [];
  }
  return repo.listFamilies();
});

/// Herhangi bir kullanıcının klanı (oda sahibi başlığı için).
final familyOfUserProvider =
    FutureProvider.family<FamilyInfo?, String>((ref, userId) async {
  final repo = ref.watch(socialRepositoryProvider);
  if (repo == null || userId.isEmpty) {
    return null;
  }
  return repo.myFamily(userId);
});

final myFamilyProvider = FutureProvider<FamilyInfo?>((ref) async {
  final user = ref.watch(authUserProvider);
  final repo = ref.watch(socialRepositoryProvider);
  if (user == null || repo == null) {
    return null;
  }
  return repo.myFamily(user.id);
});

final familyMembersProvider =
    FutureProvider.family<List<FamilyMemberInfo>, String>((ref, familyId) async {
  final repo = ref.watch(socialRepositoryProvider);
  if (repo == null || familyId.isEmpty) {
    return const [];
  }
  return repo.listFamilyMembers(familyId);
});

final familyMemberRoomsProvider =
    FutureProvider.family<List<FamilyMemberRoom>, String>((ref, familyId) async {
  final repo = ref.watch(socialRepositoryProvider);
  if (repo == null || familyId.isEmpty) {
    return const [];
  }
  return repo.listFamilyMemberRooms(familyId);
});

final familyMessagesProvider =
    FutureProvider.family<List<FamilyMessage>, String>((ref, familyId) async {
  final repo = ref.watch(socialRepositoryProvider);
  if (repo == null || familyId.isEmpty) {
    return const [];
  }
  return repo.listFamilyMessages(familyId);
});

final myCpProvider = FutureProvider<CpBond?>((ref) async {
  final user = ref.watch(authUserProvider);
  final repo = ref.watch(socialRepositoryProvider);
  if (user == null || repo == null) {
    return null;
  }
  return repo.myCp(user.id);
});

final mySocialCountsProvider =
    FutureProvider<({int followers, int following, int visitors})>((ref) async {
  final user = ref.watch(authUserProvider);
  final repo = ref.watch(socialRepositoryProvider);
  if (user == null || repo == null) {
    return (followers: 0, following: 0, visitors: 0);
  }
  return repo.socialCounts(user.id);
});

String friendlySocialError(Object error) {
  if (error is PostgrestException) {
    return error.message;
  }
  if (!kIsWeb && error is FileSystemException) {
    return 'Dosya okunamadı.';
  }
  return error.toString();
}
