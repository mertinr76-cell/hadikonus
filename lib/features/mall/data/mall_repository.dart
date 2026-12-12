import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:hadikonus/core/supabase/supabase_providers.dart';
import 'package:hadikonus/features/auth/presentation/auth_controller.dart';
import 'package:hadikonus/features/mall/data/mall_models.dart';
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
  ref.invalidate(myInventoryProvider);
}
