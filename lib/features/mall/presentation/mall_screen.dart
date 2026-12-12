import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/routing/routes.dart';
import 'package:hadikonus/core/theme/app_surfaces.dart';
import 'package:hadikonus/features/mall/data/mall_models.dart';
import 'package:hadikonus/features/mall/data/mall_repository.dart';
import 'package:hadikonus/features/mall/presentation/widgets/cosmetic_art.dart';
import 'package:hadikonus/features/profile/data/profile_repository.dart';
import 'package:hadikonus/l10n/generated/app_localizations.dart';

/// Öğe Dükkanı — kayıtta gösterilen yeşil üst + sekme + 3’lü grid + alt bar.
class MallScreen extends ConsumerStatefulWidget {
  const MallScreen({super.key});

  @override
  ConsumerState<MallScreen> createState() => _MallScreenState();
}

class _MallScreenState extends ConsumerState<MallScreen> {
  static const _tabs = <(String, String)>[
    ('frame', 'Çerçeve'),
    ('entrance', 'Araç'),
    ('bubble', 'Sohbet efekti'),
    ('room_theme', 'Tema'),
  ];

  var _tab = 0;
  ShopProduct? _selected;
  var _busy = false;

  List<ShopProduct> _forTab(List<ShopProduct> all) {
    final kind = _tabs[_tab].$1;
    return all.where((p) => p.kind == kind).toList();
  }

  /// Katalog inceyse görsel vitrin kartları (satın alınamaz, sadece düzen).
  List<_VitrineTile> _vitrine(List<ShopProduct> real) {
    final tiles = <_VitrineTile>[
      for (final p in real) _VitrineTile.product(p),
    ];
    if (tiles.length >= 6) {
      return tiles;
    }
    final kind = _tabs[_tab].$1;
    const extras = <(String, String, int)>[
      ('neon', 'Neon Aura', 1000),
      ('ates', 'Ateş Halkası', 2000),
      ('cicek', 'Çiçek Çelenk', 1500),
      ('buz', 'Buz Kristal', 1200),
      ('kalp', 'Kalp Kanat', 2888),
      ('gok', 'Gökkuşağı', 1288),
    ];
    for (final e in extras) {
      if (tiles.length >= 9) {
        break;
      }
      tiles.add(
        _VitrineTile.preview(
          kind: kind,
          code: 'preview_${kind}_${e.$1}',
          name: e.$2,
          price: e.$3,
        ),
      );
    }
    return tiles;
  }

  Future<void> _buy(ShopProduct product) async {
    final repo = ref.read(mallRepositoryProvider);
    if (repo == null || _busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      final payWith = product.diamondPrice > 0 && product.coinPrice == 0
          ? 'diamond'
          : 'coin';
      await repo.purchaseProduct(productId: product.id, payWith: payWith);
      if (product.kind == 'bubble' ||
          product.kind == 'frame' ||
          product.kind == 'entrance') {
        await repo.equipCosmetic(product.id);
      }
      refreshEconomy(ref);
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

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productsProvider);
    final inventory = ref.watch(myInventoryProvider);
    final profile = ref.watch(myProfileProvider);
    final wallet = ref.watch(myWalletProvider);
    final owned = {
      for (final item in inventory.value ?? const <InventoryItem>[])
        item.productId,
    };
    final all = products.value ?? const <ShopProduct>[];
    final list = _forTab(all);
    final tiles = _vitrine(list);
    final selected = _selected != null && list.any((p) => p.id == _selected!.id)
        ? list.firstWhere((p) => p.id == _selected!.id)
        : (list.isEmpty ? null : list.first);
    final has = selected != null &&
        (owned.contains(selected.id) || selected.isFree);

    final s = AppSurfaces.of(context);
    return Scaffold(
      backgroundColor: s.page,
      body: Column(
        children: [
          _ShopHeader(
            avatarUrl: profile.value?.avatarUrl,
            displayName: profile.value?.displayName ?? '?',
            onBack: () => context.pop(),
            onBagTap: () => context.push(AppRoutes.bag),
            preview: selected,
          ),
          ColoredBox(
            color: s.card,
            child: SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: _tabs.length,
                separatorBuilder: (_, _) => const SizedBox(width: 18),
                itemBuilder: (context, i) {
                  final selectedTab = i == _tab;
                  return GestureDetector(
                    onTap: () => setState(() {
                      _tab = i;
                      _selected = null;
                    }),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          _tabs[i].$2,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: selectedTab
                                ? const Color(0xFF26A69A)
                                : s.muted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          width: 28,
                          height: 3,
                          decoration: BoxDecoration(
                            color: selectedTab
                                ? const Color(0xFF26A69A)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
          Divider(height: 1, color: s.divider),
          Expanded(
            child: products.isLoading
                ? const Center(child: CircularProgressIndicator())
                : tiles.isEmpty
                    ? Center(
                        child: Text(
                          'Bu kategoride ürün yok',
                          style: TextStyle(color: s.muted),
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 0.78,
                        ),
                        itemCount: tiles.length,
                        itemBuilder: (context, index) {
                          final tile = tiles[index];
                          final p = tile.product;
                          final isSel = p != null && selected?.id == p.id;
                          final ownedItem = p != null &&
                              (owned.contains(p.id) || p.isFree);
                          return GestureDetector(
                            onTap: p == null
                                ? () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Vitrin örneği — yakında satışta',
                                        ),
                                      ),
                                    );
                                  }
                                : () => setState(() => _selected = p),
                            child: Container(
                              decoration: BoxDecoration(
                                color: s.panel,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isSel
                                      ? const Color(0xFF26A69A)
                                      : Colors.transparent,
                                  width: 1.6,
                                ),
                              ),
                              padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
                              child: Column(
                                children: [
                                  Expanded(
                                    child: CosmeticArt(
                                      kind: tile.kind,
                                      assetKey: tile.assetKey,
                                      label: tile.name,
                                      size: 78,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    tile.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: s.ink,
                                    ),
                                  ),
                                  Text(
                                    ownedItem
                                        ? 'Sende'
                                        : p == null
                                            ? 'Yakında'
                                            : p.isFree
                                                ? 'Ücretsiz'
                                                : '${p.coinPrice}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: ownedItem
                                          ? s.muted
                                          : const Color(0xFFB8860B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              decoration: BoxDecoration(
                color: s.card,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: s.isDark ? 0.35 : 0.06),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    selected == null
                        ? 'Ürün seç'
                        : has
                            ? 'Sende var · ${wallet.value?.coins ?? 0} altın'
                            : '${selected.coinPrice} altın /7 gün · bakiye ${wallet.value?.coins ?? 0}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: s.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Hediye etme yakında'),
                              ),
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF00897B),
                            side: const BorderSide(color: Color(0xFF26A69A)),
                            minimumSize: const Size.fromHeight(42),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                          child: const Text('Hediye et'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: (selected == null || has || _busy)
                              ? null
                              : () => unawaited(_buy(selected)),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF26A69A),
                            minimumSize: const Size.fromHeight(42),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                          child: Text(_busy ? '…' : 'Satın al'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VitrineTile {
  const _VitrineTile._({
    required this.kind,
    required this.assetKey,
    required this.name,
    this.product,
    this.previewPrice,
  });

  factory _VitrineTile.product(ShopProduct p) => _VitrineTile._(
        kind: p.kind,
        assetKey: p.assetKey ?? p.code,
        name: p.nameTr,
        product: p,
      );

  factory _VitrineTile.preview({
    required String kind,
    required String code,
    required String name,
    required int price,
  }) =>
      _VitrineTile._(
        kind: kind,
        assetKey: code,
        name: name,
        previewPrice: price,
      );

  final String kind;
  final String assetKey;
  final String name;
  final ShopProduct? product;
  final int? previewPrice;
}

class _ShopHeader extends StatelessWidget {
  const _ShopHeader({
    required this.avatarUrl,
    required this.displayName,
    required this.onBack,
    required this.onBagTap,
    required this.preview,
  });

  final String? avatarUrl;
  final String displayName;
  final VoidCallback onBack;
  final VoidCallback onBagTap;
  final ShopProduct? preview;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        top: MediaQuery.paddingOf(context).top + 4,
        bottom: 16,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF66BB6A), Color(0xFFE8F5E9)],
        ),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 44,
            child: Row(
              children: [
                IconButton(
                  onPressed: onBack,
                  icon: const Icon(Icons.arrow_back_ios_new, size: 18),
                ),
                const Expanded(
                  child: Text(
                    'Öğe Dükkanı',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
                  ),
                ),
                TextButton(
                  onPressed: onBagTap,
                  child: const Text(
                    'Çanta',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF00695C),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Stack(
            alignment: Alignment.center,
            children: [
              if (preview != null)
                CosmeticArt(
                  kind: preview!.kind == 'frame' ? 'frame' : 'frame',
                  assetKey: preview!.assetKey ?? preview!.code,
                  size: 118,
                ),
              Container(
                width: 78,
                height: 78,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 12,
                    ),
                  ],
                  image: avatarUrl != null && avatarUrl!.isNotEmpty
                      ? DecorationImage(
                          image: NetworkImage(avatarUrl!),
                          fit: BoxFit.cover,
                        )
                      : null,
                  color: Colors.white,
                ),
                child: avatarUrl == null || avatarUrl!.isEmpty
                    ? Center(
                        child: Text(
                          displayName.isEmpty
                              ? '?'
                              : displayName.substring(0, 1).toUpperCase(),
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 28,
                          ),
                        ),
                      )
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
