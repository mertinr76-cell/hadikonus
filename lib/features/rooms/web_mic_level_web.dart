import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// Tarayıcı mikrofonundan gerçek seviye (0–255).
class WebMicLevelMonitor {
  web.MediaStream? _stream;
  web.AudioContext? _ctx;
  web.AnalyserNode? _analyser;
  Timer? _timer;
  bool _running = false;

  Future<bool> start(void Function(int volume) onLevel) async {
    await stop();
    try {
      final media = web.window.navigator.mediaDevices;
      final stream = await media
          .getUserMedia(
            web.MediaStreamConstraints(audio: true.toJS, video: false.toJS),
          )
          .toDart;
      final ctx = web.AudioContext();
      final source = ctx.createMediaStreamSource(stream);
      final analyser = ctx.createAnalyser();
      analyser.fftSize = 512;
      analyser.smoothingTimeConstant = 0.55;
      source.connect(analyser);

      _stream = stream;
      _ctx = ctx;
      _analyser = analyser;
      _running = true;

      final data = Uint8List(analyser.frequencyBinCount);
      _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
        if (!_running || _analyser == null) {
          return;
        }
        _analyser!.getByteTimeDomainData(data.toJS);
        var peak = 0;
        for (final sample in data) {
          final d = (sample - 128).abs();
          if (d > peak) {
            peak = d;
          }
        }
        // Sessizlik ~0–8; konuşma belirgin şekilde üstünde.
        final vol = (peak * 3.2).round().clamp(0, 255);
        onLevel(vol);
      });
      return true;
    } on Object {
      await stop();
      return false;
    }
  }

  Future<void> stop() async {
    _running = false;
    _timer?.cancel();
    _timer = null;
    try {
      _analyser?.disconnect();
    } on Object {
      // ignore
    }
    _analyser = null;
    final ctx = _ctx;
    _ctx = null;
    if (ctx != null) {
      try {
        await ctx.close().toDart;
      } on Object {
        // ignore
      }
    }
    final stream = _stream;
    _stream = null;
    if (stream != null) {
      final tracks = stream.getTracks().toDart;
      for (final track in tracks) {
        track.stop();
      }
    }
  }
}
