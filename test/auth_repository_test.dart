import 'package:flutter_test/flutter_test.dart';
import 'package:hadikonus/features/auth/data/auth_repository.dart';

void main() {
  test('sunucu yokken giriş denemesi anlaşılır hata verir', () {
    const repository = UnconfiguredAuthRepository();

    expect(repository.currentUser, isNull);
    expect(
      () => repository.signInWithEmail(email: 'ali@ornek.com', password: 'gizli'),
      throwsA(isA<AuthNotConfiguredException>()),
    );
  });
}
