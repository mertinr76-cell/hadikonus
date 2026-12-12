import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/features/mall/data/mall_models.dart';
import 'package:hadikonus/features/mall/data/mall_repository.dart';
import 'package:hadikonus/features/profile/data/profile_repository.dart';
import 'package:hadikonus/l10n/generated/app_localizations.dart';

/// Özel ID Merkezi — kayıt: siyah-altın, L sekmeleri, Rakam/Harf, 2’li grid.
class SpecialIdScreen extends ConsumerStatefulWidget {
  const SpecialIdScreen({super.key});

  @override
  ConsumerState<SpecialIdScreen> createState() => _SpecialIdScreenState();
}

class _SpecialIdScreenState extends ConsumerState<SpecialIdScreen> {
  final _search = TextEditingController();
  var _busy = false;
  var _level = 0; // L1..
  var _letterMode = false; // false=Rakam, true=Harf
  ShopProduct? _selected;

  @override
  void dispose() {
    _search.dispose();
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
    final id = _search.text.trim();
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

  List<ShopProduct> _filter(List<ShopProduct> lucky) {
    final q = _search.text.trim().toLowerCase();
    return lucky.where((p) {
      final id = (p.luckyId ?? '').trim();
      if (id.isEmpty) {
        return false;
      }
      final isLetter = RegExp(r'[A-Za-z]').hasMatch(id);
      if (_letterMode != isLetter) {
        return false;
      }
      if (q.isNotEmpty && !id.toLowerCase().contains(q) && !p.nameTr.toLowerCase().contains(q)) {
        return false;
      }
      // level bands by price rough tiers
      final band = p.coinPrice < 1000
          ? 0
          : p.coinPrice < 100000
              ? 1
              : p.coinPrice < 5000000
                  ? 2
                  : p.coinPrice < 50000000
                      ? 3
                      : 4;
      return band == _level || (_level == 0 && band <= 1);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final products = ref.watch(productsProvider);
    final profile = ref.watch(myProfileProvider);
    final wallet = ref.watch(myWalletProvider);
    final lucky = (products.value ?? const <ShopProduct>[])
        .where((p) => p.kind == 'lucky_id')
        .toList();
    final list = _filter(lucky);
    final showcase = <(String, int)>[
      ('42458888', 8888),
      ('35089999', 9999),
      ('80109999', 12000),
      ('38869999', 15000),
      ('78691111', 18000),
      ('40454444', 22000),
      ('KING', 100000),
      ('VIP777', 250000),
    ];
    final selected = _selected != null && list.any((p) => p.id == _selected!.id)
        ? list.firstWhere((p) => p.id == _selected!.id)
        : (list.isEmpty ? null : list.first);
    final coins = wallet.value?.coins ?? 0;
    final need = 500; // soft progress flavor
    final progress = (coins / (coins + need)).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0C),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: const Color(0xFFFFD54F),
        title: const Text(
          'Özel ID Merkezi',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        mini: true,
        backgroundColor: const Color(0xFFFFD54F),
        foregroundColor: Colors.black,
        onPressed: () => setState(() {}),
        child: const Icon(Icons.refresh),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: const LinearGradient(
                  colors: [Color(0xFF2A2114), Color(0xFF15120C)],
                ),
                border: Border.all(
                  color: const Color(0xFFFFD54F).withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Mevcut ID',
                              style: TextStyle(
                                color: Colors.white54,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              profile.value?.luckyId ??
                                  'ID:${profile.value?.publicId ?? 0}',
                              style: const TextStyle(
                                color: Color(0xFFFFD54F),
                                fontWeight: FontWeight.w900,
                                fontSize: 18,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text(
                            'Mevcut seviye',
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            'L$_level',
                            style: const TextStyle(
                              color: Color(0xFFFFD54F),
                              fontWeight: FontWeight.w900,
                              fontSize: 18,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 7,
                      backgroundColor: Colors.white12,
                      color: const Color(0xFFFFD54F),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Jeton: $coins',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _search,
              style: const TextStyle(color: Colors.white),
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Kullanmak istediğiniz Özel ID\'yi girin',
                hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.08),
                suffixIcon: IconButton(
                  onPressed: _busy ? null : () => unawaited(_buyCustom()),
                  icon: const Icon(Icons.search, color: Color(0xFFFFD54F)),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: 5,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, i) {
                final on = _level == i;
                return GestureDetector(
                  onTap: () => setState(() => _level = i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(99),
                      color: on
                          ? const Color(0xFFFFD54F).withValues(alpha: 0.2)
                          : Colors.white10,
                      border: Border.all(
                        color: on
                            ? const Color(0xFFFFD54F)
                            : Colors.white24,
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(
                          'L$i',
                          style: TextStyle(
                            color: on
                                ? const Color(0xFFFFD54F)
                                : Colors.white70,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (i > 1) ...[
                          const SizedBox(width: 4),
                          Icon(
                            Icons.lock,
                            size: 12,
                            color: on
                                ? const Color(0xFFFFD54F)
                                : Colors.white38,
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: _ModeChip(
                    label: 'Rakam',
                    selected: !_letterMode,
                    onTap: () => setState(() => _letterMode = false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ModeChip(
                    label: 'Harf',
                    selected: _letterMode,
                    locked: false,
                    onTap: () => setState(() => _letterMode = true),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: products.isLoading
                ? const Center(child: CircularProgressIndicator())
                : Builder(
                    builder: (context) {
                      final q = _search.text.trim().toLowerCase();
                      final showcaseFiltered = showcase.where((e) {
                        final id = e.$1;
                        final isLetter = RegExp(r'[A-Za-z]').hasMatch(id);
                        if (_letterMode != isLetter) {
                          return false;
                        }
                        if (q.isNotEmpty && !id.toLowerCase().contains(q)) {
                          return false;
                        }
                        return true;
                      }).toList();
                      final total = list.length + showcaseFiltered.length;
                      if (total == 0) {
                        return Center(
                          child: Text(
                            _letterMode
                                ? 'Harfli ID yok — ara ile özel iste'
                                : 'Bu seviyede rakam ID yok',
                            style: const TextStyle(color: Colors.white54),
                          ),
                        );
                      }
                      return GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 1.55,
                        ),
                        itemCount: total,
                        itemBuilder: (context, index) {
                          if (index < list.length) {
                            final p = list[index];
                            final owned = profile.value?.luckyId != null &&
                                profile.value!.luckyId!.toLowerCase() ==
                                    (p.luckyId ?? '').toLowerCase();
                            final on = selected?.id == p.id;
                            return _IdCard(
                              id: p.luckyId ?? '—',
                              priceLabel: owned ? 'Sende' : '${p.coinPrice}',
                              owned: owned,
                              selected: on,
                              onTap: () => setState(() => _selected = p),
                            );
                          }
                          final e = showcaseFiltered[index - list.length];
                          return _IdCard(
                            id: e.$1,
                            priceLabel: '${e.$2}',
                            owned: false,
                            selected: false,
                            onTap: () {
                              _search.text = e.$1;
                              setState(() {});
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '${e.$1} vitrin — ara ile özel satın al',
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: (_busy || selected == null)
                      ? null
                      : () {
                          final owned = profile.value?.luckyId != null &&
                              profile.value!.luckyId!.toLowerCase() ==
                                  (selected.luckyId ?? '').toLowerCase();
                          if (owned) {
                            return;
                          }
                          unawaited(_buyCatalog(selected));
                        },
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFFD54F),
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    _busy
                        ? l10n.pleaseWait
                        : selected == null
                            ? 'ID seç'
                            : 'Satın al · ${selected.luckyId}',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IdCard extends StatelessWidget {
  const _IdCard({
    required this.id,
    required this.priceLabel,
    required this.owned,
    required this.selected,
    required this.onTap,
  });

  final String id;
  final String priceLabel;
  final bool owned;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(
            colors: owned
                ? const [Color(0xFF1B3A2A), Color(0xFF0E1A12)]
                : const [Color(0xFF2A2118), Color(0xFF12100C)],
          ),
          border: Border.all(
            color: selected
                ? const Color(0xFFFFD54F)
                : const Color(0xFFFFD54F).withValues(alpha: 0.25),
            width: selected ? 1.6 : 1,
          ),
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [Color(0xFFFFD54F), Color(0xFFFF8F00)],
                    ),
                  ),
                  child: const Text(
                    'ID',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  priceLabel,
                  style: TextStyle(
                    color: owned ? Colors.white70 : const Color(0xFFFFD54F),
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              id,
              style: const TextStyle(
                color: Color(0xFFFFB300),
                fontWeight: FontWeight.w900,
                fontSize: 22,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.locked = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: selected
              ? const Color(0xFF8D6E3F)
              : Colors.white.withValues(alpha: 0.08),
          border: Border.all(
            color: selected
                ? const Color(0xFFFFD54F)
                : Colors.white24,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : Colors.white70,
                fontWeight: FontWeight.w900,
              ),
            ),
            if (locked) ...[
              const SizedBox(width: 6),
              const Icon(Icons.lock, size: 14, color: Colors.white54),
            ],
          ],
        ),
      ),
    );
  }
}
