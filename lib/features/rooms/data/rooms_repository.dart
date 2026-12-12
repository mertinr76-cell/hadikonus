import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:hadikonus/core/supabase/supabase_providers.dart';
import 'package:hadikonus/features/games/data/games_repository.dart';
import 'package:hadikonus/features/rooms/data/room_models.dart';

class RoomsRepository {
  RoomsRepository(this._client);

  final SupabaseClient _client;

  Future<List<VoiceRoom>> listActiveRooms() async {
    final rows = await _client
        .from('rooms_public')
        .select()
        .eq('is_active', true)
        .order('created_at', ascending: false);
    final rooms = rows.map(VoiceRoom.fromJson).toList();
    return _enrichLobbyHeat(rooms);
  }

  /// Canlı üye + 24s hediye ısısı (lobi kartları).
  Future<List<VoiceRoom>> _enrichLobbyHeat(List<VoiceRoom> rooms) async {
    if (rooms.isEmpty) {
      return rooms;
    }
    final ids = rooms.map((r) => r.id).toList();
    final memberCounts = <String, int>{};
    final giftHeat = <String, int>{};
    try {
      final members = await _client
          .from('room_members')
          .select('room_id')
          .inFilter('room_id', ids)
          .isFilter('left_at', null);
      for (final row in members) {
        final id = row['room_id'] as String?;
        if (id == null) {
          continue;
        }
        memberCounts[id] = (memberCounts[id] ?? 0) + 1;
      }
    } on Object {
      // RLS/şema — ısı olmadan devam.
    }
    try {
      final since = DateTime.now()
          .toUtc()
          .subtract(const Duration(hours: 24))
          .toIso8601String();
      final gifts = await _client
          .from('gift_transactions')
          .select('room_id, coin_amount')
          .inFilter('room_id', ids)
          .gte('created_at', since);
      for (final row in gifts) {
        final id = row['room_id'] as String?;
        if (id == null) {
          continue;
        }
        final coins = (row['coin_amount'] as num?)?.toInt() ?? 0;
        giftHeat[id] = (giftHeat[id] ?? 0) + coins;
      }
    } on Object {
      // Hediye ısı opsiyonel.
    }
    return [
      for (final room in rooms)
        room.copyWith(
          liveMemberCount: memberCounts[room.id] ?? 0,
          giftHeat: giftHeat[room.id] ?? 0,
        ),
    ];
  }

  Future<VoiceRoom?> fetchMyActiveRoom(String ownerId) async {
    final row = await _client
        .from('rooms_public')
        .select()
        .eq('owner_id', ownerId)
        .eq('is_active', true)
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    if (row == null) {
      return null;
    }
    return VoiceRoom.fromJson(row);
  }

  Future<List<VoiceRoom>> listRoomsByIds(List<String> ids) async {
    if (ids.isEmpty) {
      return const [];
    }
    final rows = await _client
        .from('rooms_public')
        .select()
        .inFilter('id', ids)
        .eq('is_active', true);
    final map = <String, VoiceRoom>{};
    for (final row in rows) {
      final room = VoiceRoom.fromJson(row);
      map[room.id] = room;
    }
    // İstek sırasını koru (son girilenler için).
    return [
      for (final id in ids)
        if (map[id] != null) map[id]!,
    ];
  }

  /// Kullanıcının katıldığı (şu an içinde veya geçmişte) odalar.
  Future<List<VoiceRoom>> listJoinedRooms(String userId) async {
    final rows = await _client
        .from('room_members')
        .select('room_id, joined_at')
        .eq('user_id', userId)
        .order('joined_at', ascending: false)
        .limit(50);
    final ids = <String>[];
    for (final row in rows) {
      final id = row['room_id'] as String?;
      if (id != null && !ids.contains(id)) {
        ids.add(id);
      }
    }
    return listRoomsByIds(ids);
  }

  Future<VoiceRoom?> fetchRoom(String roomId) async {
    final row = await _client
        .from('rooms_public')
        .select()
        .eq('id', roomId)
        .maybeSingle();
    if (row == null) {
      return null;
    }
    return VoiceRoom.fromJson(row);
  }

  Future<VoiceRoom> createRoom({
    required String ownerId,
    required String title,
    required int micSeatCount,
    String announcement = '',
    String backgroundKey = 'night',
    String? password,
  }) async {
    final inserted = await _client.rpc(
      'create_voice_room',
      params: {
        'p_title': title.trim(),
        'p_mic_seat_count': micSeatCount,
        'p_announcement': announcement.trim(),
        'p_background_key': backgroundKey,
        'p_password': password?.trim().isEmpty == true
            ? null
            : password?.trim(),
      },
    );
    return VoiceRoom.fromJson(
      Map<String, dynamic>.from(inserted as Map),
    );
  }

  Future<VoiceRoom> setMicLayout({
    required String roomId,
    required String layout,
  }) async {
    final row = await _client.rpc(
      'set_room_mic_layout',
      params: {
        'p_room_id': roomId,
        'p_layout': layout,
      },
    );
    return VoiceRoom.fromJson(Map<String, dynamic>.from(row as Map));
  }

  Future<void> joinRoom({required String roomId, String? password}) {
    return _client.rpc(
      'join_room',
      params: {
        'p_room_id': roomId,
        'p_password': password,
      },
    );
  }

  Future<void> leaveRoom(String roomId) {
    return _client.rpc('leave_room', params: {'p_room_id': roomId});
  }

  Future<void> closeRoom(String roomId) {
    return _client.rpc('close_room', params: {'p_room_id': roomId});
  }

  Future<void> updateRoomLook({
    required String roomId,
    required String backgroundKey,
    String? musicUrl,
  }) {
    final trimmed = musicUrl?.trim();
    return _client
        .from('rooms')
        .update({
          'background_key': backgroundKey,
          'music_url': (trimmed == null || trimmed.isEmpty) ? null : trimmed,
        })
        .eq('id', roomId);
  }

  Future<void> updateRoomProfile({
    required String roomId,
    String? announcement,
    String? coverUrl,
    String? title,
  }) {
    return _client.rpc(
      'update_room_profile',
      params: {
        'p_room_id': roomId,
        'p_announcement': announcement,
        'p_cover_url': coverUrl,
        'p_title': title,
      },
    );
  }

  Future<String> uploadRoomCover({
    required String roomId,
    required Uint8List bytes,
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
    if (clean.isEmpty) clean = 'jpg';
    // Storage RLS: path auth.uid()/... olmalı.
    final path =
        '$userId/room-$roomId-${DateTime.now().millisecondsSinceEpoch}.$clean';
    final contentType = switch (clean) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };
    // room-covers veya covers (yedek) — ikisi de public.
    try {
      await _client.storage.from('room-covers').uploadBinary(
        path,
        bytes,
        fileOptions: FileOptions(upsert: true, contentType: contentType),
      );
      final publicUrl =
          _client.storage.from('room-covers').getPublicUrl(path);
      return '$publicUrl?v=${DateTime.now().millisecondsSinceEpoch}';
    } on StorageException {
      await _client.storage.from('covers').uploadBinary(
        path,
        bytes,
        fileOptions: FileOptions(upsert: true, contentType: contentType),
      );
      final publicUrl = _client.storage.from('covers').getPublicUrl(path);
      return '$publicUrl?v=${DateTime.now().millisecondsSinceEpoch}';
    }
  }

  Future<void> setRoomLock({required String roomId, String? password}) {
    return _client.rpc(
      'set_room_lock',
      params: {
        'p_room_id': roomId,
        'p_password': password,
      },
    );
  }

  Future<List<MicSeat>> fetchSeats(String roomId) async {
    try {
      final rows = await _client
          .from('mic_seats')
          .select(
            'room_id, seat_index, user_id, is_locked, is_muted, profiles(display_name, avatar_url, active_frame_id, lucky_id, gender)',
          )
          .eq('room_id', roomId)
          .order('seat_index', ascending: true);
      final seats = rows.map(MicSeat.fromJson).toList()
        ..sort((a, b) => a.seatIndex.compareTo(b.seatIndex));
      return seats;
    } on Object {
      // gender kolonu yoksa eski select.
      final rows = await _client
          .from('mic_seats')
          .select(
            'room_id, seat_index, user_id, is_locked, is_muted, profiles(display_name, avatar_url, active_frame_id, lucky_id)',
          )
          .eq('room_id', roomId)
          .order('seat_index', ascending: true);
      final seats = rows.map(MicSeat.fromJson).toList()
        ..sort((a, b) => a.seatIndex.compareTo(b.seatIndex));
      return seats;
    }
  }

  Future<List<RoomMember>> fetchMembers(String roomId) async {
    final rows = await _client
        .from('room_members')
        .select(
          'room_id, user_id, role, is_muted, profiles(display_name, avatar_url)',
        )
        .eq('room_id', roomId)
        .isFilter('left_at', null)
        .order('joined_at');
    return rows.map(RoomMember.fromJson).toList();
  }

  Future<List<RoomChatMessage>> fetchMessages(String roomId) async {
    final rows = await _client
        .from('room_messages')
        .select(
          'id, room_id, sender_id, kind, body, bubble_id, created_at, '
          'profiles(display_name, avatar_url, active_bubble_id, wealth_xp, charm_xp, activity_xp)',
        )
        .eq('room_id', roomId)
        .order('created_at', ascending: false)
        .limit(80);
    return rows.map(RoomChatMessage.fromJson).toList().reversed.toList();
  }

  Future<void> sendTextMessage({
    required String roomId,
    required String senderId,
    required String body,
    String? bubbleId,
  }) {
    return _client.from('room_messages').insert({
      'room_id': roomId,
      'sender_id': senderId,
      'kind': 'text',
      'body': body.trim(),
      if (bubbleId != null && bubbleId.isNotEmpty) 'bubble_id': bubbleId,
    });
  }

  Future<int> clearRoomChat(String roomId) async {
    final result = await _client.rpc(
      'clear_room_chat',
      params: {'p_room_id': roomId},
    );
    if (result is num) {
      return result.toInt();
    }
    return int.tryParse('$result') ?? 0;
  }

  Future<void> takeSeat({required String roomId, required int seatIndex}) {
    return _client.rpc(
      'take_mic_seat',
      params: {'p_room_id': roomId, 'p_seat_index': seatIndex},
    );
  }

  Future<void> leaveSeat(String roomId) {
    return _client.rpc('leave_mic_seat', params: {'p_room_id': roomId});
  }

  Future<void> setSeatState({
    required String roomId,
    required int seatIndex,
    required bool locked,
    required bool muted,
    required bool clear,
  }) {
    return _client.rpc(
      'set_seat_state',
      params: {
        'p_room_id': roomId,
        'p_seat_index': seatIndex,
        'p_locked': locked,
        'p_muted': muted,
        'p_clear': clear,
      },
    );
  }

  Future<void> setRoomRole({
    required String roomId,
    required String userId,
    required String role,
  }) {
    return _client.rpc(
      'set_room_role',
      params: {
        'p_room_id': roomId,
        'p_user_id': userId,
        'p_role': role,
      },
    );
  }

  Future<void> kickMember({required String roomId, required String userId}) {
    return _client.rpc(
      'kick_from_room',
      params: {'p_room_id': roomId, 'p_user_id': userId},
    );
  }

  Future<void> muteMember({
    required String roomId,
    required String userId,
    required bool muted,
  }) {
    return _client.rpc(
      'mute_room_member',
      params: {
        'p_room_id': roomId,
        'p_user_id': userId,
        'p_muted': muted,
      },
    );
  }

  Future<void> banMember({
    required String roomId,
    required String userId,
    String reason = 'Oda yasağı',
  }) {
    return _client.rpc(
      'ban_from_room',
      params: {
        'p_room_id': roomId,
        'p_user_id': userId,
        'p_reason': reason,
      },
    );
  }

  Future<List<GiftCatalogItem>> fetchGifts() async {
    final rows = await _client
        .from('gifts')
        .select()
        .eq('is_active', true)
        .order('sort_order');
    return rows.map(GiftCatalogItem.fromJson).toList();
  }

  Future<String> sendGift({
    required String giftId,
    required String receiverId,
    required String roomId,
    int quantity = 1,
  }) async {
    final result = await _client.rpc(
      'send_gift',
      params: {
        'p_gift_id': giftId,
        'p_receiver_id': receiverId,
        'p_quantity': quantity,
        'p_room_id': roomId,
      },
    );
    return '$result';
  }

  Future<String> ensureInviteCode(String roomId) async {
    final result = await _client.rpc(
      'ensure_room_invite_code',
      params: {'p_room_id': roomId},
    );
    return '$result';
  }

  Future<String> sendRoomInviteDm({
    required String roomId,
    required String otherUserId,
  }) async {
    final result = await _client.rpc(
      'send_room_invite_dm',
      params: {
        'p_room_id': roomId,
        'p_other_user_id': otherUserId,
      },
    );
    return '$result';
  }

  Future<List<LeaderboardEntry>> roomTrophyBoard({
    required String roomId,
    required int days,
  }) async {
    final rows = await _client.rpc(
      'room_trophy_board',
      params: {
        'p_room_id': roomId,
        'p_days': days,
      },
    );
    return (rows as List)
        .map(
          (row) => LeaderboardEntry.fromJson(
            Map<String, dynamic>.from(row as Map),
          ),
        )
        .toList();
  }

  Future<VoiceRoom?> findRoomByInviteCode(String code) async {
    final trimmed = code.trim().toUpperCase();
    if (trimmed.isEmpty) {
      return null;
    }
    final row = await _client
        .from('rooms_public')
        .select()
        .eq('invite_code', trimmed)
        .eq('is_active', true)
        .maybeSingle();
    if (row == null) {
      return null;
    }
    return VoiceRoom.fromJson(row);
  }

  Future<String> createLuckyPacket({
    required String roomId,
    required int totalCoins,
    required int totalCount,
    int ttlMinutes = 10,
  }) async {
    final result = await _client.rpc(
      'create_lucky_packet',
      params: {
        'p_room_id': roomId,
        'p_total_coins': totalCoins,
        'p_count': totalCount,
        'p_minutes': ttlMinutes,
      },
    );
    return '$result';
  }

  Future<int> claimLuckyPacket(String packetId) async {
    final result = await _client.rpc(
      'claim_lucky_packet',
      params: {'p_packet_id': packetId},
    );
    if (result is int) {
      return result;
    }
    if (result is num) {
      return result.toInt();
    }
    return int.parse('$result');
  }

  Future<List<LuckyPacket>> fetchOpenPackets(String roomId) async {
    final rows = await _client
        .from('lucky_packets')
        .select()
        .eq('room_id', roomId)
        .gt('remaining_count', 0)
        .order('created_at', ascending: false)
        .limit(20);
    return rows
        .map(LuckyPacket.fromJson)
        .where((packet) => packet.isOpen)
        .toList();
  }

  RealtimeChannel subscribeRoom({
    required String roomId,
    required void Function() onChange,
  }) {
    final channel = _client.channel('room-$roomId');
    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'mic_seats',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_id',
            value: roomId,
          ),
          callback: (_) => onChange(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'room_messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_id',
            value: roomId,
          ),
          callback: (_) => onChange(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'room_members',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_id',
            value: roomId,
          ),
          callback: (_) => onChange(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'lucky_packets',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_id',
            value: roomId,
          ),
          callback: (_) => onChange(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'pk_matches',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_id',
            value: roomId,
          ),
          callback: (_) => onChange(),
        )
        .subscribe();
    return channel;
  }
}

final roomsRepositoryProvider = Provider<RoomsRepository?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) {
    return null;
  }
  return RoomsRepository(client);
});

final activeRoomsProvider = FutureProvider<List<VoiceRoom>>((ref) async {
  final repo = ref.watch(roomsRepositoryProvider);
  if (repo == null) {
    return const [];
  }
  return repo.listActiveRooms();
});

final giftCatalogProvider = FutureProvider<List<GiftCatalogItem>>((ref) async {
  final repo = ref.watch(roomsRepositoryProvider);
  if (repo == null) {
    return const [];
  }
  return repo.fetchGifts();
});

String friendlyRoomError(Object error) {
  if (error is PostgrestException) {
    final message = error.message;
    if (message.contains('şifre')) {
      return 'Oda şifresi yanlış.';
    }
    if (message.contains('yasak')) {
      return 'Bu odadan yasaklandınız.';
    }
    if (message.contains('kilitli')) {
      return 'Bu koltuk kilitli.';
    }
    if (message.contains('dolu')) {
      return 'Bu koltuk dolu.';
    }
    if (message.contains('Yetersiz')) {
      return 'Yetersiz bakiye.';
    }
    if (message.contains('Oturum')) {
      return 'Önce giriş yapmalısın.';
    }
    if (message.contains('süren bir PK')) {
      return 'Bu odada zaten süren bir PK var.';
    }
    if (message.contains('Rakip odada')) {
      return 'Rakip odada değil.';
    }
    if (message.contains('PK zaten dolu')) {
      return 'PK zaten dolu.';
    }
    if (message.contains('hediye seçmelisin')) {
      return 'PK için bir hediye seçmelisin.';
    }
    if (message.contains('Rakip oda')) {
      return 'Rakip oda bulunamadı.';
    }
    return message;
  }
  return error.toString();
}
