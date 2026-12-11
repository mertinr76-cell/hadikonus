import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/routing/routes.dart';
import 'package:hadikonus/core/widgets/brand_mark.dart';
import 'package:hadikonus/features/mall/data/mall_repository.dart';
import 'package:hadikonus/features/profile/data/profile_repository.dart';
import 'package:hadikonus/features/rooms/data/rooms_repository.dart';
import 'package:hadikonus/features/rooms/presentation/create_room_sheet.dart';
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
    final scheme = Theme.of(context).colorScheme;

    final name = profile.value?.displayName ?? l10n.homeWelcome;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.homeTitle),
        actions: [
          IconButton(
            tooltip: l10n.createRoomAction,
            onPressed: () => unawaited(showCreateRoomSheet(context, ref)),
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => unawaited(showCreateRoomSheet(context, ref)),
        icon: const Icon(Icons.mic),
        label: Text(l10n.createRoomAction),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(activeRoomsProvider);
          ref.invalidate(myWalletProvider);
          await ref.read(activeRoomsProvider.future);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const BrandMark(size: 72),
                    const SizedBox(height: 16),
                    Text(
                      l10n.homeHello(name),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.homeBody,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 16),
                    Container(
                      height: 3,
                      width: 72,
                      decoration: BoxDecoration(
                        color: scheme.secondary,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _BalanceChip(
                    label: l10n.coinsLabel,
                    value: '${wallet.value?.coins ?? 0}',
                    icon: Icons.monetization_on_outlined,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _BalanceChip(
                    label: l10n.diamondsLabel,
                    value: '${wallet.value?.diamonds ?? 0}',
                    icon: Icons.diamond_outlined,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('claim-daily'),
              onPressed: () => unawaited(_claimDaily(context, ref)),
              icon: const Icon(Icons.card_giftcard_rounded),
              label: Text(l10n.claimDailyReward),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => context.push(AppRoutes.leaderboard),
              icon: const Icon(Icons.emoji_events_outlined),
              label: Text(l10n.leaderboardTitle),
            ),
            const SizedBox(height: 24),
            Text(
              l10n.liveRoomsTitle,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            rooms.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, _) => Text(friendlyRoomError(error)),
              data: (items) {
                if (items.isEmpty) {
                  return Text(
                    l10n.noRoomsYet,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  );
                }
                return Column(
                  children: [
                    for (final room in items)
                      Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: scheme.primaryContainer,
                            child: Icon(
                              room.isLocked ? Icons.lock : Icons.graphic_eq,
                            ),
                          ),
                          title: Text(room.title),
                          subtitle: Text(
                            l10n.roomSeatSummary(room.micSeatCount),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => unawaited(
                            _joinRoom(
                              context,
                              ref,
                              roomId: room.id,
                              locked: room.isLocked,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _BalanceChip extends StatelessWidget {
  const _BalanceChip({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: Theme.of(context).textTheme.labelMedium),
                  Text(
                    value,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
