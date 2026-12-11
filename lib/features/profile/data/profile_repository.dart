import 'dart:typed_data';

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
    String? avatarUrl,
    String? coverUrl,
  }) async {
    final payload = <String, dynamic>{
      'display_name': displayName.trim(),
      'username': username == null || username.trim().isEmpty
          ? null
          : username.trim(),
      'bio': bio?.trim() ?? '',
    };
    if (avatarUrl != null) {
      payload['avatar_url'] = avatarUrl;
    }
    if (coverUrl != null) {
      payload['cover_url'] = coverUrl;
    }
    final row = await _client
        .from('profiles')
        .update(payload)
        .eq('id', userId)
        .select()
        .single();
    return UserProfile.fromJson(row);
  }

  Future<String> uploadAvatar({
    required String userId,
    required Uint8List bytes,
    required String ext,
  }) {
    return _uploadPublic(
      bucket: 'avatars',
      userId: userId,
      bytes: bytes,
      ext: ext,
      prefix: 'avatar',
    );
  }

  Future<String> uploadCover({
    required String userId,
    required Uint8List bytes,
    required String ext,
  }) {
    return _uploadPublic(
      bucket: 'covers',
      userId: userId,
      bytes: bytes,
      ext: ext,
      prefix: 'cover',
    );
  }

  Future<String> _uploadPublic({
    required String bucket,
    required String userId,
    required Uint8List bytes,
    required String ext,
    required String prefix,
  }) async {
    final cleanExt = ext.replaceAll('.', '').toLowerCase();
    final path =
        '$userId/$prefix-${DateTime.now().millisecondsSinceEpoch}.$cleanExt';
    await _client.storage.from(bucket).uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(
        upsert: true,
        contentType: 'image/$cleanExt',
      ),
    );
    return _client.storage.from(bucket).getPublicUrl(path);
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
