import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/features/mall/data/mall_models.dart';
import 'package:hadikonus/features/mall/data/mall_repository.dart';
import 'package:hadikonus/features/profile/data/profile_repository.dart';
import 'package:hadikonus/features/profile/presentation/widgets/user_id_badges.dart';
import 'package:hadikonus/l10n/generated/app_localizations.dart';

/// Marketten özel ID — parıltılı vitrin.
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
      backgroundColor: const Color(0xFF12081A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF12081A),
        foregroundColor: Colors.white,
        title: Text(
          l10n.specialIdTitle,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(
                colors: [Color(0xFF3D1A5C), Color(0xFF1A1030)],
              ),
              border: Border.all(
                color: const Color(0xFFFFD54F).withValues(alpha: 0.4),
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFF2D95).withValues(alpha: 0.25),
                  blurRadius: 18,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.specialIdCurrent,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                UserIdBadges(
                  publicId: profile.value?.publicId ?? 0,
                  luckyId: profile.value?.luckyId,
                  onDark: true,
                ),
                const SizedBox(height: 10),
                Text(
                  '${l10n.coinsLabel}: ${wallet.value?.coins ?? 0}',
                  style: const TextStyle(
                    color: Color(0xFFFFD54F),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            l10n.specialIdCatalog,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 10),
          ...luckyProducts.map((product) {
            final owned = profile.value?.luckyId != null &&
                profile.value!.luckyId!.toLowerCase() ==
                    (product.luckyId ?? '').toLowerCase();
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  colors: owned
                      ? const [Color(0xFF004D40), Color(0xFF1B5E20)]
                      : const [Color(0xFF4A148C), Color(0xFF880E4F)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFFD54F).withValues(alpha: 0.2),
                    blurRadius: 12,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFD54F), Color(0xFFFF6F00)],
                          ),
                        ),
                        child: Text(
                          product.luckyId ?? 'ID',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 13,
                            color: Colors.black,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product.nameTr,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              '${product.coinPrice} ${l10n.coinsLabel}',
                              style: const TextStyle(color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: (_busy || owned)
                        ? null
                        : () => unawaited(_buyCatalog(product)),
                    style: FilledButton.styleFrom(
                      backgroundColor: owned
                          ? Colors.white.withValues(alpha: 0.18)
                          : const Color(0xFFFFD54F),
                      foregroundColor:
                          owned ? Colors.white : Colors.black,
                      disabledBackgroundColor:
                          Colors.white.withValues(alpha: 0.18),
                      disabledForegroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(40),
                    ),
                    child: Text(owned ? l10n.ownedLabel : l10n.buyAction),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 12),
          Text(
            l10n.specialIdCustomTitle,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _custom,
            style: const TextStyle(color: Colors.white),
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              labelText: l10n.specialIdCustomHint,
              labelStyle: const TextStyle(color: Colors.white54),
              hintText: 'KING',
              hintStyle: const TextStyle(color: Colors.white30),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.08),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: _busy ? null : () => unawaited(_buyCustom()),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFFF2D95),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                _busy ? l10n.pleaseWait : l10n.specialIdBuyCustom,
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
