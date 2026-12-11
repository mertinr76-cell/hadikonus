import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/features/mall/data/mall_models.dart';
import 'package:hadikonus/features/mall/data/mall_repository.dart';
import 'package:hadikonus/l10n/generated/app_localizations.dart';

class MallScreen extends ConsumerWidget {
  const MallScreen({super.key});

  Future<void> _buy(
    BuildContext context,
    WidgetRef ref,
    ShopProduct product,
  ) async {
    final repo = ref.read(mallRepositoryProvider);
    if (repo == null) {
      return;
    }
    final payWith = product.diamondPrice > 0 && product.coinPrice == 0
        ? 'diamond'
        : 'coin';
    try {
      await repo.purchaseProduct(productId: product.id, payWith: payWith);
      if (product.kind == 'bubble' ||
          product.kind == 'frame' ||
          product.kind == 'entrance') {
        await repo.equipCosmetic(product.id);
      }
      refreshEconomy(ref);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).purchaseSuccess)),
        );
      }
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyRpcError(error))));
      }
    }
  }

  Future<void> _buyNoble(
    BuildContext context,
    WidgetRef ref,
    NobleTier tier,
  ) async {
    final repo = ref.read(mallRepositoryProvider);
    if (repo == null) {
      return;
    }
    try {
      await repo.purchaseNoble(tier.code);
      refreshEconomy(ref);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).nobleSuccess)),
        );
      }
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyRpcError(error))));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final products = ref.watch(productsProvider);
    final nobles = ref.watch(nobleTiersProvider);
    final inventory = ref.watch(myInventoryProvider);
    final owned = {
      for (final item in inventory.value ?? const <InventoryItem>[])
        item.productId,
    };

    return Scaffold(
      appBar: AppBar(title: Text(l10n.mallTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(l10n.mallProducts, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          ...products.when(
            data: (items) => items.map((product) {
              final has = owned.contains(product.id) || product.isFree;
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  title: Text(product.nameTr),
                  subtitle: Text(
                    '${_kindLabel(l10n, product.kind)} · '
                    '${product.isFree ? l10n.freeLabel : '${product.coinPrice} ${l10n.coinsLabel}'}',
                  ),
                  trailing: FilledButton(
                    onPressed: has
                        ? null
                        : () => unawaited(_buy(context, ref, product)),
                    child: Text(has ? l10n.ownedLabel : l10n.buyAction),
                  ),
                ),
              );
            }),
            loading: () => [const Center(child: CircularProgressIndicator())],
            error: (error, _) => [Text(friendlyRpcError(error))],
          ),
          const SizedBox(height: 20),
          Text(l10n.nobleTitle, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          ...nobles.when(
            data: (items) => items.map((tier) {
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  title: Text(tier.nameTr),
                  subtitle: Text(
                    '${tier.coinPrice} ${l10n.coinsLabel} · ${tier.durationDays} ${l10n.daysLabel}'
                    '${tier.seeVisitors ? ' · ${l10n.seeVisitorsPerk}' : ''}',
                  ),
                  trailing: FilledButton(
                    onPressed: () => unawaited(_buyNoble(context, ref, tier)),
                    child: Text(l10n.buyAction),
                  ),
                ),
              );
            }),
            loading: () => [const SizedBox.shrink()],
            error: (error, _) => [Text(friendlyRpcError(error))],
          ),
        ],
      ),
    );
  }

  String _kindLabel(AppLocalizations l10n, String kind) {
    return switch (kind) {
      'bubble' => l10n.kindBubble,
      'frame' => l10n.kindFrame,
      'entrance' => l10n.kindEntrance,
      'room_theme' => l10n.kindTheme,
      'lucky_id' => l10n.kindLuckyId,
      _ => kind,
    };
  }
}
