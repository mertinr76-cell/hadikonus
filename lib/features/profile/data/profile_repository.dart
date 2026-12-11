import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:hadikonus/core/supabase/supabase_providers.dart';
import 'package:hadikonus/features/auth/presentation/auth_controller.dart';
import 'package:hadikonus/features/profile/data/profile_models.dart';

class ProfileRepository {
  ProfileRepository(this._client);

  final SupabaseClient _client;

  Future<UserProfile?> fetchProfile(String userId) async {
    final row = await _client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
    if (row == null) {
      return null;
    }
    return UserProfile.fromJson(row);
  }

  Future<WalletBalances?> fetchWallet(String userId) async {
    final row = await _client
        .from('wallets')
        .select('coin_balance, diamond_balance')
        .eq('user_id', userId)
        .maybeSingle();
    if (row == null) {
      return null;
    }
    return WalletBalances.fromJson(row);
  }

  Future<UserProfile> updateProfile({
    required String userId,
    required String displayName,
    String? username,
    String? bio,
  }) async {
    final row = await _client
        .from('profiles')
        .update({
          'display_name': displayName.trim(),
          'username': username == null || username.trim().isEmpty
              ? null
              : username.trim(),
          'bio': bio?.trim() ?? '',
        })
        .eq('id', userId)
        .select()
        .single();
    return UserProfile.fromJson(row);
  }
}

final profileRepositoryProvider = Provider<ProfileRepository?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) {
    return null;
  }
  return ProfileRepository(client);
});

final myProfileProvider = FutureProvider<UserProfile?>((ref) async {
  final user = ref.watch(authUserProvider);
  final repo = ref.watch(profileRepositoryProvider);
  if (user == null || repo == null) {
    return null;
  }
  return repo.fetchProfile(user.id);
});

final myWalletProvider = FutureProvider<WalletBalances?>((ref) async {
  final user = ref.watch(authUserProvider);
  final repo = ref.watch(profileRepositoryProvider);
  if (user == null || repo == null) {
    return null;
  }
  return repo.fetchWallet(user.id);
});
