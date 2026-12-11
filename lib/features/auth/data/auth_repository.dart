import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:hadikonus/core/supabase/supabase_providers.dart';

class AuthNotConfiguredException implements Exception {
  const AuthNotConfiguredException();

  @override
  String toString() =>
      'Supabase ayarlı değil. SUPABASE_URL ve SUPABASE_ANON_KEY değerlerini .env dosyasına yazın.';
}

/// Giriş işlemlerinin sözleşmesi. Ekranlar 2. aşamada buna bağlanacak.
abstract interface class AuthRepository {
  User? get currentUser;

  Stream<AuthState> authStateChanges();

  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  });

  Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
    String? username,
  });

  Future<void> signOut();
}

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  @override
  User? get currentUser => _client.auth.currentUser;

  @override
  Stream<AuthState> authStateChanges() => _client.auth.onAuthStateChange;

  @override
  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) {
    return _client.auth.signInWithPassword(email: email, password: password);
  }

  @override
  Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
    String? username,
  }) {
    return _client.auth.signUp(
      email: email,
      password: password,
      data: {
        if (displayName != null && displayName.isNotEmpty)
          'display_name': displayName,
        if (username != null && username.isNotEmpty) 'username': username,
      },
    );
  }

  @override
  Future<void> signOut() => _client.auth.signOut();
}

class UnconfiguredAuthRepository implements AuthRepository {
  const UnconfiguredAuthRepository();

  @override
  User? get currentUser => null;

  @override
  Stream<AuthState> authStateChanges() => const Stream.empty();

  @override
  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) {
    throw const AuthNotConfiguredException();
  }

  @override
  Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
    String? username,
  }) {
    throw const AuthNotConfiguredException();
  }

  @override
  Future<void> signOut() async {}
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) {
    return const UnconfiguredAuthRepository();
  }
  return SupabaseAuthRepository(client);
});
