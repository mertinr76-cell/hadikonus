import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:hadikonus/core/supabase/supabase_providers.dart';
import 'package:hadikonus/features/auth/presentation/auth_controller.dart';
import 'package:hadikonus/features/mall/data/mall_models.dart';
import 'package:hadikonus/features/mall/data/svip_repository.dart';
import 'package:hadikonus/features/profile/data/profile_repository.dart';

class MallRepository {
  MallRepository(this._client);

  final SupabaseClient _client;

  Future<List<ShopProduct>> fetchProducts() async {
    final rows = await _client
        .from('products')
        .select()
        .eq('is_active', true)
        .order('sort_order');
    return rows.map(ShopProduct.fromJson).toList();
  }

  Future<List<NobleTier>> fetchNobleTiers() async {
    final rows = await _client
        .from('noble_tiers')
        .select()
        .eq('is_active', true)
        .order('rank');
    return rows.map(NobleTier.fromJson).toList();
  }

  Future<List<InventoryItem>> fetchInventory(String userId) async {
    final rows = await _client
        .from('user_inventory')
        .select('product_id, source')
        .eq('user_id', userId);
    return rows.map(InventoryItem.fromJson).toList();
  }

  Future<void> purchaseProduct({
    required String productId,
    required String payWith,
  }) {
    return _client.rpc(
      'purchase_product',
      params: {'p_product_id': productId, 'p_pay_with': payWith},
    );
  }

  Future<void> equipCosmetic(String productId) {
    return _client.rpc(
      'equip_cosmetic',
      params: {'p_product_id': productId},
    );
  }

  Future<void> purchaseNoble(String tierCode) {
    return _client.rpc(
      'purchase_noble',
      params: {'p_tier_code': tierCode},
    );
  }

  Future<void> purchaseCustomLuckyId(String luckyId) {
    return _client.rpc(
      'purchase_custom_lucky_id',
      params: {'p_lucky_id': luckyId},
    );
  }

  Future<int> claimDailyReward() async {
    final result = await _client.rpc('claim_daily_reward');
    if (result is int) {
      return result;
    }
    if (result is num) {
      return result.toInt();
    }
    return int.parse('$result');
  }

  Future<List<({int day, int coins})>> fetchDailyRewardSchedule() async {
    final rows = await _client
        .from('daily_rewards')
        .select('day_number, coin_amount')
        .order('day_number');
    return [
      for (final row in rows)
        (
          day: row['day_number'] as int,
          coins: row['coin_amount'] as int,
        ),
    ];
  }

  /// Bugün alındı mı + sıradaki gün numarası (1–7).
  Future<({bool claimedToday, int streakDay})> fetchDailyRewardStatus(
    String userId,
  ) async {
    // TR (UTC+3) takvim günü — sunucudaki istanbul_today ile uyumlu.
    final nowTr = DateTime.now().toUtc().add(const Duration(hours: 3));
    final todayIso =
        '${nowTr.year.toString().padLeft(4, '0')}-'
        '${nowTr.month.toString().padLeft(2, '0')}-'
        '${nowTr.day.toString().padLeft(2, '0')}';
    final yesterday = nowTr.subtract(const Duration(days: 1));
    final yesterdayIso =
        '${yesterday.year.toString().padLeft(4, '0')}-'
        '${yesterday.month.toString().padLeft(2, '0')}-'
        '${yesterday.day.toString().padLeft(2, '0')}';

    final todayRow = await _client
        .from('daily_checkins')
        .select('day_number')
        .eq('user_id', userId)
        .eq('claimed_on', todayIso)
        .maybeSingle();
    if (todayRow != null) {
      return (
        claimedToday: true,
        streakDay: todayRow['day_number'] as int,
      );
    }

    final yRow = await _client
        .from('daily_checkins')
        .select('day_number')
        .eq('user_id', userId)
        .eq('claimed_on', yesterdayIso)
        .maybeSingle();
    if (yRow != null) {
      final last = yRow['day_number'] as int;
      return (claimedToday: false, streakDay: (last % 7) + 1);
    }
    return (claimedToday: false, streakDay: 1);
  }

  Future<int> convertDiamonds(int amount) async {
    final result = await _client.rpc(
      'convert_diamonds',
      params: {'p_diamond_amount': amount},
    );
    if (result is int) {
      return result;
    }
    if (result is num) {
      return result.toInt();
    }
    return int.parse('$result');
  }

  /// Demo/test çekim: altın ekler + SVIP puanını yükseltir.
  Future<({int coins, int svipPoints, int svipLevel})> simulateGoldRecharge(
    int coins,
  ) async {
    final result = await _client.rpc(
      'simulate_gold_recharge',
      params: {'p_coins': coins},
    );
    if (result is Map) {
      return (
        coins: (result['coin_balance'] as num?)?.toInt() ?? coins,
        svipPoints: (result['svip_points'] as num?)?.toInt() ?? coins,
        svipLevel: (result['svip_level'] as num?)?.toInt() ?? 0,
      );
    }
    return (coins: coins, svipPoints: coins, svipLevel: 0);
  }
}

final mallRepositoryProvider = Provider<MallRepository?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) {
    return null;
  }
  return MallRepository(client);
});

final productsProvider = FutureProvider<List<ShopProduct>>((ref) async {
  final repo = ref.watch(mallRepositoryProvider);
  if (repo == null) {
    return const [];
  }
  return repo.fetchProducts();
});

final nobleTiersProvider = FutureProvider<List<NobleTier>>((ref) async {
  final repo = ref.watch(mallRepositoryProvider);
  if (repo == null) {
    return const [];
  }
  return repo.fetchNobleTiers();
});

final myInventoryProvider = FutureProvider<List<InventoryItem>>((ref) async {
  final user = ref.watch(authUserProvider);
  final repo = ref.watch(mallRepositoryProvider);
  if (user == null || repo == null) {
    return const [];
  }
  return repo.fetchInventory(user.id);
});

String friendlyRpcError(Object error) {
  if (error is PostgrestException) {
    final message = error.message;
    if (message.contains('Yetersiz bakiye')) {
      return 'Yetersiz bakiye.';
    }
    if (message.contains('zaten var')) {
      return 'Bu ürün sende zaten var.';
    }
    if (message.contains('zaten alındı')) {
      return 'Bugünün ödülü zaten alındı.';
    }
    if (message.contains('Oturum')) {
      return 'Önce giriş yapmalısın.';
    }
    return message;
  }
  return error.toString();
}

void refreshEconomy(WidgetRef ref) {
  ref.invalidate(myWalletProvider);
  ref.invalidate(myProfileProvider);
  ref.invalidate(myProfileCardProvider);
  ref.invalidate(myInventoryProvider);
  ref.invalidate(mySvipProvider);
}
