import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/features/mall/data/mall_models.dart';
import 'package:hadikonus/features/mall/data/mall_repository.dart';
import 'package:hadikonus/features/profile/data/profile_repository.dart';
import 'package:hadikonus/features/profile/presentation/widgets/user_id_badges.dart';
import 'package:hadikonus/l10n/generated/app_localizations.dart';

/// Marketten özel ID — katalog + özel metin (varsayılan 100M jeton).
class SpecialIdScreen extends ConsumerStatefulWidget {
  const SpecialIdScreen({super.key});

  @override
  ConsumerState<SpecialIdScreen> createState() => _SpecialIdScreenState();
}

class _SpecialIdScreenState extends ConsumerState<SpecialIdScreen> {
  final _custom = TextEditingController();
  var _busy = false;

  @override
  void dispose() {
    _custom.dispose();
    super.dispose();
  }

  Future<void> _buyCatalog(ShopProduct product) async {
    final repo = ref.read(mallRepositoryProvider);
    if (repo == null) {
      return;
    }
    setState(() => _busy = true);
    try {
      await repo.purchaseProduct(productId: product.id, payWith: 'coin');
      refreshEconomy(ref);
      ref.invalidate(myProfileProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).purchaseSuccess)),
        );
      }
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyRpcError(error))),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _buyCustom() async {
    final repo = ref.read(mallRepositoryProvider);
    final id = _custom.text.trim();
    if (repo == null || id.isEmpty) {
      return;
    }
    setState(() => _busy = true);
    try {
      await repo.purchaseCustomLuckyId(id);
      refreshEconomy(ref);
      ref.invalidate(myProfileProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).specialIdBought)),
        );
      }
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyRpcError(error))),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final products = ref.watch(productsProvider);
    final profile = ref.watch(myProfileProvider);
    final wallet = ref.watch(myWalletProvider);
    final luckyProducts = (products.value ?? const <ShopProduct>[])
        .where((p) => p.kind == 'lucky_id')
        .toList();

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text(l10n.specialIdTitle),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.specialIdCurrent,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                UserIdBadges(
                  publicId: profile.value?.publicId ?? 0,
                  luckyId: profile.value?.luckyId,
                ),
                const SizedBox(height: 8),
                Text(
                  '${l10n.coinsLabel}: ${wallet.value?.coins ?? 0}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.specialIdHelp,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.specialIdCatalog,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
          ),
          const SizedBox(height: 8),
          ...luckyProducts.map((product) {
            final owned = profile.value?.luckyId != null &&
                profile.value!.luckyId!.toLowerCase() ==
                    (product.luckyId ?? '').toLowerCase();
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.teal.withValues(alpha: 0.2),
                  child: Text(
                    product.luckyId ?? 'ID',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: AppColors.tealDeep,
                    ),
                  ),
                ),
                title: Text(
                  product.nameTr,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  '${product.coinPrice} ${l10n.coinsLabel}',
                ),
                trailing: FilledButton(
                  onPressed: (_busy || owned)
                      ? null
                      : () => unawaited(_buyCatalog(product)),
                  child: Text(owned ? l10n.ownedLabel : l10n.buyAction),
                ),
              ),
            );
          }),
          const SizedBox(height: 16),
          Text(
            l10n.specialIdCustomTitle,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.specialIdCustomHelp,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _custom,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              labelText: l10n.specialIdCustomHint,
              hintText: 'KING',
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _busy ? null : () => unawaited(_buyCustom()),
            child: Text(
              _busy ? l10n.pleaseWait : l10n.specialIdBuyCustom,
            ),
          ),
        ],
      ),
    );
  }
}
