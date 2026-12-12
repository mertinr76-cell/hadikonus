import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:hadikonus/core/supabase/supabase_providers.dart';
import 'package:hadikonus/core/theme/theme_mode_controller.dart';
import 'package:hadikonus/features/auth/presentation/auth_controller.dart';
import 'package:hadikonus/features/profile/data/gender.dart';
import 'package:hadikonus/features/profile/data/profile_card_models.dart';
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

  Future<ProfileCardData?> fetchProfileCard(String userId) async {
    try {
      final result = await _client.rpc(
        'get_profile_card',
        params: {'p_user_id': userId},
      );
      if (result != null) {
        return ProfileCardData.fromJson(
          Map<String, dynamic>.from(result as Map),
        );
      }
    } on Object {
      // RPC kırık/eksik migration — profil satırından hesapla.
    }
    return _profileCardFromRow(userId);
  }

  /// `get_profile_card` yoksa wealth/charm/activity XP'den rozet üret.
  Future<ProfileCardData?> _profileCardFromRow(String userId) async {
    Map<String, dynamic>? row;
    try {
      row = await _client
          .from('profiles')
          .select(
            'id, public_id, username, display_name, avatar_url, bio, level, xp, '
            'wealth_xp, charm_xp, activity_xp, lucky_id, country_code, '
            'svip_level, gender',
          )
          .eq('id', userId)
          .maybeSingle();
    } on Object {
      row = await _client
          .from('profiles')
          .select(
            'id, public_id, username, display_name, avatar_url, bio, level, xp, '
            'wealth_xp, charm_xp, activity_xp, lucky_id',
          )
          .eq('id', userId)
          .maybeSingle();
    }
    if (row == null) {
      return null;
    }
    return ProfileCardData.fromProfileRow(row);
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
    String? gender,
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
    if (gender != null) {
      payload['gender'] = gender;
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
    String? mimeType,
  }) {
    return _uploadPublic(
      bucket: 'avatars',
      userId: userId,
      bytes: bytes,
      ext: ext,
      mimeType: mimeType,
      prefix: 'avatar',
    );
  }

  Future<String> uploadCover({
    required String userId,
    required Uint8List bytes,
    required String ext,
    String? mimeType,
  }) {
    return _uploadPublic(
      bucket: 'covers',
      userId: userId,
      bytes: bytes,
      ext: ext,
      mimeType: mimeType,
      prefix: 'cover',
    );
  }

  Future<String> _uploadPublic({
    required String bucket,
    required String userId,
    required Uint8List bytes,
    required String ext,
    required String prefix,
    String? mimeType,
  }) async {
    final session = _client.auth.currentSession;
    if (session == null) {
      throw StateError('Oturum yok. Tekrar giriş yap.');
    }
    final cleanExt = _normalizeExt(ext, mimeType);
    final path =
        '$userId/$prefix-${DateTime.now().millisecondsSinceEpoch}.$cleanExt';
    final contentType = _contentType(cleanExt, mimeType);
    try {
      await _client.storage.from(bucket).uploadBinary(
        path,
        bytes,
        fileOptions: FileOptions(
          upsert: true,
          contentType: contentType,
        ),
      );
    } on StorageException catch (error) {
      throw StateError(_friendlyStorage(error));
    }
    final publicUrl = _client.storage.from(bucket).getPublicUrl(path);
    // Cache bust so UI refreshes immediately.
    return '$publicUrl?v=${DateTime.now().millisecondsSinceEpoch}';
  }

  static String _normalizeExt(String ext, String? mimeType) {
    var clean = ext.replaceAll('.', '').toLowerCase().trim();
    if (clean.isEmpty || clean.length > 5 || clean.contains(' ')) {
      clean = _extFromMime(mimeType) ?? 'jpg';
    }
    if (clean == 'jpeg') {
      return 'jpg';
    }
    if (clean == 'heic' || clean == 'heif') {
      return 'jpg';
    }
    return clean;
  }

  static String? _extFromMime(String? mime) {
    switch (mime?.toLowerCase()) {
      case 'image/jpeg':
      case 'image/jpg':
        return 'jpg';
      case 'image/png':
        return 'png';
      case 'image/webp':
        return 'webp';
      case 'image/gif':
        return 'gif';
      default:
        return null;
    }
  }

  static String _contentType(String ext, String? mimeType) {
    if (mimeType != null &&
        mimeType.startsWith('image/') &&
        mimeType != 'image/jpg') {
      return mimeType;
    }
    switch (ext) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      case 'jpg':
      case 'jpeg':
      default:
        return 'image/jpeg';
    }
  }

  static String _friendlyStorage(StorageException error) {
    final msg = error.message.toLowerCase();
    if (msg.contains('row-level security') || msg.contains('policy')) {
      return 'Fotoğraf yükleme izni yok. Çıkış yapıp tekrar giriş dene.';
    }
    if (msg.contains('bucket') && msg.contains('not found')) {
      return 'Depolama kovası eksik. Yöneticiye bildir.';
    }
    if (msg.contains('payload') || msg.contains('too large')) {
      return 'Dosya çok büyük. Daha küçük bir fotoğraf dene.';
    }
    return 'Yükleme başarısız: ${error.message}';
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

final profileCardProvider =
    FutureProvider.family<ProfileCardData?, String>((ref, userId) async {
  final repo = ref.watch(profileRepositoryProvider);
  if (repo == null) {
    return null;
  }
  return repo.fetchProfileCard(userId);
});

final myProfileCardProvider = FutureProvider<ProfileCardData?>((ref) async {
  final user = ref.watch(authUserProvider);
  if (user == null) {
    return null;
  }
  return ref.watch(profileCardProvider(user.id).future);
});

final myWalletProvider = FutureProvider<WalletBalances?>((ref) async {
  final user = ref.watch(authUserProvider);
  final repo = ref.watch(profileRepositoryProvider);
  if (user == null || repo == null) {
    return null;
  }
  return repo.fetchWallet(user.id);
});

/// Profil DB + yerel prefs birleşik cinsiyet.
final myGenderProvider = FutureProvider<String>((ref) async {
  final user = ref.watch(authUserProvider);
  if (user == null) {
    return ProfileGender.unspecified;
  }
  final profile = await ref.watch(myProfileProvider.future);
  final fromDb = ProfileGender.normalize(profile?.gender);
  if (fromDb != ProfileGender.unspecified) {
    return fromDb;
  }
  final prefs = ref.watch(sharedPreferencesProvider);
  return ProfileGender.normalize(
    prefs.getString('profile_gender_${user.id}'),
  );
});

Future<void> persistMyGender(WidgetRef ref, String gender) async {
  final user = ref.read(authUserProvider);
  if (user == null) {
    return;
  }
  final normalized = ProfileGender.normalize(gender);
  final prefs = ref.read(sharedPreferencesProvider);
  await prefs.setString('profile_gender_${user.id}', normalized);
  final profile = ref.read(myProfileProvider).value;
  final repo = ref.read(profileRepositoryProvider);
  if (repo != null && profile != null) {
    try {
      await repo.updateProfile(
        userId: user.id,
        displayName: profile.displayName,
        username: profile.username,
        bio: profile.bio,
        avatarUrl: profile.avatarUrl,
        coverUrl: profile.coverUrl,
        gender: normalized,
      );
    } on Object {
      // Kolon yoksa yerel yeterli.
    }
  }
  ref.invalidate(myProfileProvider);
  ref.invalidate(myGenderProvider);
}
