import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/routing/routes.dart';
import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/core/theme/app_surfaces.dart';
import 'package:hadikonus/features/profile/data/profile_repository.dart';
import 'package:hadikonus/features/rooms/data/rooms_repository.dart';
import 'package:hadikonus/features/rooms/falla_imported_assets.dart';
import 'package:hadikonus/l10n/generated/app_localizations.dart';

/// Falla “Oyun” sekmesi — popüler oyun kartları + oda listesi köprüsü.
class GamesHubScreen extends ConsumerWidget {
  const GamesHubScreen({super.key});

  static const _games = [
    _GameCard('LUDO', 'Ludo', Color(0xFF2E7D32), FallaAssets.gameLudo),
    _GameCard('UNO', 'Kart', Color(0xFF1565C0), FallaAssets.gameUno),
    _GameCard('Domino', 'Domino', Color(0xFFE65100), FallaAssets.gameDomino),
    _GameCard('Okey', '101 Okey', Color(0xFF6A1B9A), FallaAssets.gameOkey),
    _GameCard('Zar', 'Oda oyunu', Color(0xFFAD1457), FallaAssets.gameZar),
    _GameCard('Şans', 'Mini oyun', Color(0xFF00838F), FallaAssets.gameSans),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final wallet = ref.watch(myWalletProvider);
    final rooms = ref.watch(activeRoomsProvider);

    final s = AppSurfaces.of(context);
    return Scaffold(
      backgroundColor: s.page,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            floating: true,
            backgroundColor: s.card,
            foregroundColor: s.ink,
            title: Text(
              l10n.navGames,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                color: s.ink,
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: s.isDark
                          ? const Color(0xFF3A3010)
                          : const Color(0xFFFFF3E0),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.monetization_on,
                          color: AppColors.gold,
                          size: 18,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${wallet.value?.coins ?? 0}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: s.ink,
                          ),
                        ),
                        const SizedBox(width: 4),
                        InkWell(
                          onTap: () => context.push('/wallet'),
                          child: const CircleAvatar(
                            radius: 10,
                            backgroundColor: Color(0xFF43A047),
                            child: Icon(Icons.add, size: 14, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: () => context.push(AppRoutes.leaderboard),
                icon: const Icon(Icons.emoji_events, color: AppColors.gold),
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Text(
                l10n.popularGamesTitle,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  color: s.ink,
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.85,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final game = _games[index];
                  final isDice = game.title == 'Zar';
                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: isDice
                          ? () => context.push(AppRoutes.socialDice)
                          : () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '${game.title} yakında — şimdilik Zar oyna',
                                  ),
                                ),
                              );
                            },
                      borderRadius: BorderRadius.circular(16),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ColoredBox(color: game.color),
                            Image.asset(
                              game.asset,
                              fit: BoxFit.cover,
                              opacity: const AlwaysStoppedAnimation(0.55),
                              errorBuilder: (_, _, _) =>
                                  const SizedBox.shrink(),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Image.asset(
                                    game.asset,
                                    width: 28,
                                    height: 28,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, _, _) => const Icon(
                                      Icons.sports_esports,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    game.title,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                      shadows: [
                                        Shadow(
                                          blurRadius: 6,
                                          color: Colors.black54,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    isDice ? 'Şimdi oyna' : game.subtitle,
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.9,
                                      ),
                                      fontSize: 11,
                                      shadows: const [
                                        Shadow(
                                          blurRadius: 6,
                                          color: Colors.black54,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
                childCount: _games.length,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              child: Text(
                l10n.gameRoomsTitle,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  color: s.ink,
                ),
              ),
            ),
          ),
          rooms.when(
            loading: () => const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
            error: (e, _) => SliverToBoxAdapter(child: Text('$e')),
            data: (items) {
              if (items.isEmpty) {
                return SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(l10n.noRoomsYet),
                  ),
                );
              }
              return SliverList.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final room = items[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Material(
                      color: s.card,
                      borderRadius: BorderRadius.circular(16),
                      child: ListTile(
                        onTap: () => unawaited(() async {
                          final repo = ref.read(roomsRepositoryProvider);
                          try {
                            await repo?.joinRoom(roomId: room.id);
                            if (context.mounted) {
                              await context.push(AppRoutes.roomPath(room.id));
                            }
                          } on Object catch (error) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(friendlyRoomError(error))),
                              );
                            }
                          }
                        }()),
                        leading: CircleAvatar(
                          backgroundColor: AppColors.teal.withValues(alpha: 0.2),
                          child: const Icon(Icons.graphic_eq),
                        ),
                        title: Text(
                          room.title,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: s.ink,
                          ),
                        ),
                        subtitle: Text(
                          l10n.roomSeatSummary(room.micSeatCount),
                          style: TextStyle(color: s.muted),
                        ),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.teal.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            l10n.waitingLabel,
                            style: const TextStyle(
                              color: AppColors.tealDeep,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }
}

class _GameCard {
  const _GameCard(this.title, this.subtitle, this.color, this.asset);
  final String title;
  final String subtitle;
  final Color color;
  final String asset;
}
