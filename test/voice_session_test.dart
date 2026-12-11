import 'package:flutter_test/flutter_test.dart';
import 'package:hadikonus/features/rooms/voice_session.dart';

void main() {
  test('uuid aynı kullanıcı için aynı Agora uid verir', () {
    const id = 'a1b2c3d4-e5f6-7890-abcd-ef1234567890';
    expect(VoiceSession.uidFromUuid(id), VoiceSession.uidFromUuid(id));
    expect(VoiceSession.uidFromUuid(id), isPositive);
    expect(
      VoiceSession.uidFromUuid(id),
      isNot(VoiceSession.uidFromUuid('00000000-0000-0000-0000-000000000001')),
    );
  });
}
