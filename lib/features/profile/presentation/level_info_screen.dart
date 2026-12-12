import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/features/auth/presentation/auth_controller.dart';
import 'package:hadikonus/features/profile/data/profile_card_models.dart';
import 'package:hadikonus/features/profile/data/profile_repository.dart';
import 'package:hadikonus/features/profile/presentation/widgets/level_pills.dart';

/// Seviyelerin neye göre belirlendiğini anlatan ekran (Ben → Seviye).
class LevelInfoScreen extends ConsumerWidget {
  const LevelInfoScreen({super.key, this.userId});

  final String? userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pageBg = isDark ? const Color(0xFF0E1116) : const Color(0xFFF3F5F8);
    final cardBg = isDark ? const Color(0xFF171B22) : Colors.white;
    final ink = isDark ? Colors.white : AppColors.ink;
    final muted = isDark ? Colors.white54 : Colors.black45;
    final myId = ref.watch(authUserProvider)?.id;
    final target = userId ?? myId;
    final cardAsync = target == null
        ? const AsyncValue<ProfileCardData?>.data(null)
        : ref.watch(profileCardProvider(target));

    return Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(
        title: const Text('Seviye sistemi'),
        backgroundColor: cardBg,
        foregroundColor: ink,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          cardAsync.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text('$e', style: TextStyle(color: muted)),
            data: (card) {
              if (card == null) {
                return const SizedBox.shrink();
              }
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      card.displayName,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    LevelPillsRow(
                      wealthLevel: card.wealthLevel,
                      charmLevel: card.charmLevel,
                      activityLevel: card.activityLevel,
                      wealthXp: card.wealthXp,
                      charmXp: card.charmXp,
                      activityXp: card.activityXp,
                      showProgress: true,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'LV.${card.level} · ID:${card.publicId}',
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '💎 ${card.wealthXp} XP · '
                      '❤️ ${card.charmXp} XP · '
                      '⭐ ${card.activityXp} XP',
                      style: TextStyle(color: muted, fontSize: 11),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          _InfoCard(
            cardBg: cardBg,
            ink: ink,
            muted: muted,
            title: '💎 Zenginlik',
            subtitle: 'Mor-pembe elmas rozeti',
            body:
                'Başkalarına gönderdiğin hediyelerin altın tutarı birikir. '
                'Ne kadar çok hediye gönderirsen zenginlik seviyesi o kadar yükselir '
                '(en fazla 250). Kaybedilen oyun altını buraya yazılmaz; yalnızca '
                'hediye gönderimi sayılır.',
            tip: () {
              final c = cardAsync.asData?.value;
              if (c == null) {
                return 'XP ≈ gönderilen hediye altını · tavan 250';
              }
              return 'Şu an ${c.wealthXp} XP → Lv ${c.wealthLevel}';
            }(),
            colors: const [Color(0xFF5C1A9E), Color(0xFFE91E63)],
          ),
          _InfoCard(
            cardBg: cardBg,
            ink: ink,
            muted: muted,
            title: '❤️ Cazibe',
            subtitle: 'Taçlı kalp rozeti',
            body:
                'Sana gelen hediyelerin altın değeri birikir. Odada popüler olup '
                'hediye aldıkça cazibe seviyesi artar (en fazla 250). '
                'Kendi kendine hediye sayılmaz.',
            tip: () {
              final c = cardAsync.asData?.value;
              if (c == null) {
                return 'XP ≈ alınan hediye altını · tavan 250';
              }
              return 'Şu an ${c.charmXp} XP → Lv ${c.charmLevel}';
            }(),
            colors: const [Color(0xFF4A148C), Color(0xFF7B1FA2)],
          ),
          _InfoCard(
            cardBg: cardBg,
            ink: ink,
            muted: muted,
            title: '⭐ Aktiflik',
            subtitle: 'Yıldız rozeti',
            body:
                'Odada yazışma, hediyeleşme ve etkileşimle yükselir (en fazla 250). '
                'Uygulamada ne kadar aktif olursan yıldız seviyesi o kadar büyür. '
                'LV (hesap seviyesi) daha yavaş artan ayrı bir rozettir.',
            tip: () {
              final c = cardAsync.asData?.value;
              if (c == null) {
                return 'XP ≈ oda mesajı + hediye · tavan 250';
              }
              return 'Şu an ${c.activityXp} XP → Lv ${c.activityLevel}';
            }(),
            colors: const [Color(0xFFFF4081), Color(0xFFFFAB40)],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              'Bu üç rozet Ben sekmesinde ve oda profil kartında görünür. '
              'SVIP, klan madalyası ve özel ID ayrı başarı rozetleridir.',
              style: TextStyle(color: muted, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.cardBg,
    required this.ink,
    required this.muted,
    required this.title,
    required this.subtitle,
    required this.body,
    required this.tip,
    required this.colors,
  });

  final Color cardBg;
  final Color ink;
  final Color muted;
  final String title;
  final String subtitle;
  final String body;
  final String tip;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.last.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(99),
              gradient: LinearGradient(colors: colors),
            ),
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: TextStyle(
              color: ink,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 6),
          Text(body, style: TextStyle(color: muted, height: 1.35)),
          const SizedBox(height: 8),
          Text(
            tip,
            style: TextStyle(
              color: colors.last,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
