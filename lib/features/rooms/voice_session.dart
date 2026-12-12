import 'dart:async';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:hadikonus/core/agora/agora_config.dart';

/// Canlı ses oturumu. Mobilde Agora; web'de dinleyici stub + yerel konuşma simülasyonu.
class VoiceSession {
  VoiceSession(this.config, {this.onSpeakingChanged});

  final AgoraConfig config;

  /// Agora uid → ses seviyesi (0–255). uid 0 = yerel.
  final void Function(Map<int, int> volumes)? onSpeakingChanged;

  RtcEngine? _engine;
  String? _channelId;
  bool _joined = false;
  bool _broadcasting = false;
  bool _localMuted = false;
  Timer? _webSpeakTimer;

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
      _broadcasting = asBroadcaster;
      _restartWebSpeakSim();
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
    engine.registerEventHandler(
      RtcEngineEventHandler(
        onAudioVolumeIndication: (
          connection,
          speakers,
          speakerNumber,
          totalVolume,
        ) {
          final map = <int, int>{};
          for (final s in speakers) {
            final id = s.uid ?? 0;
            final vol = s.volume ?? 0;
            if (vol > 8) {
              map[id] = vol;
            }
          }
          onSpeakingChanged?.call(map);
        },
      ),
    );
    await engine.enableAudioVolumeIndication(
      interval: 200,
      smooth: 3,
      reportVad: true,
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
    if (kIsWeb) {
      _restartWebSpeakSim();
      return;
    }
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
    if (kIsWeb) {
      _restartWebSpeakSim();
      return;
    }
    final engine = _engine;
    if (engine == null) {
      return;
    }
    await engine.muteLocalAudioStream(muted);
  }

  /// Web / Agora yokken: mikte + açıkken yerel konuşma halkası göster.
  void _restartWebSpeakSim() {
    _webSpeakTimer?.cancel();
    _webSpeakTimer = null;
    if (!_joined || !_broadcasting || _localMuted) {
      onSpeakingChanged?.call(const {});
      return;
    }
    // Dalgalı seviye: sürekli konuşuyor gibi (demo/web).
    var tick = 0;
    _webSpeakTimer = Timer.periodic(const Duration(milliseconds: 280), (_) {
      tick++;
      final pulse = 90 + ((tick % 5) * 22);
      onSpeakingChanged?.call({0: pulse});
    });
  }

  Future<void> leave() async {
    _webSpeakTimer?.cancel();
    _webSpeakTimer = null;
    final engine = _engine;
    _engine = null;
    _joined = false;
    _broadcasting = false;
    _localMuted = false;
    _channelId = null;
    onSpeakingChanged?.call(const {});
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
