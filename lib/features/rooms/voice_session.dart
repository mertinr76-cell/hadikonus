import 'dart:async';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:hadikonus/core/agora/agora_config.dart';

/// Canlı ses oturumu. Mobilde Agora; web'de şimdilik dinleyici stub.
class VoiceSession {
  VoiceSession(this.config);

  final AgoraConfig config;

  RtcEngine? _engine;
  String? _channelId;
  bool _joined = false;
  bool _broadcasting = false;
  bool _localMuted = false;

  bool get isJoined => _joined;
  bool get isBroadcasting => _broadcasting;
  bool get isLocalMuted => _localMuted;
  bool get isSupported => !kIsWeb && config.isConfigured;

  Future<void> join({
    required String roomId,
    required int uid,
    bool asBroadcaster = false,
  }) async {
    if (_joined && _channelId == roomId) {
      if (asBroadcaster != _broadcasting) {
        await setBroadcasting(asBroadcaster);
      }
      return;
    }

    await leave();

    if (kIsWeb) {
      _channelId = roomId;
      _joined = true;
      _broadcasting = false;
      return;
    }

    if (!config.isConfigured) {
      throw StateError('Agora App ID ayarlı değil.');
    }

    final mic = await Permission.microphone.request();
    if (!mic.isGranted) {
      throw StateError('Mikrofon izni verilmedi.');
    }

    final engine = createAgoraRtcEngine();
    await engine.initialize(
      RtcEngineContext(
        appId: config.appId,
        channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
      ),
    );
    await engine.enableAudio();
    await engine.setAINSMode(
      enabled: true,
      mode: AudioAinsMode.ainsModeBalanced,
    );
    await engine.setClientRole(
      role: asBroadcaster
          ? ClientRoleType.clientRoleBroadcaster
          : ClientRoleType.clientRoleAudience,
    );

    await engine.joinChannel(
      token: '',
      channelId: roomId,
      uid: uid,
      options: ChannelMediaOptions(
        channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
        clientRoleType: asBroadcaster
            ? ClientRoleType.clientRoleBroadcaster
            : ClientRoleType.clientRoleAudience,
        publishMicrophoneTrack: asBroadcaster,
        autoSubscribeAudio: true,
      ),
    );

    _engine = engine;
    _channelId = roomId;
    _joined = true;
    _broadcasting = asBroadcaster;
    _localMuted = false;
  }

  Future<void> setBroadcasting(bool enabled) async {
    if (!_joined) {
      return;
    }
    _broadcasting = enabled;
    final engine = _engine;
    if (engine == null) {
      return;
    }
    await engine.setClientRole(
      role: enabled
          ? ClientRoleType.clientRoleBroadcaster
          : ClientRoleType.clientRoleAudience,
    );
    await engine.updateChannelMediaOptions(
      ChannelMediaOptions(
        publishMicrophoneTrack: enabled && !_localMuted,
        clientRoleType: enabled
            ? ClientRoleType.clientRoleBroadcaster
            : ClientRoleType.clientRoleAudience,
      ),
    );
  }

  Future<void> setLocalMuted(bool muted) async {
    _localMuted = muted;
    final engine = _engine;
    if (engine == null) {
      return;
    }
    await engine.muteLocalAudioStream(muted);
  }

  Future<void> leave() async {
    final engine = _engine;
    _engine = null;
    _joined = false;
    _broadcasting = false;
    _localMuted = false;
    _channelId = null;
    if (engine == null) {
      return;
    }
    try {
      await engine.leaveChannel();
    } on Object {
      // Motor zaten kapalı olabilir.
    }
    try {
      await engine.release();
    } on Object {
      // Yok say.
    }
  }

  /// UUID'yi Agora'nın beklediği 32-bit uid'ye çevirir.
  static int uidFromUuid(String uuid) {
    var hash = 0;
    for (final unit in uuid.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }
}
