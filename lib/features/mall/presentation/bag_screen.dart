import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_surfaces.dart';
import 'package:hadikonus/features/mall/data/mall_models.dart';
import 'package:hadikonus/features/mall/data/mall_repository.dart';
import 'package:hadikonus/features/mall/presentation/widgets/cosmetic_art.dart';
import 'package:hadikonus/features/profile/data/profile_repository.dart';

/// Çanta — kayıttaki sekme + grid + “Kullanılıyor” rozeti.
class BagScreen extends ConsumerStatefulWidget {
  const BagScreen({super.key});

  @override
  ConsumerState<BagScreen> createState() => _BagScreenState();
}

class _BagScreenState extends ConsumerState<BagScreen> {
  static const _tabs = <(String?, String)>[
    (null, 'Tümü'),
    ('bubble', 'Sohbet efekti'),
    ('frame', 'Çerçeve'),
    ('entrance', 'Araç'),
    ('lucky_id', 'Özel ID'),
  ];

  var _tab = 0;
  ShopProduct? _selected;

  Future<void> _equip(ShopProduct product) async {
    final repo = ref.read(mallRepositoryProvider);
    if (repo == null) {
      return;
    }
    try {
      await repo.equipCosmetic(product.id);
      refreshEconomy(ref);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${product.nameTr} kuşandı')),
        );
      }
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyRpcError(error))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productsProvider);
    final inventory = ref.watch(myInventoryProvider);
    final profile = ref.watch(myProfileProvider);
    final ownedIds = {
      for (final i in inventory.value ?? const <InventoryItem>[]) i.productId,
    };
    final all = products.value ?? const <ShopProduct>[];
    var owned = all.where((p) => ownedIds.contains(p.id)).toList();
    final kind = _tabs[_tab].$1;
    if (kind != null) {
      owned = owned.where((p) => p.kind == kind).toList();
    }
    final active = {
      profile.value?.activeBubbleId,
      profile.value?.activeFrameId,
      profile.value?.activeEntranceId,
    };
    final selected = _selected != null && owned.any((p) => p.id == _selected!.id)
        ? owned.firstWhere((p) => p.id == _selected!.id)
        : (owned.isEmpty ? null : owned.first);
    final equipped = selected != null && active.contains(selected.id);
    final canEquip = selected != null &&
        (selected.kind == 'bubble' ||
            selected.kind == 'frame' ||
            selected.kind == 'entrance');

    final s = AppSurfaces.of(context);
    return Scaffold(
      backgroundColor: s.page,
      appBar: AppBar(
        backgroundColor: s.card,
        foregroundColor: s.ink,
        elevation: 0,
        title: Text(
          'Çanta',
          style: TextStyle(fontWeight: FontWeight.w900, color: s.ink),
        ),
      ),
      body: Column(
        children: [
          ColoredBox(
            color: s.card,
            child: SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: _tabs.length,
                separatorBuilder: (_, _) => const SizedBox(width: 16),
                itemBuilder: (context, i) {
                  final on = i == _tab;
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
                            color: on ? const Color(0xFF26A69A) : s.muted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          width: 26,
                          height: 3,
                          color:
                              on ? const Color(0xFF26A69A) : Colors.transparent,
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
            child: inventory.isLoading || products.isLoading
                ? const Center(child: CircularProgressIndicator())
                : owned.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'Bu sekmede eşya yok.\nÖğe Dükkanı’ndan alabilirsin.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: s.muted),
                          ),
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 1.05,
                        ),
                        itemCount: owned.length,
                        itemBuilder: (context, index) {
                          final p = owned[index];
                          final isOn = active.contains(p.id);
                          final isSel = selected?.id == p.id;
                          return GestureDetector(
                            onTap: () => setState(() => _selected = p),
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
                              child: Stack(
                                children: [
                                  Center(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        CosmeticArt(
                                          kind: p.kind,
                                          assetKey: p.assetKey ?? p.code,
                                          label: p.nameTr,
                                          size: 92,
                                        ),
                                        const SizedBox(height: 6),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                          ),
                                          child: Text(
                                            p.nameTr,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 12,
                                              color: s.ink,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isOn)
                                    Positioned(
                                      left: 0,
                                      top: 0,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFFF7043),
                                          borderRadius: BorderRadius.only(
                                            topLeft: Radius.circular(13),
                                            bottomRight: Radius.circular(10),
                                          ),
                                        ),
                                        child: const Text(
                                          'Kullanılıyor',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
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
                    color: Colors.black
                        .withValues(alpha: s.isDark ? 0.35 : 0.06),
                    blurRadius: 8,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.hourglass_empty,
                        size: 18,
                        color: s.muted,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          selected == null
                              ? 'Eşya seç'
                              : '${selected.nameTr} · süresiz',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: s.muted),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: (!canEquip || equipped)
                        ? null
                        : () => unawaited(_equip(selected)),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF26A69A),
                      disabledBackgroundColor: const Color(0xFFB2DFDB),
                      minimumSize: const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    child: Text(
                      equipped
                          ? 'Kullanılıyor'
                          : canEquip
                              ? 'Kuşan'
                              : 'Sahip',
                    ),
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
