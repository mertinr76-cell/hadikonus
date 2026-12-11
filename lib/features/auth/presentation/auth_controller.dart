import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:hadikonus/features/auth/data/auth_repository.dart';

/// Oturum değişince go_router'ı yeniler.
final authListenableProvider = Provider<AuthListenable>((ref) {
  final listenable = AuthListenable(ref.watch(authRepositoryProvider));
  ref.onDispose(listenable.dispose);
  return listenable;
});

class AuthListenable extends ChangeNotifier {
  AuthListenable(this._repository) {
    _subscription = _repository.authStateChanges().listen((_) {
      notifyListeners();
    });
  }

  final AuthRepository _repository;
  StreamSubscription<AuthState>? _subscription;

  User? get currentUser => _repository.currentUser;

  bool get isLoggedIn => currentUser != null;

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}

final authUserProvider = Provider<User?>((ref) {
  ref.watch(authListenableProvider);
  return ref.watch(authRepositoryProvider).currentUser;
});

class AuthActionState {
  const AuthActionState({
    this.busy = false,
    this.message,
    this.needsEmailConfirm = false,
  });

  final bool busy;
  final String? message;
  final bool needsEmailConfirm;

  AuthActionState copyWith({
    bool? busy,
    String? message,
    bool? needsEmailConfirm,
    bool clearMessage = false,
  }) {
    return AuthActionState(
      busy: busy ?? this.busy,
      message: clearMessage ? null : (message ?? this.message),
      needsEmailConfirm: needsEmailConfirm ?? this.needsEmailConfirm,
    );
  }
}

final authActionProvider =
    NotifierProvider<AuthActionController, AuthActionState>(
      AuthActionController.new,
    );

class AuthActionController extends Notifier<AuthActionState> {
  @override
  AuthActionState build() => const AuthActionState();

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  Future<bool> signIn({required String email, required String password}) async {
    state = const AuthActionState(busy: true);
    try {
      await _repo.signInWithEmail(email: email.trim(), password: password);
      state = const AuthActionState();
      return true;
    } on AuthNotConfiguredException catch (error) {
      state = AuthActionState(message: error.toString());
      return false;
    } on AuthException catch (error) {
      state = AuthActionState(message: _mapAuthError(error.message));
      return false;
    } on Object catch (error) {
      state = AuthActionState(message: error.toString());
      return false;
    }
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String displayName,
    String? username,
  }) async {
    state = const AuthActionState(busy: true);
    try {
      final response = await _repo.signUpWithEmail(
        email: email.trim(),
        password: password,
        displayName: displayName.trim(),
        username: username?.trim(),
      );
      if (response.session == null) {
        state = const AuthActionState(needsEmailConfirm: true);
        return false;
      }
      state = const AuthActionState();
      return true;
    } on AuthNotConfiguredException catch (error) {
      state = AuthActionState(message: error.toString());
      return false;
    } on AuthException catch (error) {
      state = AuthActionState(message: _mapAuthError(error.message));
      return false;
    } on Object catch (error) {
      state = AuthActionState(message: error.toString());
      return false;
    }
  }

  Future<void> signOut() async {
    await _repo.signOut();
  }

  String _mapAuthError(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('invalid login')) {
      return 'E-posta veya şifre yanlış.';
    }
    if (lower.contains('user already')) {
      return 'Bu e-posta zaten kayıtlı. Giriş yapmayı dene.';
    }
    if (lower.contains('password')) {
      return 'Şifre kurallara uymuyor. Büyük harf ve özel karakter ekle.';
    }
    if (lower.contains('email')) {
      return 'E-posta geçersiz veya doğrulanmamış.';
    }
    return raw;
  }
}
