import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/routing/routes.dart';
import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/features/mall/data/mall_repository.dart';
import 'package:hadikonus/features/profile/data/profile_repository.dart';
import 'package:hadikonus/features/rooms/data/room_models.dart';
import 'package:hadikonus/features/rooms/data/rooms_repository.dart';
import 'package:hadikonus/features/rooms/presentation/create_room_sheet.dart';
import 'package:hadikonus/features/rooms/room_look.dart';
import 'package:hadikonus/l10n/generated/app_localizations.dart';

/// Falla ana “Oda / Popüler” keşif ekranı — açık zemin, teal vurgu, parti kartları.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _claimDaily(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final repo = ref.read(mallRepositoryProvider);
    if (repo == null) {
      return;
    }
    try {
      final coins = await repo.claimDailyReward();
      refreshEconomy(ref);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.dailyRewardSuccess(coins))),
        );
      }
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyRpcError(error))),
        );
      }
    }
  }

  Future<void> _joinRoom(
    BuildContext context,
    WidgetRef ref, {
    required String roomId,
    required bool locked,
  }) async {
    final l10n = AppLocalizations.of(context);
    final repo = ref.read(roomsRepositoryProvider);
    if (repo == null) {
      return;
    }

    String? password;
    if (locked) {
      final controller = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: Text(l10n.roomPasswordTitle),
            content: TextField(
              controller: controller,
              obscureText: true,
              decoration: InputDecoration(labelText: l10n.passwordLabel),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l10n.cancelAction),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l10n.joinRoomAction),
              ),
            ],
          );
        },
      );
      password = controller.text.trim();
      controller.dispose();
      if (ok != true) {
        return;
      }
    }

    try {
      await repo.joinRoom(roomId: roomId, password: password);
      if (context.mounted) {
        await context.push(AppRoutes.roomPath(roomId));
      }
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyRoomError(error))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(myProfileProvider);
    final rooms = ref.watch(activeRoomsProvider);
    final name = profile.value?.displayName ?? l10n.homeWelcome;

    return Scaffold(
      backgroundColor: AppColors.paper,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.coral,
        foregroundColor: Colors.white,
        onPressed: () => unawaited(showCreateRoomSheet(context, ref)),
        icon: const Icon(Icons.add),
        label: Text(l10n.partyFab),
      ),
      body: RefreshIndicator(
        color: AppColors.tealDeep,
        onRefresh: () async {
          ref.invalidate(activeRoomsProvider);
          ref.invalidate(myWalletProvider);
          await ref.read(activeRoomsProvider.future);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar(
              floating: true,
              backgroundColor: Colors.white,
              foregroundColor: AppColors.ink,
              title: Text(
                l10n.navHome,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  color: AppColors.ink,
                ),
              ),
              actions: [
                IconButton(
                  tooltip: l10n.leaderboardTitle,
                  onPressed: () => context.push(AppRoutes.leaderboard),
                  icon: const Icon(Icons.emoji_events_outlined),
                ),
              ],
            ),
            // Crown announcement strip (Falla style)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF7C4DFF), Color(0xFFFFD54F)],
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.workspace_premium, color: Colors.white),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.homeAnnounceBanner(name),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        onTap: () => context.push('/wallet'),
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  const Text(
                                    'Cüzdan',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const Spacer(),
                                  Icon(
                                    Icons.chevron_right,
                                    color: Colors.black.withValues(alpha: 0.35),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: _HomeWalletChip(
                                      title: 'VIP',
                                      colors: const [
                                        Color(0xFFFFF3C4),
                                        Color(0xFFFFE082),
                                      ],
                                      accent: const Color(0xFFB8860B),
                                      icon: Icons.workspace_premium,
                                      onTap: () =>
                                          context.push('/wallet?tab=gold'),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _HomeWalletChip(
                                      title: 'SVIP',
                                      colors: const [
                                        Color(0xFFFFE0D6),
                                        Color(0xFFFFAB91),
                                      ],
                                      accent: const Color(0xFFE64A19),
                                      icon: Icons.diamond,
                                      onTap: () =>
                                          context.push('/wallet?tab=diamond'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => unawaited(_claimDaily(context, ref)),
                        child: Text(l10n.claimDailyReward),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                child: Row(
                  children: [
                    Text(
                      l10n.popularRoomsTab,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 28,
                      height: 3,
                      decoration: BoxDecoration(
                        color: AppColors.teal,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            rooms.when(
              loading: () => const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
              error: (error, _) => SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(friendlyRoomError(error)),
                ),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(l10n.noRoomsYet),
                    ),
                  );
                }
                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                  sliver: SliverList.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final room = items[index];
                      return _FallaRoomRow(
                        room: room,
                        onTap: () => unawaited(
                          _joinRoom(
                            context,
                            ref,
                            roomId: room.id,
                            locked: room.isLocked,
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeWalletChip extends StatelessWidget {
  const _HomeWalletChip({
    required this.title,
    required this.colors,
    required this.accent,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final List<Color> colors;
  final Color accent;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Ink(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(colors: colors),
        ),
        child: Row(
          children: [
            Text(
              title,
              style: TextStyle(
                color: accent,
                fontWeight: FontWeight.w900,
                fontSize: 16,
              ),
            ),
            const Spacer(),
            Icon(icon, color: accent),
          ],
        ),
      ),
    );
  }
}

class _FallaRoomRow extends StatelessWidget {
  const _FallaRoomRow({required this.room, required this.onTap});

  final VoiceRoom room;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = RoomLook.colorsFor(room.backgroundKey);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 72,
                  height: 72,
                  child: room.coverUrl != null && room.coverUrl!.isNotEmpty
                      ? Image.network(room.coverUrl!, fit: BoxFit.cover)
                      : DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: colors),
                          ),
                          child: Icon(
                            room.isLocked
                                ? Icons.lock_rounded
                                : Icons.graphic_eq_rounded,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      room.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      room.announcement.isEmpty
                          ? l10n.homeBody
                          : room.announcement,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.black54, fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      children: [
                        _Chip(
                          RoomLook.labelTr(room.backgroundKey),
                          AppColors.tealDeep,
                        ),
                        _Chip(
                          l10n.roomSeatSummary(room.micSeatCount),
                          AppColors.coral,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  Icon(Icons.people_alt, color: Colors.grey.shade500, size: 18),
                  Text(
                    '${room.micSeatCount}',
                    style: TextStyle(
                      color: Colors.grey.shade700,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.label, this.color);

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
