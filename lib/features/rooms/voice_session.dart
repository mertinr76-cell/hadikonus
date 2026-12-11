import 'package:hadikonus/core/agora/agora_config.dart';

/// Canlı ses oturumunun yeri.
///
/// 3. aşamada Agora bu sınıfın içine bağlanacak. Şimdi çağrılırsa
/// bilerek durur; uygulama mikrofon izni istemez.
class VoiceSession {
  const VoiceSession(this.config);

  final AgoraConfig config;

  Future<void> join({required String roomId}) {
    throw StateError(
      'Sesli oda $roomId henüz açık değil. Agora bağlantısı 3. aşamada kurulacak.',
    );
  }
}
