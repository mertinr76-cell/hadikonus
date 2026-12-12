import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:hadikonus/core/agora/agora_config.dart';
import 'package:hadikonus/features/auth/presentation/auth_controller.dart';
import 'package:hadikonus/features/home/data/room_history_store.dart';
import 'package:hadikonus/features/profile/data/profile_repository.dart';
import 'package:hadikonus/features/rooms/data/room_models.dart';
import 'package:hadikonus/features/rooms/data/rooms_repository.dart';
import 'package:hadikonus/features/rooms/presentation/room_hold.dart';
import 'package:hadikonus/features/rooms/voice_session.dart';
import 'package:hadikonus/features/social/data/social_models.dart';
import 'package:hadikonus/features/social/data/social_repository.dart';

class RoomSessionState {
  const RoomSessionState({
    this.room,
    this.seats = const [],
    this.members = const [],
    this.messages = const [],
    this.packets = const [],
    this.loading = true,
    this.error,
    this.giftBurst,
    this.voiceJoined = false,
    this.voiceBroadcasting = false,
    this.localMuted = false,
    this.speakerMuted = false,
    this.speakingByUserId = const {},
    this.pk,
  });

  final VoiceRoom? room;
  final List<MicSeat> seats;
  final List<RoomMember> members;
  final List<RoomChatMessage> messages;
  final List<LuckyPacket> packets;
  final bool loading;
  final String? error;
  final GiftBurstEvent? giftBurst;
  final bool voiceJoined;
  final bool voiceBroadcasting;
  final bool localMuted;
  final bool speakerMuted;

  /// userId → ses seviyesi (0–255). Konuşma halkası için.
  final Map<String, int> speakingByUserId;
  final PkMatch? pk;

  RoomMember? memberFor(String? userId) {
    if (userId == null) {
      return null;
    }
    for (final member in members) {
      if (member.userId == userId) {
        return member;
      }
    }
    return null;
  }

  RoomSessionState copyWith({
    VoiceRoom? room,
    List<MicSeat>? seats,
    List<RoomMember>? members,
    List<RoomChatMessage>? messages,
    List<LuckyPacket>? packets,
    bool? loading,
    String? error,
    bool clearError = false,
    GiftBurstEvent? giftBurst,
    bool clearGiftBurst = false,
    bool? voiceJoined,
    bool? voiceBroadcasting,
    bool? localMuted,
    bool? speakerMuted,
    Map<String, int>? speakingByUserId,
    PkMatch? pk,
    bool clearPk = false,
  }) {
    return RoomSessionState(
      room: room ?? this.room,
      seats: seats ?? this.seats,
      members: members ?? this.members,
      messages: messages ?? this.messages,
      packets: packets ?? this.packets,
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
      giftBurst: clearGiftBurst ? null : (giftBurst ?? this.giftBurst),
      voiceJoined: voiceJoined ?? this.voiceJoined,
      voiceBroadcasting: voiceBroadcasting ?? this.voiceBroadcasting,
      localMuted: localMuted ?? this.localMuted,
      speakerMuted: speakerMuted ?? this.speakerMuted,
      speakingByUserId: speakingByUserId ?? this.speakingByUserId,
      pk: clearPk ? null : (pk ?? this.pk),
    );
  }
}

final roomSessionProvider = NotifierProvider.autoDispose
    .family<RoomSessionController, RoomSessionState, String>(
      RoomSessionController.new,
    );

class RoomSessionController extends Notifier<RoomSessionState> {
  RoomSessionController(this.roomId);

  final String roomId;

  RoomsRepository? get _repo => ref.read(roomsRepositoryProvider);
  SocialRepository? get _social => ref.read(socialRepositoryProvider);
  VoiceSession? _voice;
  RealtimeChannel? _channel;
  Timer? _poll;
  dynamic _keepAlive;
  String? _giftComboKey;
  DateTime? _giftComboAt;
  int _giftCombo = 0;
  bool _bootstrapped = false;

  /// Bu oturumda odaya girildiği an — eski sohbetler gösterilmez.
  DateTime? _sessionJoinedAt;

  @override
  RoomSessionState build() {
    _keepAlive ??= ref.keepAlive();
    ref.onDispose(() {
      _poll?.cancel();
      final channel = _channel;
      _channel = null;
      if (channel != null) {
        unawaited(channel.unsubscribe());
      }
      final voice = _voice;
      _voice = null;
      unawaited(voice?.leave() ?? Future<void>.value());
      _bootstrapped = false;
    });

    Future.microtask(_bootstrap);
    return const RoomSessionState();
  }

  Future<void> _bootstrap() async {
    if (_bootstrapped) {
      return;
    }
    final repo = _repo;
    final user = ref.read(authUserProvider);
    if (repo == null || user == null) {
      state = state.copyWith(
        loading: false,
        error: 'Sunucu veya oturum hazır değil.',
      );
      return;
    }

    try {
      await repo.joinRoom(roomId: roomId);
      unawaited(RoomHistoryStore().pushRecent(roomId));
      _sessionJoinedAt = DateTime.now().toUtc().subtract(
        const Duration(seconds: 1),
      );
      await refresh();
      _channel = repo.subscribeRoom(
        roomId: roomId,
        onChange: () {
          unawaited(refresh(quiet: true));
        },
      );
      _poll = Timer.periodic(const Duration(seconds: 12), (_) {
        unawaited(refresh(quiet: true));
      });

      _voice = VoiceSession(
        ref.read(agoraConfigProvider),
        onSpeakingChanged: _onSpeakingVolumes,
      );
      final onSeat = state.seats.any((seat) => seat.userId == user.id);
      try {
        await _voice!.join(
          roomId: roomId,
          uid: VoiceSession.uidFromUuid(user.id),
          asBroadcaster: onSeat,
        );
      } on Object {
        // Ses açılamasa bile oda UI çalışır.
      }
      _bootstrapped = true;
      state = state.copyWith(
        voiceJoined: _voice!.isJoined,
        voiceBroadcasting: _voice!.isBroadcasting,
        localMuted: _voice!.isLocalMuted,
        speakerMuted: _voice!.isSpeakerMuted,
      );
    } on Object catch (error) {
      state = state.copyWith(
        loading: false,
        error: friendlyRoomError(error),
      );
    }
  }

  /// Odayı küçült: çıkmadan uygulamada gez.
  void minimizeToPip() {
    final title = state.room?.title ?? 'Oda';
    ref.read(heldRoomProvider.notifier).hold(
          HeldRoom(roomId: roomId, title: title),
        );
  }

  Future<void> refresh({bool quiet = false}) async {
    final repo = _repo;
    if (repo == null) {
      return;
    }
    if (!quiet) {
      state = state.copyWith(loading: true, clearError: true);
    }
    try {
      final room = await repo.fetchRoom(roomId);
      final seats = await repo.fetchSeats(roomId);
      final members = await repo.fetchMembers(roomId);
      final joinedAt = _sessionJoinedAt;
      final allMessages = await repo.fetchMessages(roomId);
      final messages = joinedAt == null
          ? const <RoomChatMessage>[]
          : allMessages
              .where(
                (m) => !m.createdAt.toUtc().isBefore(joinedAt),
              )
              .toList();
      final packets = await repo.fetchOpenPackets(roomId);
      final pk = await _social?.livePk(roomId);

      final previousGiftIds = {
        for (final message in state.messages)
          if (message.isGift) message.id,
      };
      GiftBurstEvent? burst = state.giftBurst;
      for (final message in messages.reversed) {
        if (message.isGift && !previousGiftIds.contains(message.id)) {
          final gifts =
              ref.read(giftCatalogProvider).value ?? await repo.fetchGifts();
          for (final gift in gifts) {
            if (message.body.startsWith(gift.nameTr)) {
              final qtyMatch = RegExp(r'x(\d+)').firstMatch(message.body);
              final qty = int.tryParse(qtyMatch?.group(1) ?? '') ?? 1;
              burst = GiftBurstEvent(
                gift: gift,
                quantity: qty,
                combo: qty > 1 ? qty : 1,
                receiverName: null,
              );
              break;
            }
          }
          break;
        }
      }

      final userId = ref.read(authUserProvider)?.id;
      final onSeat = seats.any((seat) => seat.userId == userId);
      if (_voice != null && _voice!.isJoined) {
        await _voice!.setBroadcasting(onSeat);
      }

      state = state.copyWith(
        room: room,
        seats: seats,
        members: members,
        messages: messages,
        packets: packets,
        loading: false,
        clearError: true,
        giftBurst: burst,
        voiceJoined: _voice?.isJoined ?? false,
        voiceBroadcasting: _voice?.isBroadcasting ?? false,
        localMuted: _voice?.isLocalMuted ?? false,
        speakerMuted: _voice?.isSpeakerMuted ?? false,
        pk: pk,
        clearPk: pk == null,
      );
    } on Object catch (error) {
      state = state.copyWith(
        loading: false,
        error: friendlyRoomError(error),
      );
    }
  }

  Future<void> takeSeat(int index) async {
    await _repo?.takeSeat(roomId: roomId, seatIndex: index);
    await _voice?.setBroadcasting(true);
    await refresh(quiet: true);
  }

  Future<void> leaveSeat() async {
    await _repo?.leaveSeat(roomId);
    await _voice?.setBroadcasting(false);
    await refresh(quiet: true);
  }

  Future<void> sendChat(String body) async {
    final user = ref.read(authUserProvider);
    if (user == null || body.trim().isEmpty) {
      return;
    }
    final profile = await ref.read(myProfileProvider.future);
    await _repo?.sendTextMessage(
      roomId: roomId,
      senderId: user.id,
      body: body,
      bubbleId: profile?.activeBubbleId,
    );
    await refresh(quiet: true);
  }

  Future<void> sendGift({
    required GiftCatalogItem gift,
    required String receiverId,
    int quantity = 1,
  }) async {
    await _repo?.sendGift(
      giftId: gift.id,
      receiverId: receiverId,
      roomId: roomId,
      quantity: quantity,
    );
    ref.invalidate(myWalletProvider);
    ref.invalidate(myProfileProvider);
    ref.invalidate(myProfileCardProvider);
    ref.invalidate(profileCardProvider(receiverId));
    final me = ref.read(authUserProvider)?.id;
    if (me != null) {
      ref.invalidate(profileCardProvider(me));
    }
    final now = DateTime.now();
    final comboKey = '${gift.id}:$receiverId';
    if (_giftComboKey == comboKey &&
        _giftComboAt != null &&
        now.difference(_giftComboAt!) < const Duration(seconds: 3)) {
      _giftCombo += 1;
    } else {
      _giftCombo = 1;
    }
    _giftComboKey = comboKey;
    _giftComboAt = now;
    final event = GiftBurstEvent(
      gift: gift,
      quantity: quantity,
      combo: _giftCombo,
    );
    state = state.copyWith(giftBurst: event);
    if (!gift.isFullscreen) {
      Future<void>.delayed(const Duration(milliseconds: 2400), () {
        if (state.giftBurst?.gift.id == gift.id) {
          clearGiftBurst();
        }
      });
    }
    await refresh(quiet: true);
  }

  Future<void> createPacket({
    required int totalCoins,
    required int totalCount,
  }) async {
    await _repo?.createLuckyPacket(
      roomId: roomId,
      totalCoins: totalCoins,
      totalCount: totalCount,
    );
    ref.invalidate(myWalletProvider);
    await refresh(quiet: true);
  }

  Future<int> claimPacket(String packetId) async {
    final amount = await _repo?.claimLuckyPacket(packetId) ?? 0;
    ref.invalidate(myWalletProvider);
    await refresh(quiet: true);
    return amount;
  }

  Future<void> setSeatState({
    required int seatIndex,
    required bool locked,
    required bool muted,
    required bool clear,
  }) async {
    await _repo?.setSeatState(
      roomId: roomId,
      seatIndex: seatIndex,
      locked: locked,
      muted: muted,
      clear: clear,
    );
    await refresh(quiet: true);
  }

  Future<void> setMicLayout(String layout) async {
    final room = await _repo?.setMicLayout(roomId: roomId, layout: layout);
    ref.invalidate(myWalletProvider);
    if (room != null) {
      state = state.copyWith(room: room);
    }
    await refresh(quiet: true);
  }

  Future<void> setRole({required String userId, required String role}) async {
    await _repo?.setRoomRole(roomId: roomId, userId: userId, role: role);
    await refresh(quiet: true);
  }

  Future<void> kick(String userId) async {
    await _repo?.kickMember(roomId: roomId, userId: userId);
    await refresh(quiet: true);
  }

  Future<void> muteMember(String userId, bool muted) async {
    await _repo?.muteMember(roomId: roomId, userId: userId, muted: muted);
    await refresh(quiet: true);
  }

  Future<void> ban(String userId) async {
    await _repo?.banMember(roomId: roomId, userId: userId);
    await refresh(quiet: true);
  }

  Future<void> setLock(String? password) async {
    await _repo?.setRoomLock(roomId: roomId, password: password);
    await refresh(quiet: true);
  }

  Future<void> updateLook({
    required String backgroundKey,
    String? musicUrl,
  }) async {
    await _repo?.updateRoomLook(
      roomId: roomId,
      backgroundKey: backgroundKey,
      musicUrl: musicUrl,
    );
    await refresh(quiet: true);
  }

  Future<void> updateRoomProfile({
    String? announcement,
    String? coverUrl,
    String? title,
  }) async {
    await _repo?.updateRoomProfile(
      roomId: roomId,
      announcement: announcement,
      coverUrl: coverUrl,
      title: title,
    );
    await refresh(quiet: true);
  }

  Future<String?> uploadRoomCover({
    required List<int> bytes,
    required String ext,
    String? mimeType,
  }) async {
    final repo = _repo;
    if (repo == null) {
      return null;
    }
    return repo.uploadRoomCover(
      roomId: roomId,
      bytes: Uint8List.fromList(bytes),
      ext: ext,
      mimeType: mimeType,
    );
  }

  Future<void> closeRoom() async {
    await _repo?.closeRoom(roomId);
  }

  Future<void> leave() async {
    final held = ref.read(heldRoomProvider);
    if (held?.roomId == roomId) {
      ref.read(heldRoomProvider.notifier).clear();
    }
    await _voice?.leave();
    try {
      await _repo?.leaveRoom(roomId);
    } on Object {
      // Sahip leave_room yapamaz; yine de UI'dan çıkar.
    }
    _keepAlive?.close();
    _keepAlive = null;
  }

  void clearGiftBurst() {
    state = state.copyWith(clearGiftBurst: true);
  }

  Future<void> toggleLocalMute() async {
    final next = !(_voice?.isLocalMuted ?? false);
    await _voice?.setLocalMuted(next);
    state = state.copyWith(localMuted: next);
  }

  Future<void> toggleSpeakerMute() async {
    final next = !(_voice?.isSpeakerMuted ?? state.speakerMuted);
    await _voice?.setSpeakerMuted(next);
    state = state.copyWith(speakerMuted: next);
  }

  void _onSpeakingVolumes(Map<int, int> volumes) {
    final me = ref.read(authUserProvider)?.id;
    final mapped = <String, int>{};
    for (final seat in state.seats) {
      final uid = seat.userId;
      if (uid == null || seat.isMuted) {
        continue;
      }
      final agoraUid = VoiceSession.uidFromUuid(uid);
      final remote = volumes[agoraUid];
      if (remote != null && remote >= kSpeakingVolumeThreshold) {
        mapped[uid] = remote;
      }
    }
    // Yerel konuşmacı Agora/web'de uid=0 olarak gelir — sadece eşik üstü.
    final localVol = volumes[0];
    if (me != null &&
        localVol != null &&
        localVol >= kSpeakingVolumeThreshold &&
        state.voiceBroadcasting &&
        !state.localMuted) {
      mapped[me] = localVol;
    }
    // Değişmediyse gereksiz rebuild yok.
    if (_mapsEqual(state.speakingByUserId, mapped)) {
      return;
    }
    state = state.copyWith(speakingByUserId: mapped);
  }

  static bool _mapsEqual(Map<String, int> a, Map<String, int> b) {
    if (identical(a, b)) {
      return true;
    }
    if (a.length != b.length) {
      return false;
    }
    for (final e in a.entries) {
      if (b[e.key] != e.value) {
        return false;
      }
    }
    return true;
  }

  Future<void> startPk({
    int seconds = 180,
    String? opponentId,
    String? giftId,
    String? opponentRoomId,
  }) async {
    await _social?.startPk(
      roomId: roomId,
      seconds: seconds,
      opponentId: opponentId,
      giftId: giftId,
      opponentRoomId: opponentRoomId,
    );
    await refresh(quiet: true);
  }

  Future<void> joinPk() async {
    final matchId = state.pk?.id;
    if (matchId == null) {
      return;
    }
    await _social?.joinPk(matchId);
    await refresh(quiet: true);
  }

  Future<void> addPkPoints(String side, int points) async {
    final matchId = state.pk?.id;
    if (matchId == null) {
      return;
    }
    await _social?.addPkScore(matchId: matchId, side: side, points: points);
    await refresh(quiet: true);
  }

  Future<void> finishPk() async {
    final matchId = state.pk?.id;
    if (matchId == null) {
      return;
    }
    await _social?.finishPk(matchId);
    await refresh(quiet: true);
  }

  Future<void> clearChatPanel() async {
    await _repo?.clearRoomChat(roomId);
    _sessionJoinedAt = DateTime.now().toUtc().subtract(
      const Duration(seconds: 1),
    );
    state = state.copyWith(messages: const []);
    await refresh(quiet: true);
  }
}
