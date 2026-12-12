import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/features/mall/data/mall_models.dart';
import 'package:hadikonus/features/mall/data/mall_repository.dart';
import 'package:hadikonus/features/profile/data/profile_repository.dart';

/// Çanta: sahip olunan kozmetikler + kuşan.
class BagScreen extends ConsumerWidget {
  const BagScreen({super.key});

  IconData _iconFor(String kind) {
    switch (kind) {
      case 'bubble':
        return Icons.chat_bubble;
      case 'frame':
        return Icons.crop_square;
      case 'entrance':
        return Icons.auto_awesome;
      case 'lucky_id':
        return Icons.badge;
      default:
        return Icons.inventory_2;
    }
  }

  String _kindLabel(String kind) {
    switch (kind) {
      case 'bubble':
        return 'Sohbet balonu';
      case 'frame':
        return 'Çerçeve';
      case 'entrance':
        return 'Giriş efekti';
      case 'lucky_id':
        return 'Özel ID';
      default:
        return kind;
    }
  }

  Future<void> _equip(
    BuildContext context,
    WidgetRef ref,
    ShopProduct product,
  ) async {
    final repo = ref.read(mallRepositoryProvider);
    if (repo == null) {
      return;
    }
    try {
      await repo.equipCosmetic(product.id);
      refreshEconomy(ref);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${product.nameTr} kuşandı')),
        );
      }
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyRpcError(error))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(productsProvider);
    final inventory = ref.watch(myInventoryProvider);
    final profile = ref.watch(myProfileProvider);
    final ownedIds = {
      for (final i in inventory.value ?? const <InventoryItem>[]) i.productId,
    };
    final all = products.value ?? const <ShopProduct>[];
    final owned = all.where((p) => ownedIds.contains(p.id)).toList();
    final active = {
      profile.value?.activeBubbleId,
      profile.value?.activeFrameId,
      profile.value?.activeEntranceId,
    };

    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F8),
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text(
          'Çanta',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: inventory.isLoading || products.isLoading
          ? const Center(child: CircularProgressIndicator())
          : owned.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Çantan boş.\nDükkândan sohbet balonu, çerçeve veya giriş efekti al.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                  itemCount: owned.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final p = owned[index];
                    final equipped = active.contains(p.id);
                    final canEquip = p.kind == 'bubble' ||
                        p.kind == 'frame' ||
                        p.kind == 'entrance';
                    return Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: equipped
                            ? Border.all(
                                color: AppColors.coral.withValues(alpha: 0.7),
                                width: 1.4,
                              )
                            : null,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        leading: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            gradient: LinearGradient(
                              colors: [
                                AppColors.coral.withValues(alpha: 0.85),
                                const Color(0xFFFFD54F),
                              ],
                            ),
                          ),
                          child: Icon(_iconFor(p.kind), color: Colors.white),
                        ),
                        title: Text(
                          p.nameTr,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(_kindLabel(p.kind)),
                        trailing: canEquip
                            ? FilledButton(
                                onPressed: equipped
                                    ? null
                                    : () => unawaited(_equip(context, ref, p)),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.coral,
                                ),
                                child: Text(equipped ? 'Kuşanlı' : 'Kuşan'),
                              )
                            : const Text(
                                'Sahip',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Colors.black45,
                                ),
                              ),
                      ),
                    );
                  },
                ),
    );
  }
}
