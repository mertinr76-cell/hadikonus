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
import 'package:hadikonus/features/rooms/presentation/widgets/mic_layout_sheet.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/mic_stage.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/pk_start_sheet.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/room_theme_sheet.dart';
import 'package:hadikonus/features/rooms/room_look.dart';
import 'package:hadikonus/features/social/data/social_models.dart';
import 'package:hadikonus/l10n/generated/app_localizations.dart';

class RoomScreen extends ConsumerStatefulWidget {
  const RoomScreen({super.key, required this.roomId});

  final String roomId;

  @override
  ConsumerState<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends ConsumerState<RoomScreen> {
  final _chatController = TextEditingController();
  final _chatFocus = FocusNode();
  String? _winnerShownFor;

  @override
  void dispose() {
    _chatController.dispose();
    _chatFocus.dispose();
    super.dispose();
  }

  Future<void> _openPkStart() {
    final session = ref.read(roomSessionProvider(widget.roomId));
    return showPkStartSheet(
      context,
      ref,
      roomId: widget.roomId,
      members: session.members,
    );
  }

  void _maybeShowPkWinner(PkMatch? previous, PkMatch? next) {
    if (previous == null || previous.status != 'live') {
      return;
    }
    if (next != null && next.status == 'live') {
      return;
    }
    if (_winnerShownFor == previous.id) {
      return;
    }
    _winnerShownFor = previous.id;
    final redName =
        ref.read(roomSessionProvider(widget.roomId)).memberFor(previous.redUserId)
                ?.displayName ??
            'Kırmızı';
    final blueName =
        ref.read(roomSessionProvider(widget.roomId)).memberFor(previous.blueUserId)
                ?.displayName ??
            'Mavi';
    String title;
    if (previous.redScore > previous.blueScore) {
      title = '$redName kazandı!';
    } else if (previous.blueScore > previous.redScore) {
      title = '$blueName kazandı!';
    } else {
      title = 'Berabere';
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: const Color(0xFF1A1A22),
          title: const Text(
            'VS',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFFFFC94A),
              fontWeight: FontWeight.w900,
              fontSize: 28,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '$redName ${previous.redScore}  —  ${previous.blueScore} $blueName',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tamam'),
            ),
          ],
        ),
      );
    });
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

  Future<void> _showMicLayoutSheet() async {
    final session = ref.read(roomSessionProvider(widget.roomId));
    final room = session.room;
    final me = ref.read(authUserProvider)?.id;
    if (room == null || me == null || room.ownerId != me) {
      return;
    }
    final wallet = ref.read(myWalletProvider).value;
    final picked = await MicLayoutSheet.show(
      context: context,
      current: room.micLayout,
      throneUnlocked: room.throneUnlocked,
      coinBalance: wallet?.coins ?? 0,
    );
    if (picked == null || !mounted || picked == room.micLayout) {
      return;
    }
    if (picked == 'throne' && !room.throneUnlocked) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Tahtlı mik düzeni'),
          content: const Text(
            'Üste 2 taht + alta 10 mik. İlk açılış 7000 jeton. Onaylıyor musun?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('7000 öde'),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) {
        return;
      }
    }
    try {
      await ref
          .read(roomSessionProvider(widget.roomId).notifier)
          .setMicLayout(picked);
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyRoomError(error))),
        );
      }
    }
  }

  Future<void> _handleSeatTap({
    required MicSeat seat,
    required bool isStaff,
    required bool onMic,
    required String? me,
  }) async {
    final controller = ref.read(roomSessionProvider(widget.roomId).notifier);

    Future<void> run(Future<void> Function() action) async {
      try {
        await action();
      } on Object catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(friendlyRoomError(error))),
          );
        }
      }
    }

    if (seat.userId == me) {
      final leave = await showModalBottomSheet<bool>(
        context: context,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text(
                  'Mike çık',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                onTap: () => Navigator.pop(context, true),
              ),
              const Divider(height: 1),
              ListTile(
                title: const Text('Vazgeç', textAlign: TextAlign.center),
                onTap: () => Navigator.pop(context, false),
              ),
            ],
          ),
        ),
      );
      if (leave == true && mounted) {
        await run(controller.leaveSeat);
      }
      return;
    }

    if (isStaff && seat.isEmpty) {
      final action = await showModalBottomSheet<String>(
        context: context,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(
                  seat.isLocked ? 'Mik kilit aç' : 'Mik kilitle',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                onTap: () => Navigator.pop(
                  context,
                  seat.isLocked ? 'unlock' : 'lock',
                ),
              ),
              if (!seat.isLocked) ...[
                const Divider(height: 1),
                ListTile(
                  title: const Text(
                    'Mik aç',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  onTap: () => Navigator.pop(context, 'sit'),
                ),
              ],
              const Divider(height: 1),
              ListTile(
                title: const Text('Vazgeç', textAlign: TextAlign.center),
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      );
      if (action == null || !mounted) {
        return;
      }
      await run(() async {
        switch (action) {
          case 'lock':
            await controller.setSeatState(
              seatIndex: seat.seatIndex,
              locked: true,
              muted: seat.isMuted,
              clear: true,
            );
          case 'unlock':
            await controller.setSeatState(
              seatIndex: seat.seatIndex,
              locked: false,
              muted: seat.isMuted,
              clear: false,
            );
          case 'sit':
            await controller.takeSeat(seat.seatIndex);
        }
      });
      return;
    }

    if (seat.isEmpty && !seat.isLocked) {
      if (onMic) {
        final ok = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Mik değiştir?'),
            content: Text('NO.${seat.seatIndex + 1} mikine geçmek istiyor musun?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Vazgeç'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Değiştir'),
              ),
            ],
          ),
        );
        if (ok == true && mounted) {
          await run(() => controller.takeSeat(seat.seatIndex));
        }
        return;
      }
      final take = await showModalBottomSheet<bool>(
        context: context,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text(
                  'Mik aç',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                onTap: () => Navigator.pop(context, true),
              ),
              const Divider(height: 1),
              ListTile(
                title: const Text('Vazgeç', textAlign: TextAlign.center),
                onTap: () => Navigator.pop(context, false),
              ),
            ],
          ),
        ),
      );
      if (take == true && mounted) {
        await run(() => controller.takeSeat(seat.seatIndex));
      }
      return;
    }

    if (isStaff && !seat.isEmpty) {
      await run(
        () => controller.setSeatState(
          seatIndex: seat.seatIndex,
          locked: seat.isLocked,
          muted: seat.isMuted,
          clear: true,
        ),
      );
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
                subtitle: const Text('20 altın · hediye skor'),
                onTap: () async {
                  Navigator.pop(context);
                  await _openPkStart();
                },
              ),
              if (myRole.isOwner) ...[
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.grid_view_rounded),
                  title: const Text('Oda türü'),
                  subtitle: const Text('5 / 10 / 15 / 20 mik + taht'),
                  onTap: () async {
                    Navigator.pop(context);
                    await _showMicLayoutSheet();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.palette_outlined),
                  title: Text(l10n.changeRoomLook),
                  onTap: () async {
                    Navigator.pop(context);
                    await _showThemeSheet();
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

  Future<void> _showThemeSheet() async {
    final room = ref.read(roomSessionProvider(widget.roomId)).room;
    final picked = await RoomThemeSheet.show(
      context: context,
      current: room?.backgroundKey ?? 'raven',
    );
    if (picked == null || !mounted) {
      return;
    }
    try {
      await ref
          .read(roomSessionProvider(widget.roomId).notifier)
          .updateLook(
            backgroundKey: picked,
            musicUrl: room?.musicUrl,
          );
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyRoomError(error))),
        );
      }
    }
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
    ref.listen<RoomSessionState>(roomSessionProvider(widget.roomId), (
      previous,
      next,
    ) {
      _maybeShowPkWinner(previous?.pk, next.pk);
    });
    final session = ref.watch(roomSessionProvider(widget.roomId));
    final controller = ref.read(roomSessionProvider(widget.roomId).notifier);
    final me = ref.watch(authUserProvider)?.id;
    final myMember = session.memberFor(me);
    final scheme = Theme.of(context).colorScheme;
    final pk = session.pk;

    final lookColors = RoomLook.colorsFor(session.room?.backgroundKey);
    final themeAsset = RoomLook.assetFor(session.room?.backgroundKey);

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: lookColors,
          ),
          image: themeAsset == null
              ? null
              : DecorationImage(
                  image: AssetImage(themeAsset),
                  fit: BoxFit.cover,
                  colorFilter: ColorFilter.mode(
                    Colors.black.withValues(alpha: 0.35),
                    BlendMode.darken,
                  ),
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
                                        session.room?.displayId != null
                                            ? 'ID ${session.room!.displayId}'
                                            : (session.voiceJoined
                                                  ? (session.voiceBroadcasting
                                                        ? l10n.voiceOnMic
                                                        : l10n.voiceListening)
                                                  : l10n.voiceOffline),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppColors.nightGold,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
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
                        if (myMember?.isStaff == true)
                          IconButton(
                            tooltip: 'Oda teması',
                            onPressed: () => unawaited(_showThemeSheet()),
                            icon: const Icon(
                              Icons.wallpaper_rounded,
                              color: AppColors.nightGold,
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
                  if (pk != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                      child: _PkBar(
                        match: pk,
                        redName:
                            session.memberFor(pk.redUserId)?.displayName ??
                            'Kırmızı',
                        blueName:
                            session.memberFor(pk.blueUserId)?.displayName ??
                            'Bekleniyor',
                        myUserId: me,
                        canControl: myMember?.isStaff == true,
                        onJoin: () => unawaited(() async {
                          try {
                            await controller.joinPk();
                          } on Object catch (error) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(friendlyRoomError(error)),
                                ),
                              );
                            }
                          }
                        }()),
                        onFinish: () => unawaited(controller.finishPk()),
                        onExpired: () => unawaited(controller.finishPk()),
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
                        : SingleChildScrollView(
                            child: MicStage(
                              layout: session.room?.micLayout ?? 'ten',
                              seats: session.seats,
                              myUserId: me,
                              canModerate: myMember?.isStaff == true,
                              onSeatTap: (seat) => unawaited(
                                _handleSeatTap(
                                  seat: seat,
                                  isStaff: myMember?.isStaff == true,
                                  onMic: session.seats.any(
                                    (s) => s.userId == me,
                                  ),
                                  me: me,
                                ),
                              ),
                            ),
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
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Container(
                                      height: 40,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(22),
                                        color: Colors.black.withValues(
                                          alpha: 0.35,
                                        ),
                                        border: Border.all(
                                          color: Colors.white.withValues(
                                            alpha: 0.18,
                                          ),
                                        ),
                                      ),
                                      child: TextField(
                                        controller: _chatController,
                                        focusNode: _chatFocus,
                                        style: const TextStyle(
                                          color: Colors.white,
                                        ),
                                        decoration: InputDecoration(
                                          hintText: l10n.roomChatHint,
                                          hintStyle: TextStyle(
                                            color: Colors.white.withValues(
                                              alpha: 0.45,
                                            ),
                                          ),
                                          prefixIcon: Icon(
                                            Icons.chat_bubble_outline,
                                            color: Colors.white.withValues(
                                              alpha: 0.7,
                                            ),
                                            size: 18,
                                          ),
                                          border: InputBorder.none,
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
                                        ),
                                        onSubmitted: (value) async {
                                          _chatController.clear();
                                          try {
                                            await controller.sendChat(value);
                                          } on Object catch (error) {
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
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
                                  const SizedBox(width: 8),
                                  _GlassCircleButton(
                                    icon: session.localMuted
                                        ? Icons.mic_off
                                        : Icons.mic,
                                    onTap: () => unawaited(
                                      controller.toggleLocalMute(),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  _GlassCircleButton(
                                    icon: Icons.chat_bubble_outline,
                                    onTap: () => _chatFocus.requestFocus(),
                                  ),
                                  const SizedBox(width: 8),
                                  _GlassCircleButton(
                                    icon: Icons.volume_up_outlined,
                                    onTap: () {},
                                  ),
                                  const SizedBox(width: 8),
                                  _GlassCircleButton(
                                    icon: Icons.emoji_emotions_outlined,
                                    onTap: () {},
                                  ),
                                  const SizedBox(width: 8),
                                  _GlassCircleButton(
                                    icon: Icons.notifications_none,
                                    onTap: () =>
                                        unawaited(_showPacketSheet()),
                                  ),
                                  const SizedBox(width: 8),
                                  _GlassCircleButton(
                                    icon: Icons.apps,
                                    onTap: () =>
                                        unawaited(_showAdminSheet()),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _AccentCircleButton(
                              onTap: () => unawaited(
                                showRoomGamesSheet(
                                  context,
                                  ref,
                                  roomId: widget.roomId,
                                ),
                              ),
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFF9C27B0), Color(0xFFE91E63)],
                              ),
                              child: const Icon(
                                Icons.sports_esports,
                                color: Colors.white,
                                size: 26,
                              ),
                            ),
                            const SizedBox(height: 10),
                            _AccentCircleButton(
                              onTap: () => unawaited(_showGiftSheet()),
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFF26C6DA), Color(0xFF00897B)],
                              ),
                              child: const Icon(
                                Icons.card_giftcard_rounded,
                                color: Colors.white,
                                size: 26,
                              ),
                            ),
                          ],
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

class _PkBar extends StatefulWidget {
  const _PkBar({
    required this.match,
    required this.redName,
    required this.blueName,
    required this.myUserId,
    required this.canControl,
    required this.onJoin,
    required this.onFinish,
    required this.onExpired,
  });

  final PkMatch match;
  final String redName;
  final String blueName;
  final String? myUserId;
  final bool canControl;
  final VoidCallback onJoin;
  final VoidCallback onFinish;
  final VoidCallback onExpired;

  @override
  State<_PkBar> createState() => _PkBarState();
}

class _PkBarState extends State<_PkBar> {
  Timer? _tick;
  int _left = 0;
  bool _expireFired = false;

  @override
  void initState() {
    super.initState();
    _syncLeft();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      _syncLeft();
    });
  }

  @override
  void didUpdateWidget(covariant _PkBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.match.id != widget.match.id ||
        oldWidget.match.endsAt != widget.match.endsAt) {
      _expireFired = false;
      _syncLeft();
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  void _syncLeft() {
    final left =
        widget.match.endsAt.difference(DateTime.now()).inSeconds;
    if (!mounted) {
      return;
    }
    setState(() => _left = left);
    if (left <= 0 && !_expireFired) {
      _expireFired = true;
      widget.onExpired();
    }
  }

  String get _clock {
    if (_left <= 0) {
      return '00:00';
    }
    final m = (_left ~/ 60).toString().padLeft(2, '0');
    final s = (_left % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final red = widget.match.redScore;
    final blue = widget.match.blueScore;
    final total = (red + blue).clamp(1, 1 << 30);
    final redRatio = red / total;
    final awaiting = widget.match.awaitingOpponent;
    final canJoin = awaiting &&
        widget.myUserId != null &&
        widget.myUserId != widget.match.redUserId &&
        widget.myUserId != widget.match.starterId;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xCC1A237E), Color(0xCC880E4F)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        children: [
          if (awaiting)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF1565C0).withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'PK ${widget.redName} başlattı, kim katılacak?',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: const Color(0xFF2979FF),
                      child: Text(
                        widget.redName.isEmpty
                            ? 'K'
                            : widget.redName.substring(0, 1),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.redName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  const Text(
                    'VS',
                    style: TextStyle(
                      color: Color(0xFFFFC94A),
                      fontWeight: FontWeight.w900,
                      fontSize: 22,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      _clock,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: awaiting
                          ? Colors.white24
                          : const Color(0xFFFF5252),
                      child: Text(
                        awaiting
                            ? '?'
                            : (widget.blueName.isEmpty
                                ? 'M'
                                : widget.blueName.substring(0, 1)),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.blueName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: SizedBox(
              height: 22,
              child: Stack(
                children: [
                  Row(
                    children: [
                      Expanded(
                        flex: (redRatio * 1000).round().clamp(1, 1000),
                        child: const ColoredBox(color: Color(0xFF2979FF)),
                      ),
                      Expanded(
                        flex: ((1 - redRatio) * 1000).round().clamp(1, 1000),
                        child: const ColoredBox(color: Color(0xFFFF5252)),
                      ),
                    ],
                  ),
                  Positioned.fill(
                    child: Row(
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: Text(
                              '$red',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Text(
                              '$blue',
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (canJoin || widget.canControl) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                if (canJoin)
                  Expanded(
                    child: FilledButton(
                      onPressed: widget.onJoin,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF2ECC71),
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Katıl'),
                    ),
                  ),
                if (canJoin && widget.canControl) const SizedBox(width: 8),
                if (widget.canControl)
                  TextButton(
                    onPressed: widget.onFinish,
                    child: const Text(
                      'Bitir',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _GlassCircleButton extends StatelessWidget {
  const _GlassCircleButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Ink(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.black.withValues(alpha: 0.45),
            border: Border.all(color: Colors.white24),
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      ),
    );
  }
}

class _AccentCircleButton extends StatelessWidget {
  const _AccentCircleButton({
    required this.onTap,
    required this.gradient,
    required this.child,
  });

  final VoidCallback onTap;
  final Gradient gradient;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Ink(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: gradient,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 10,
              ),
            ],
          ),
          child: Center(child: child),
        ),
      ),
    );
  }
}

