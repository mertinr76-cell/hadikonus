import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:hadikonus/core/supabase/supabase_providers.dart';
import 'package:hadikonus/core/theme/theme_mode_controller.dart';
import 'package:hadikonus/features/auth/presentation/auth_controller.dart';
import 'package:hadikonus/features/mall/data/svip_models.dart';
import 'package:hadikonus/features/profile/data/profile_repository.dart';

class SvipStatus {
  const SvipStatus({required this.points, required this.level});

  final int points;
  final int level;

  String get badge => level <= 0 ? 'SVIP' : 'SVIP$level';
}

class SvipRepository {
  SvipRepository(this._client, this._prefs, this._userId);

  final SupabaseClient? _client;
  final SharedPreferences _prefs;
  final String? _userId;

  String get _key => 'hadikonus.svip_points.${_userId ?? 'anon'}';

  Future<SvipStatus> fetch() async {
    final local = _prefs.getInt(_key) ?? 0;
    // Sunucu kolonu varsa onu tercih et.
    final client = _client;
    final userId = _userId;
    if (client != null && userId != null) {
      try {
        final row = await client
            .from('profiles')
            .select('svip_points, svip_level')
            .eq('id', userId)
            .maybeSingle();
        if (row != null && row['svip_points'] != null) {
          final points = (row['svip_points'] as num).toInt();
          final level = (row['svip_level'] as num?)?.toInt() ??
              svipLevelForPoints(points);
          await _prefs.setInt(_key, points);
          return SvipStatus(points: points, level: level);
        }
      } on Object {
        // Kolon yoksa yerel puanla devam.
      }
    }
    return SvipStatus(points: local, level: svipLevelForPoints(local));
  }

  Future<void> syncLocal(int points) async {
    await _prefs.setInt(_key, points.clamp(0, 1 << 62));
  }

  /// Çekim / paket yüklemesi — puan ekler, seviye günceller.
  Future<SvipStatus> recordRecharge(int points) async {
    if (points <= 0) {
      return fetch();
    }
    final client = _client;
    if (client != null && _userId != null) {
      try {
        final result = await client.rpc(
          'record_svip_recharge',
          params: {'p_points': points},
        );
        if (result is Map) {
          final p = (result['svip_points'] as num?)?.toInt() ?? points;
          final l = (result['svip_level'] as num?)?.toInt() ??
              svipLevelForPoints(p);
          await _prefs.setInt(_key, p);
          return SvipStatus(points: p, level: l);
        }
      } on Object {
        // RPC yoksa yerel biriktir.
      }
    }
    final next = (_prefs.getInt(_key) ?? 0) + points;
    await _prefs.setInt(_key, next);
    return SvipStatus(points: next, level: svipLevelForPoints(next));
  }
}

final svipRepositoryProvider = Provider<SvipRepository>((ref) {
  final user = ref.watch(authUserProvider);
  final client = ref.watch(supabaseClientProvider);
  final prefs = ref.watch(sharedPreferencesProvider);
  return SvipRepository(client, prefs, user?.id);
});

final mySvipProvider = FutureProvider<SvipStatus>((ref) async {
  return ref.watch(svipRepositoryProvider).fetch();
});

void refreshSvip(WidgetRef ref) {
  ref.invalidate(mySvipProvider);
  ref.invalidate(myProfileProvider);
}
