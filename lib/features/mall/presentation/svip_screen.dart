import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/features/mall/data/svip_models.dart';
import 'package:hadikonus/features/mall/data/svip_repository.dart';
import 'package:hadikonus/features/rooms/falla_imported_assets.dart';

/// Falla tarzı SVIP merkezi — çekim puanı ile seviye.
class SvipScreen extends ConsumerStatefulWidget {
  const SvipScreen({super.key});

  @override
  ConsumerState<SvipScreen> createState() => _SvipScreenState();
}

class _SvipScreenState extends ConsumerState<SvipScreen> {
  int _viewLevel = 1;

  IconData _icon(String key) {
    return switch (key) {
      'workspace_premium' => Icons.workspace_premium,
      'directions_car' => Icons.directions_car,
      'emoji_emotions' => Icons.emoji_emotions,
      'monetization_on' => Icons.monetization_on,
      'shield' => Icons.shield,
      'campaign' => Icons.campaign,
      'favorite' => Icons.favorite,
      'push_pin' => Icons.push_pin,
      'mic' => Icons.mic,
      'military_tech' => Icons.military_tech,
      'speed' => Icons.speed,
      'wallpaper' => Icons.wallpaper,
      'card_giftcard' => Icons.card_giftcard,
      'visibility_off' => Icons.visibility_off,
      'abc' => Icons.abc,
      _ => Icons.auto_awesome,
    };
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(mySvipProvider);
    final points = status.value?.points ?? 0;
    final level = status.value?.level ?? 0;
    final progress = svipProgress(points);
    final shown = _viewLevel.clamp(1, 10);
    final perks = svipPerksForLevel(shown);
    final unlocked = shown <= level;

    return Scaffold(
      backgroundColor: const Color(0xFF0B0E14),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: const Color(0xFFFFD54F),
        title: const Text('SVIP', style: TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          TextButton(
            onPressed: () {
              showDialog<void>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('SVIP kuralı'),
                  content: const Text(
                    'Jeton yükledikçe (çekim) SVIP puanın artar. '
                    'Belirli eşikleri geçince seviyen otomatik yükselir. '
                    'Seviye yükseldikçe özel logo, çerçeve, araç ve oda hakları açılır.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Tamam'),
                    ),
                  ],
                ),
              );
            },
            child: const Text('Kural', style: TextStyle(color: Colors.white70)),
          ),
        ],
      ),
      body: status.isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                SizedBox(
                  height: 42,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: 10,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, i) {
                      final lv = i + 1;
                      final on = shown == lv;
                      return GestureDetector(
                        onTap: () => setState(() => _viewLevel = lv),
                        child: Column(
                          children: [
                            Text(
                              'SVIP$lv',
                              style: TextStyle(
                                color: on ? Colors.white : Colors.white54,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              width: 22,
                              height: 2.5,
                              color: on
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
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: SweepGradient(
                      colors: [
                        Color.lerp(
                              const Color(0xFFFFD54F),
                              const Color(0xFFFF6E40),
                              (shown - 1) / 9,
                            ) ??
                            const Color(0xFFFFD54F),
                        const Color(0xFFFF8A65),
                        const Color(0xFF7C4DFF),
                        const Color(0xFFFFD54F),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFF6E40).withValues(alpha: 0.4),
                        blurRadius: 28,
                      ),
                    ],
                  ),
                  child: Container(
                    margin: const EdgeInsets.all(7),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFF141820),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: shown >= 8 && shown <= 11
                        ? Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.asset(
                                FallaAssets.svipCover(shown.clamp(8, 11)),
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const ColoredBox(
                                  color: Color(0xFF141820),
                                ),
                              ),
                              const ColoredBox(
                                color: Color(0x66000000),
                              ),
                              Center(
                                child: Text(
                                  'SVIP $shown',
                                  style: const TextStyle(
                                    color: Color(0xFFFFD54F),
                                    fontWeight: FontWeight.w900,
                                    fontSize: 18,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.shield,
                                color: Color(0xFFFFD54F),
                                size: 42,
                              ),
                              Text(
                                'SVIP $shown',
                                style: const TextStyle(
                                  color: Color(0xFFFFD54F),
                                  fontWeight: FontWeight.w900,
                                  fontSize: 18,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      Text(
                        level > 0
                            ? 'Senin seviyen: SVIP$level'
                            : 'Henüz SVIP değil · yükleme yap',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: progress.progress,
                          minHeight: 8,
                          backgroundColor: Colors.white12,
                          color: const Color(0xFFFF6E40),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          level >= 10
                              ? 'Maksimum seviye · ${progress.current} puan'
                              : 'Puan: ${progress.current} · SVIP${level + 1} için +${progress.remaining}',
                          style: const TextStyle(
                            color: Color(0xFFFFAB40),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  '◆ SVIP $shown hakları ◆',
                  style: TextStyle(
                    color: const Color(0xFFFFD54F).withValues(alpha: 0.95),
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  unlocked ? 'Açık haklar' : 'Bu seviye için kilitli önizleme',
                  style: const TextStyle(color: Colors.white38, fontSize: 12),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 0.95,
                    ),
                    itemCount: perks.isEmpty ? 3 : perks.length,
                    itemBuilder: (context, i) {
                      if (perks.isEmpty) {
                        return const SizedBox.shrink();
                      }
                      final perk = perks[i];
                      final dim = !unlocked;
                      return Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFFFD54F)
                                .withValues(alpha: dim ? 0.1 : 0.28),
                          ),
                          color: Colors.white.withValues(alpha: 0.04),
                        ),
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _icon(perk.$2),
                              color: dim
                                  ? Colors.white38
                                  : const Color(0xFFFFD54F),
                              size: 26,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              perk.$1,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: dim ? Colors.white38 : Colors.white70,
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
              ],
            ),
    );
  }
}
