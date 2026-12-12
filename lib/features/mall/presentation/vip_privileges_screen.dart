import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/features/mall/data/mall_models.dart';
import 'package:hadikonus/features/mall/data/mall_repository.dart';

/// Kayıttaki VIP/aristokrasi vitrini — koyu + altın.
class VipPrivilegesScreen extends ConsumerStatefulWidget {
  const VipPrivilegesScreen({super.key});

  @override
  ConsumerState<VipPrivilegesScreen> createState() =>
      _VipPrivilegesScreenState();
}

class _VipPrivilegesScreenState extends ConsumerState<VipPrivilegesScreen> {
  int _index = 0;

  static const _perks = <(IconData, String)>[
    (Icons.workspace_premium, 'Aristokrasi madalyası'),
    (Icons.badge, 'Özel takma ad'),
    (Icons.auto_awesome, 'Giriş efektleri'),
    (Icons.animation, 'Dinamik takma ad'),
    (Icons.confirmation_number, 'Özel ID animasyonu'),
    (Icons.block, 'Atılmama ayrıcalığı'),
    (Icons.visibility_off, 'İsimsiz ziyaretçi'),
    (Icons.leaderboard, 'Listede anonim'),
    (Icons.chat_bubble_outline, 'Renkli mesaj'),
    (Icons.monetization_on, 'Günlük altın'),
    (Icons.groups, 'Oda admin kotası'),
    (Icons.contact_page, 'Aristokrasi kartvizit'),
    (Icons.rocket_launch, 'Seviye hızlandırma'),
    (Icons.crop_square, 'Özel çerçeve'),
    (Icons.directions_car, 'Özel araç'),
    (Icons.emoji_emotions, 'Aristokrasi emojisi'),
    (Icons.mic, 'Özgürce konuş'),
    (Icons.mic_none, 'Mikrofonu özgürce al'),
    (Icons.headset_mic, '1v1 destek'),
    (Icons.diversity_3, 'Klan nüfus artışı'),
  ];

  @override
  Widget build(BuildContext context) {
    final nobles = ref.watch(nobleTiersProvider);
    final tiers = nobles.value ?? const <NobleTier>[];
    final tier = tiers.isEmpty
        ? null
        : tiers[_index.clamp(0, tiers.length - 1)];

    return Scaffold(
      backgroundColor: const Color(0xFF0D0B0A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: const Color(0xFFFFD54F),
        title: const Text(
          'VIP',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.list_alt),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.shopping_bag_outlined),
          ),
        ],
      ),
      body: nobles.isLoading
          ? const Center(child: CircularProgressIndicator())
          : tiers.isEmpty
              ? const Center(
                  child: Text(
                    'VIP kademeleri yüklenemedi',
                    style: TextStyle(color: Colors.white70),
                  ),
                )
              : Column(
                  children: [
                    SizedBox(
                      height: 42,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: tiers.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 14),
                        itemBuilder: (context, i) {
                          final selected = i == _index;
                          return GestureDetector(
                            onTap: () => setState(() => _index = i),
                            child: Column(
                              children: [
                                Text(
                                  tiers[i].nameTr,
                                  style: TextStyle(
                                    color: selected
                                        ? Colors.white
                                        : Colors.white54,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  width: 22,
                                  height: 2.5,
                                  color: selected
                                      ? const Color(0xFFFFD54F)
                                      : Colors.transparent,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const SweepGradient(
                          colors: [
                            Color(0xFFFFD54F),
                            Color(0xFFFF6F00),
                            Color(0xFF7C4DFF),
                            Color(0xFFFFD54F),
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFFD54F).withValues(alpha: 0.35),
                            blurRadius: 28,
                          ),
                        ],
                      ),
                      child: Container(
                        margin: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFF1A1208),
                        ),
                        child: const Icon(
                          Icons.shield,
                          color: Color(0xFFFFD54F),
                          size: 64,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '◆ Aristokrat ayrıcalık ◆',
                      style: TextStyle(
                        color: const Color(0xFFFFD54F).withValues(alpha: 0.95),
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      tier == null
                          ? ''
                          : '${tier.coinPrice} jeton · ${tier.durationDays} gün',
                      style: const TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 0.95,
                        ),
                        itemCount: _perks.length,
                        itemBuilder: (context, i) {
                          final perk = _perks[i];
                          return Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFFFD54F)
                                    .withValues(alpha: 0.22),
                              ),
                              color: Colors.white.withValues(alpha: 0.04),
                            ),
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  perk.$1,
                                  color: const Color(0xFFFFD54F),
                                  size: 26,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  perk.$2,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton(
                          onPressed: tier == null
                              ? null
                              : () => unawaited(_buy(tier)),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFFFD54F),
                            foregroundColor: Colors.black,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            tier == null
                                ? 'Yükleniyor'
                                : '${tier.nameTr} satın al',
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }

  Future<void> _buy(NobleTier tier) async {
    final repo = ref.read(mallRepositoryProvider);
    if (repo == null) {
      return;
    }
    try {
      await repo.purchaseNoble(tier.code);
      refreshEconomy(ref);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${tier.nameTr} aktif')),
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
}
