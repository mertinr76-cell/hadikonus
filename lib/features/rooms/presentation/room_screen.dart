import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/features/auth/presentation/auth_controller.dart';
import 'package:hadikonus/features/games/presentation/room_games_sheet.dart';
import 'package:hadikonus/features/profile/data/profile_repository.dart';
import 'package:hadikonus/features/rooms/data/room_models.dart';
import 'package:hadikonus/features/rooms/data/rooms_repository.dart';
import 'package:hadikonus/features/rooms/presentation/room_controller.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/gift_burst_overlay.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/gift_fly_tray.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/gift_panel_sheet.dart';
import 'package:hadikonus/features/rooms/room_look.dart';
import 'package:hadikonus/l10n/generated/app_localizations.dart';

class RoomScreen extends ConsumerStatefulWidget {
  const RoomScreen({super.key, required this.roomId});

  final String roomId;

  @override
  ConsumerState<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends ConsumerState<RoomScreen> {
  final _chatController = TextEditingController();

  @override
  void dispose() {
    _chatController.dispose();
    super.dispose();
  }

  Future<void> _leave() async {
    final controller = ref.read(roomSessionProvider(widget.roomId).notifier);
    try {
      await controller.leave();
    } on Object {
      // Ayrılma hatası olsa bile geri dön.
    }
    if (mounted) {
      context.pop();
    }
  }

  Future<void> _showGiftSheet() async {
    final session = ref.read(roomSessionProvider(widget.roomId));
    final gifts = ref.read(giftCatalogProvider).value ?? const [];
    final me = ref.read(authUserProvider)?.id;
    final wallet = ref.read(myWalletProvider).value;
    final receivers = session.members
        .where((member) => member.userId != me)
        .toList();
    if (gifts.isEmpty) {
      return;
    }

    final picked = await GiftPanelSheet.show(
      context: context,
      gifts: gifts,
      receivers: receivers,
      initialReceiver: receivers.isEmpty ? null : receivers.first,
      coinBalance: wallet?.coins ?? 0,
    );
    if (picked == null || !mounted) {
      return;
    }
    try {
      await ref
          .read(roomSessionProvider(widget.roomId).notifier)
          .sendGift(
            gift: picked.gift,
            receiverId: picked.receiver.userId,
            quantity: picked.qty,
          );
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyRoomError(error))));
      }
    }
  }

  Future<void> _showPacketSheet() async {
    final l10n = AppLocalizations.of(context);
    final coinsController = TextEditingController(text: '100');
    final countController = TextEditingController(text: '5');
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(l10n.luckyPacketTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: coinsController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: l10n.packetCoinsLabel),
              ),
              TextField(
                controller: countController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: l10n.packetCountLabel),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancelAction),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.sendPacketAction),
            ),
          ],
        );
      },
    );
    if (ok != true || !mounted) {
      coinsController.dispose();
      countController.dispose();
      return;
    }
    final coins = int.tryParse(coinsController.text) ?? 0;
    final count = int.tryParse(countController.text) ?? 0;
    coinsController.dispose();
    countController.dispose();
    try {
      await ref
          .read(roomSessionProvider(widget.roomId).notifier)
          .createPacket(totalCoins: coins, totalCount: count);
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyRoomError(error))));
      }
    }
  }

  Future<void> _showAdminSheet() async {
    final l10n = AppLocalizations.of(context);
    final session = ref.read(roomSessionProvider(widget.roomId));
    final me = ref.read(authUserProvider)?.id;
    final myRole = session.memberFor(me);
    if (myRole == null || !myRole.isStaff) {
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(
                title: Text(l10n.membersTitle),
                subtitle: Text('${session.members.length}'),
              ),
              for (final member in session.members)
                ListTile(
                  title: Text(member.displayName ?? member.userId),
                  subtitle: Text(_roleLabel(l10n, member.role)),
                  trailing: member.userId == me
                      ? null
                      : PopupMenuButton<String>(
                          onSelected: (value) async {
                            final controller = ref.read(
                              roomSessionProvider(widget.roomId).notifier,
                            );
                            try {
                              switch (value) {
                                case 'admin':
                                  await controller.setRole(
                                    userId: member.userId,
                                    role: 'room_admin',
                                  );
                                case 'member':
                                  await controller.setRole(
                                    userId: member.userId,
                                    role: 'member',
                                  );
                                case 'mute':
                                  await controller.muteMember(
                                    member.userId,
                                    !member.isMuted,
                                  );
                                case 'kick':
                                  await controller.kick(member.userId);
                                case 'ban':
                                  await controller.ban(member.userId);
                              }
                            } on Object catch (error) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(friendlyRoomError(error)),
                                  ),
                                );
                              }
                            }
                          },
                          itemBuilder: (context) => [
                            if (myRole.isOwner)
                              PopupMenuItem(
                                value: 'admin',
                                child: Text(l10n.makeAdmin),
                              ),
                            if (myRole.isOwner)
                              PopupMenuItem(
                                value: 'member',
                                child: Text(l10n.makeMember),
                              ),
                            PopupMenuItem(
                              value: 'mute',
                              child: Text(
                                member.isMuted ? l10n.unmuteAction : l10n.muteAction,
                              ),
                            ),
                            PopupMenuItem(
                              value: 'kick',
                              child: Text(l10n.kickAction),
                            ),
                            PopupMenuItem(
                              value: 'ban',
                              child: Text(l10n.banFromRoomAction),
                            ),
                          ],
                        ),
                ),
              ListTile(
                leading: const Icon(Icons.sports_mma),
                title: Text(l10n.startPkAction),
                onTap: () async {
                  Navigator.pop(context);
                  try {
                    await ref
                        .read(roomSessionProvider(widget.roomId).notifier)
                        .startPk();
                  } on Object catch (error) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(friendlyRoomError(error))),
                      );
                    }
                  }
                },
              ),
              if (myRole.isOwner) ...[
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.palette_outlined),
                  title: Text(l10n.changeRoomLook),
                  onTap: () async {
                    Navigator.pop(context);
                    await _editRoomLook();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.lock_outline),
                  title: Text(l10n.setRoomPassword),
                  onTap: () async {
                    Navigator.pop(context);
                    await _setPassword();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.lock_open),
                  title: Text(l10n.clearRoomPassword),
                  onTap: () async {
                    Navigator.pop(context);
                    await ref
                        .read(roomSessionProvider(widget.roomId).notifier)
                        .setLock(null);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.close),
                  title: Text(l10n.closeRoomAction),
                  onTap: () async {
                    Navigator.pop(context);
                    await ref
                        .read(roomSessionProvider(widget.roomId).notifier)
                        .closeRoom();
                    if (context.mounted) {
                      context.pop();
                    }
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Future<void> _setPassword() async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(l10n.setRoomPassword),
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
              child: Text(l10n.saveAction),
            ),
          ],
        );
      },
    );
    final password = controller.text.trim();
    controller.dispose();
    if (ok == true && password.isNotEmpty) {
      await ref
          .read(roomSessionProvider(widget.roomId).notifier)
          .setLock(password);
    }
  }

  Future<void> _editRoomLook() async {
    final l10n = AppLocalizations.of(context);
    final current = ref.read(roomSessionProvider(widget.roomId)).room;
    var selected = current?.backgroundKey ?? 'night';
    final music = TextEditingController(text: current?.musicUrl ?? '');
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModal) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                20 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.changeRoomLook,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  Text(l10n.roomLookLabel),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final key in RoomLook.keys)
                        ChoiceChip(
                          label: Text(_lookLabel(l10n, key)),
                          selected: selected == key,
                          onSelected: (_) => setModal(() => selected = key),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: music,
                    decoration: InputDecoration(
                      labelText: l10n.roomMusicOptional,
                      helperText: l10n.roomMusicHelp,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(l10n.saveAction),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    final musicUrl = music.text.trim();
    music.dispose();
    if (ok == true) {
      try {
        await ref
            .read(roomSessionProvider(widget.roomId).notifier)
            .updateLook(backgroundKey: selected, musicUrl: musicUrl);
      } on Object catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(friendlyRoomError(error))));
        }
      }
    }
  }

  String _lookLabel(AppLocalizations l10n, String key) {
    return switch (key) {
      'shore' => l10n.bgShore,
      'neon' => l10n.bgNeon,
      'rose' => l10n.bgRose,
      _ => l10n.bgNight,
    };
  }

  String _roleLabel(AppLocalizations l10n, String role) {
    switch (role) {
      case 'owner':
        return l10n.roleOwner;
      case 'room_admin':
        return l10n.roleAdmin;
      default:
        return l10n.roleMember;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(roomSessionProvider(widget.roomId));
    final controller = ref.read(roomSessionProvider(widget.roomId).notifier);
    final me = ref.watch(authUserProvider)?.id;
    final myMember = session.memberFor(me);
    final scheme = Theme.of(context).colorScheme;

    final lookColors = RoomLook.colorsFor(session.room?.backgroundKey);

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: lookColors,
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => unawaited(_leave()),
                          icon: const Icon(Icons.power_settings_new),
                          color: Colors.white,
                        ),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: AppColors.gold.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    gradient: const LinearGradient(
                                      colors: [
                                        AppColors.coral,
                                        AppColors.gold,
                                      ],
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.graphic_eq,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        session.room?.title ??
                                            l10n.roomTitleFallback,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      Text(
                                        session.voiceJoined
                                            ? (session.voiceBroadcasting
                                                  ? l10n.voiceOnMic
                                                  : l10n.voiceListening)
                                            : l10n.voiceOffline,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppColors.nightTeal,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: Colors.black45,
                          child: Text(
                            '${session.members.length}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () =>
                              unawaited(controller.toggleLocalMute()),
                          icon: Icon(
                            session.localMuted ? Icons.mic_off : Icons.mic,
                            color: Colors.white,
                          ),
                        ),
                        if (myMember?.isStaff == true)
                          IconButton(
                            onPressed: () => unawaited(_showAdminSheet()),
                            icon: const Icon(
                              Icons.admin_panel_settings_outlined,
                              color: Colors.white,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (session.room?.announcement.isNotEmpty == true)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: Text(
                        session.room!.announcement,
                        style: TextStyle(color: Colors.white70),
                      ),
                    ),
                  if (session.pk != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                      child: _PkBar(
                        red: session.pk!.redScore,
                        blue: session.pk!.blueScore,
                        endsAt: session.pk!.endsAt,
                        canControl: myMember?.isStaff == true,
                        onAddRed: () => unawaited(
                          controller.addPkPoints('red', 10),
                        ),
                        onAddBlue: () => unawaited(
                          controller.addPkPoints('blue', 10),
                        ),
                        onFinish: () => unawaited(controller.finishPk()),
                      ),
                    ),
                  if (session.error != null)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        session.error!,
                        style: TextStyle(color: scheme.error),
                      ),
                    ),
                  Expanded(
                    flex: 5,
                    child: session.loading && session.seats.isEmpty
                        ? const Center(child: CircularProgressIndicator())
                        : GridView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 4,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                  childAspectRatio: 0.78,
                                ),
                            itemCount: session.seats.length,
                            itemBuilder: (context, index) {
                              final seat = session.seats[index];
                              Future<void> runSeatAction(
                                Future<void> Function() action,
                              ) async {
                                try {
                                  await action();
                                } on Object catch (error) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          friendlyRoomError(error),
                                        ),
                                      ),
                                    );
                                  }
                                }
                              }

                              return _SeatTile(
                                seat: seat,
                                isMine: seat.userId == me,
                                canModerate: myMember?.isStaff == true,
                                onTap: () async {
                                  await runSeatAction(() async {
                                    if (seat.userId == me) {
                                      await controller.leaveSeat();
                                    } else if (seat.isEmpty && !seat.isLocked) {
                                      await controller.takeSeat(seat.seatIndex);
                                    } else if (myMember?.isStaff == true) {
                                      await controller.setSeatState(
                                        seatIndex: seat.seatIndex,
                                        locked: !seat.isLocked,
                                        muted: seat.isMuted,
                                        clear: seat.userId != null,
                                      );
                                    }
                                  });
                                },
                                onLongPress: myMember?.isStaff != true
                                    ? null
                                    : () async {
                                        await runSeatAction(() async {
                                          await controller.setSeatState(
                                            seatIndex: seat.seatIndex,
                                            locked: !seat.isLocked,
                                            muted: seat.isMuted,
                                            clear: false,
                                          );
                                        });
                                      },
                              );
                            },
                          ),
                  ),
                  if (session.packets.isNotEmpty)
                    SizedBox(
                      height: 56,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        scrollDirection: Axis.horizontal,
                        itemCount: session.packets.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final packet = session.packets[index];
                          return ActionChip(
                            avatar: const Icon(Icons.redeem),
                            label: Text(
                              l10n.claimPacketChip(packet.remainingCount),
                            ),
                            onPressed: () async {
                              try {
                                final amount = await controller.claimPacket(
                                  packet.id,
                                );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        l10n.packetClaimSuccess(amount),
                                      ),
                                    ),
                                  );
                                }
                              } on Object catch (error) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(friendlyRoomError(error)),
                                    ),
                                  );
                                }
                              }
                            },
                          );
                        },
                      ),
                    ),
                  Expanded(
                    flex: 4,
                    child: Container(
                      margin: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.28),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: ListView.builder(
                        itemCount: session.messages.length,
                        itemBuilder: (context, index) {
                          final message = session.messages[index];
                          final name =
                              message.senderName ??
                              (message.isSystem ? l10n.systemLabel : '…');
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: '$name · ',
                                    style: TextStyle(
                                      color: message.isGift
                                          ? AppColors.nightGold
                                          : AppColors.nightTeal,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  TextSpan(
                                    text: message.body,
                                    style: const TextStyle(
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 5,
                          child: Container(
                            height: 40,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(22),
                              color: Colors.black.withValues(alpha: 0.35),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.18),
                              ),
                            ),
                            child: TextField(
                              controller: _chatController,
                              style: const TextStyle(color: Colors.white),
                              decoration: InputDecoration(
                                hintText: l10n.roomChatHint,
                                hintStyle: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.45),
                                ),
                                prefixIcon: Icon(
                                  Icons.chat_bubble_outline,
                                  color: Colors.white.withValues(alpha: 0.7),
                                  size: 18,
                                ),
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                              ),
                              onSubmitted: (value) async {
                                _chatController.clear();
                                try {
                                  await controller.sendChat(value);
                                } on Object catch (error) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          friendlyRoomError(error),
                                        ),
                                      ),
                                    );
                                  }
                                }
                              },
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        _RoomChromeButton(
                          icon: Icons.casino_outlined,
                          onTap: () => unawaited(
                            showRoomGamesSheet(
                              context,
                              ref,
                              roomId: widget.roomId,
                            ),
                          ),
                        ),
                        _RoomChromeButton(
                          icon: Icons.redeem,
                          onTap: () => unawaited(_showPacketSheet()),
                        ),
                        _RoomChromeButton(
                          icon: Icons.more_horiz,
                          onTap: () => unawaited(_showAdminSheet()),
                        ),
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: () => unawaited(_showGiftSheet()),
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const SweepGradient(
                                colors: [
                                  AppColors.nightGold,
                                  AppColors.coral,
                                  AppColors.teal,
                                  AppColors.nightGold,
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.coral.withValues(alpha: 0.45),
                                  blurRadius: 14,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.card_giftcard_rounded,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              GiftFlyTray(gift: session.giftBurst),
              if (session.giftBurst != null)
                GiftBurstOverlay(
                  gift: session.giftBurst!,
                  onDone: controller.clearGiftBurst,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PkBar extends StatelessWidget {
  const _PkBar({
    required this.red,
    required this.blue,
    required this.endsAt,
    required this.canControl,
    required this.onAddRed,
    required this.onAddBlue,
    required this.onFinish,
  });

  final int red;
  final int blue;
  final DateTime endsAt;
  final bool canControl;
  final VoidCallback onAddRed;
  final VoidCallback onAddBlue;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final total = (red + blue).clamp(1, 1 << 30);
    final redRatio = red / total;
    final left = endsAt.difference(DateTime.now()).inSeconds;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                'Kırmızı $red',
                style: const TextStyle(
                  color: AppColors.nightCoral,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                left > 0 ? '${left}s' : 'Bitti',
                style: const TextStyle(color: Colors.white70),
              ),
              const Spacer(),
              Text(
                'Mavi $blue',
                style: const TextStyle(
                  color: AppColors.nightTeal,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: SizedBox(
              height: 10,
              child: Row(
                children: [
                  Expanded(
                    flex: (redRatio * 1000).round().clamp(1, 1000),
                    child: const ColoredBox(color: AppColors.coral),
                  ),
                  Expanded(
                    flex: ((1 - redRatio) * 1000).round().clamp(1, 1000),
                    child: const ColoredBox(color: AppColors.teal),
                  ),
                ],
              ),
            ),
          ),
          if (canControl) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton(onPressed: onAddRed, child: const Text('+10 K')),
                TextButton(onPressed: onAddBlue, child: const Text('+10 M')),
                const Spacer(),
                TextButton(onPressed: onFinish, child: const Text('Bitir')),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _RoomChromeButton extends StatelessWidget {
  const _RoomChromeButton({
    required this.icon,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Ink(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: filled
                    ? const [AppColors.coral, Color(0xFF8A1020)]
                    : const [Color(0xFF3A2418), AppColors.amber],
              ),
              border: Border.all(
                color: AppColors.gold.withValues(alpha: 0.85),
                width: 1.3,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.gold.withValues(alpha: 0.22),
                  blurRadius: 8,
                ),
              ],
            ),
            child: Icon(icon, color: AppColors.nightGold, size: 22),
          ),
        ),
      ),
    );
  }
}

class _SeatTile extends StatelessWidget {
  const _SeatTile({
    required this.seat,
    required this.isMine,
    required this.canModerate,
    required this.onTap,
    this.onLongPress,
  });

  final MicSeat seat;
  final bool isMine;
  final bool canModerate;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final filled = !seat.isEmpty;
    final isThrone = seat.seatIndex <= 1;
    final ring = seat.isLocked
        ? Colors.white24
        : isMine
            ? AppColors.nightGold
            : isThrone
                ? const Color(0xFFFFC107)
                : filled
                    ? AppColors.gold.withValues(alpha: 0.85)
                    : Colors.white24;
    final IconData icon;
    if (seat.isLocked) {
      icon = Icons.lock;
    } else if (filled) {
      icon = Icons.person;
    } else if (isThrone) {
      icon = Icons.chair;
    } else {
      icon = Icons.mic_none;
    }
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      customBorder: const CircleBorder(),
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: isThrone ? 72 : 64,
            height: isThrone ? 72 : 64,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: SweepGradient(
                colors: seat.isLocked
                    ? const [Color(0xFF546E7A), Color(0xFF37474F), Color(0xFF546E7A)]
                    : [
                        ring,
                        isThrone
                            ? const Color(0xFFFF80AB)
                            : AppColors.coral.withValues(alpha: filled ? 0.9 : 0.35),
                        ring,
                      ],
              ),
              boxShadow: [
                if ((filled || isMine || isThrone) && !seat.isLocked)
                  BoxShadow(
                    color: (isThrone ? const Color(0xFFFFC107) : AppColors.gold)
                        .withValues(alpha: 0.4),
                    blurRadius: isThrone ? 16 : 12,
                  ),
              ],
            ),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: seat.isLocked
                    ? const Color(0xFF37474F)
                    : filled
                        ? AppColors.nightPanel
                        : isThrone
                            ? const Color(0xFF3E2723)
                            : AppColors.nightChip,
                border: Border.all(
                  color: Colors.black.withValues(alpha: 0.35),
                ),
              ),
              child: Icon(
                icon,
                color: seat.isMuted
                    ? Colors.white54
                    : seat.isLocked
                        ? Colors.white70
                        : isThrone
                            ? const Color(0xFFFF80AB)
                            : AppColors.nightGold,
                size: isThrone ? 30 : 24,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            filled
                ? (seat.displayName ?? 'NO.${seat.seatIndex + 1}')
                : 'NO.${seat.seatIndex + 1}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: isThrone ? const Color(0xFFFFC107) : Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (seat.isMuted)
            const Icon(Icons.volume_off, size: 12, color: Colors.white70),
          if (canModerate && filled)
            const Icon(Icons.more_horiz, size: 12, color: Colors.white54),
        ],
      ),
    );
  }
}
