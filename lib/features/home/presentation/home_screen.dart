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
    final wallet = ref.watch(myWalletProvider);
    final rooms = ref.watch(activeRoomsProvider);
    final name = profile.value?.displayName ?? l10n.homeWelcome;

    return Scaffold(
      backgroundColor: AppColors.night,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.coral,
        foregroundColor: Colors.white,
        onPressed: () => unawaited(showCreateRoomSheet(context, ref)),
        icon: const Icon(Icons.add),
        label: Text(l10n.partyFab),
      ),
      body: RefreshIndicator(
        color: AppColors.gold,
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
              backgroundColor: AppColors.night,
              title: Text(
                l10n.homeTitle,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              actions: [
                IconButton(
                  tooltip: l10n.leaderboardTitle,
                  onPressed: () => context.push(AppRoutes.leaderboard),
                  icon: const Icon(Icons.emoji_events_outlined),
                ),
              ],
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF5B2C6F), Color(0xFFD4AF37)],
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.campaign_rounded, color: Colors.white),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.homeAnnounceBanner(name),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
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
                child: Row(
                  children: [
                    Expanded(
                      child: _WalletMini(
                        label: l10n.coinsLabel,
                        value: '${wallet.value?.coins ?? 0}',
                        color: AppColors.gold,
                        icon: Icons.monetization_on,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _WalletMini(
                        label: l10n.diamondsLabel,
                        value: '${wallet.value?.diamonds ?? 0}',
                        color: const Color(0xFFB388FF),
                        icon: Icons.diamond,
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton.tonal(
                      onPressed: () => unawaited(_claimDaily(context, ref)),
                      child: Text(l10n.claimDailyReward),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                child: Row(
                  children: [
                    Text(
                      l10n.popularRoomsTab,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      l10n.liveRoomsTitle,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.55),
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
                  child: Text(
                    friendlyRoomError(error),
                    style: const TextStyle(color: Colors.white70),
                  ),
                ),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        l10n.noRoomsYet,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                      ),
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
                      return _RoomPartyCard(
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

class _WalletMini extends StatelessWidget {
  const _WalletMini({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.nightPanel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.55),
                    fontSize: 11,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoomPartyCard extends StatelessWidget {
  const _RoomPartyCard({required this.room, required this.onTap});

  final VoiceRoom room;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = RoomLook.colorsFor(room.backgroundKey);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
            ),
            border: Border.all(color: AppColors.gold.withValues(alpha: 0.25)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    width: 78,
                    height: 78,
                    child: room.coverUrl != null && room.coverUrl!.isNotEmpty
                        ? Image.network(room.coverUrl!, fit: BoxFit.cover)
                        : ColoredBox(
                            color: Colors.black26,
                            child: Icon(
                              room.isLocked
                                  ? Icons.lock_rounded
                                  : Icons.graphic_eq_rounded,
                              color: Colors.white,
                              size: 34,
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
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        room.announcement.isEmpty
                            ? l10n.roomSeatSummary(room.micSeatCount)
                            : room.announcement,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.75),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        children: [
                          _Tag(
                            label: RoomLook.labelTr(room.backgroundKey),
                            color: AppColors.nightTeal,
                          ),
                          _Tag(
                            label: l10n.roomSeatSummary(room.micSeatCount),
                            color: AppColors.nightGold,
                          ),
                          if (room.isLocked)
                            _Tag(label: l10n.lockedRoomTag, color: AppColors.coral),
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    const Icon(Icons.people_alt_rounded, color: Colors.white70),
                    Text(
                      '${room.micSeatCount}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.55)),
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
