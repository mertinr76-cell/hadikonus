import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/routing/routes.dart';
import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/features/auth/presentation/auth_controller.dart';
import 'package:hadikonus/features/games/presentation/room_casino_panel.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/room_atmosphere_overlay.dart';
import 'package:hadikonus/features/profile/data/gender.dart';
import 'package:hadikonus/features/profile/data/profile_models.dart';
import 'package:hadikonus/features/profile/data/profile_repository.dart';
import 'package:hadikonus/features/profile/presentation/widgets/level_pills.dart';
import 'package:hadikonus/features/rooms/data/room_models.dart';
import 'package:hadikonus/features/rooms/data/rooms_repository.dart';
import 'package:hadikonus/features/rooms/presentation/room_controller.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/gift_burst_overlay.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/gift_fly_tray.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/gift_panel_sheet.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/mic_layout_sheet.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/mic_stage.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/pk_bottom_bar.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/pk_start_sheet.dart';
import 'package:hadikonus/features/home/data/room_history_store.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/room_member_card_sheet.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/room_share_sheet.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/room_theme_sheet.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/room_trophy_sheet.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/seat_action_sheet.dart';
import 'package:hadikonus/features/rooms/room_look.dart';
import 'package:hadikonus/features/social/data/social_models.dart';
import 'package:hadikonus/features/social/data/social_repository.dart';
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
  int _chatTab = 0; // 0 tüm, 1 sohbet, 2 hediye
  bool _composerOpen = false;
  bool _mentionOpen = false;
  String _mentionQuery = '';
  bool _casinoOpen = false;

  @override
  void initState() {
    super.initState();
    _chatController.addListener(_onChatTextChanged);
  }

  @override
  void dispose() {
    _chatController.removeListener(_onChatTextChanged);
    _chatController.dispose();
    _chatFocus.dispose();
    super.dispose();
  }

  void _onChatTextChanged() {
    final text = _chatController.text;
    final cursor = _chatController.selection.baseOffset;
    if (cursor < 0 || cursor > text.length) {
      if (_mentionOpen) {
        setState(() => _mentionOpen = false);
      }
      return;
    }
    final before = text.substring(0, cursor);
    final at = before.lastIndexOf('@');
    if (at < 0) {
      if (_mentionOpen) {
        setState(() => _mentionOpen = false);
      }
      return;
    }
    if (at > 0) {
      final prev = before[at - 1];
      if (prev.trim().isNotEmpty && prev != '(') {
        if (_mentionOpen) {
          setState(() => _mentionOpen = false);
        }
        return;
      }
    }
    final query = before.substring(at + 1);
    if (query.contains(' ') || query.contains('\n')) {
      if (_mentionOpen) {
        setState(() => _mentionOpen = false);
      }
      return;
    }
    setState(() {
      _mentionOpen = true;
      _mentionQuery = query.toLowerCase();
    });
  }

  void _insertMention(RoomMember member) {
    final name = (member.displayName ?? 'üye').trim();
    if (name.isEmpty) {
      return;
    }
    final text = _chatController.text;
    final cursor = _chatController.selection.baseOffset.clamp(0, text.length);
    final before = text.substring(0, cursor);
    final after = text.substring(cursor);
    final at = before.lastIndexOf('@');
    final prefix = at >= 0 ? before.substring(0, at) : before;
    final inserted = '$prefix@$name ';
    _chatController.value = TextEditingValue(
      text: '$inserted$after',
      selection: TextSelection.collapsed(offset: inserted.length),
    );
    setState(() {
      _composerOpen = true;
      _mentionOpen = false;
    });
    _chatFocus.requestFocus();
  }

  void _mentionMember({
    required String userId,
    String? displayName,
  }) {
    final session = ref.read(roomSessionProvider(widget.roomId));
    RoomMember? member;
    for (final m in session.members) {
      if (m.userId == userId) {
        member = m;
        break;
      }
    }
    member ??= RoomMember(
      roomId: widget.roomId,
      userId: userId,
      role: 'member',
      isMuted: false,
      displayName: displayName,
    );
    setState(() => _composerOpen = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final name = (member!.displayName ?? 'üye').trim();
      final current = _chatController.text;
      final needsSpace =
          current.isNotEmpty && !current.endsWith(' ') && !current.endsWith('\n');
      final addition = '${needsSpace ? ' ' : ''}@$name ';
      final next = '$current$addition';
      _chatController.value = TextEditingValue(
        text: next,
        selection: TextSelection.collapsed(offset: next.length),
      );
      _chatFocus.requestFocus();
      setState(() => _mentionOpen = false);
    });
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
    final noContest = previous.blueUserId == null;
    final String title;
    final String? subtitle;
    if (noContest) {
      title = 'PK süresi doldu';
      subtitle = null;
    } else if (previous.redScore > previous.blueScore) {
      title = '$redName kazandı!';
      subtitle = '$redName ${previous.redScore}  —  ${previous.blueScore} $blueName';
    } else if (previous.blueScore > previous.redScore) {
      title = '$blueName kazandı!';
      subtitle = '$redName ${previous.redScore}  —  ${previous.blueScore} $blueName';
    } else {
      title = 'Berabere';
      subtitle = '$redName ${previous.redScore}  —  ${previous.blueScore} $blueName';
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: const Color(0xFF1A1A22),
          title: Text(
            noContest ? 'PK' : 'VS',
            textAlign: TextAlign.center,
            style: const TextStyle(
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
              if (subtitle != null) ...[
                const SizedBox(height: 12),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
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

  Future<void> _showToolsSheet() async {
    final session = ref.read(roomSessionProvider(widget.roomId));
    final me = ref.read(authUserProvider)?.id;
    final myRole = session.memberFor(me);
    final isStaff = myRole?.isStaff == true;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF1A1A22),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.sports_mma, color: Color(0xFFFFC94A)),
                  title: const Text(
                    'PK Maçı',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    session.pk != null
                        ? 'Şu an canlı bir PK var'
                        : '20 altın · hediye skor',
                    style: const TextStyle(color: Colors.white54),
                  ),
                  enabled: session.pk == null,
                  onTap: () async {
                    Navigator.pop(context);
                    await _openPkStart();
                  },
                ),
                if (isStaff)
                  ListTile(
                    leading: const Icon(Icons.delete_sweep_outlined, color: Colors.white70),
                    title: const Text(
                      'Sohbet panelini sil',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text(
                      'Odadaki tüm sohbet mesajlarını temizle',
                      style: TextStyle(color: Colors.white54),
                    ),
                    onTap: () async {
                      Navigator.pop(context);
                      final ok = await showDialog<bool>(
                        context: this.context,
                        builder: (ctx) => AlertDialog(
                          backgroundColor: const Color(0xFF1A1024),
                          title: const Text(
                            'Sohbeti sil',
                            style: TextStyle(color: Colors.white),
                          ),
                          content: const Text(
                            'Bu odadaki sohbet paneli herkes için temizlensin mi?',
                            style: TextStyle(color: Colors.white70),
                          ),
                          actionsPadding: const EdgeInsets.fromLTRB(
                            16,
                            0,
                            16,
                            16,
                          ),
                          actions: [
                            Row(
                              children: [
                                Expanded(
                                  child: SizedBox(
                                    height: 48,
                                    child: FilledButton(
                                      onPressed: () =>
                                          Navigator.pop(ctx, false),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: Colors.white
                                            .withValues(alpha: 0.14),
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          side: const BorderSide(
                                            color: Colors.white38,
                                          ),
                                        ),
                                      ),
                                      child: const Text(
                                        'Vazgeç',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: SizedBox(
                                    height: 48,
                                    child: FilledButton(
                                      onPressed: () =>
                                          Navigator.pop(ctx, true),
                                      style: FilledButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFFFF2D55),
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                      ),
                                      child: const Text(
                                        'Sil',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                      if (ok != true || !mounted) {
                        return;
                      }
                      try {
                        await ref
                            .read(roomSessionProvider(widget.roomId).notifier)
                            .clearChatPanel();
                        if (mounted) {
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            const SnackBar(content: Text('Sohbet paneli temizlendi.')),
                          );
                        }
                      } on Object catch (error) {
                        if (mounted) {
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(content: Text(friendlyRoomError(error))),
                          );
                        }
                      }
                    },
                  ),
                ListTile(
                  leading: const Icon(
                    Icons.settings_suggest_rounded,
                    color: Color(0xFF80D8FF),
                  ),
                  title: const Text(
                    'Oda ayarları',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  subtitle: Text(
                    isStaff
                        ? 'Tür, tema, şifre, üye yönetimi'
                        : 'Oda bilgisi',
                    style: const TextStyle(color: Colors.white54),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    unawaited(_showRoomSettingsSheet());
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showRoomSettingsSheet() async {
    final session = ref.read(roomSessionProvider(widget.roomId));
    final me = ref.read(authUserProvider)?.id;
    final myRole = session.memberFor(me);
    final isStaff = myRole?.isStaff == true;
    final isOwner = myRole?.isOwner == true;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF141820),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 20),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  'Oda ayarları',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.info_outline, color: Colors.white70),
                title: Text(
                  session.room?.title ?? 'Oda',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                subtitle: Text(
                  session.room?.displayId != null
                      ? 'ID:${session.room!.displayId}'
                      : 'Oda bilgisi',
                  style: const TextStyle(color: Colors.white54),
                ),
              ),
              if (isStaff) ...[
                const Divider(color: Colors.white12),
                ListTile(
                  leading: const Icon(
                    Icons.campaign_rounded,
                    color: Color(0xFFFFD54F),
                  ),
                  title: const Text(
                    'Oda duyurusu',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    (session.room?.announcement.isNotEmpty == true)
                        ? session.room!.announcement
                        : 'Duyuru yaz',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white54),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    unawaited(_editRoomAnnouncement());
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.account_box_rounded,
                    color: Color(0xFF69F0AE),
                  ),
                  title: const Text(
                    'Oda profili',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: const Text(
                    'Kapak / oda fotoğrafı',
                    style: TextStyle(color: Colors.white54),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    unawaited(_editRoomCover());
                  },
                ),
                if (isOwner)
                  ListTile(
                    leading: const Icon(
                      Icons.grid_view_rounded,
                      color: Color(0xFFFFD54F),
                    ),
                    title: const Text(
                      'Oda türü',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: const Text(
                      'Kral / VIP / özel + klasik mik',
                      style: TextStyle(color: Colors.white54),
                    ),
                    onTap: () async {
                      Navigator.pop(context);
                      await _showMicLayoutSheet();
                    },
                  ),
                ListTile(
                  leading: const Icon(
                    Icons.wallpaper_rounded,
                    color: Color(0xFFCE93D8),
                  ),
                  title: const Text(
                    'Oda teması',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onTap: () async {
                    Navigator.pop(context);
                    await _showThemeSheet();
                  },
                ),
                if (isOwner)
                  ListTile(
                    leading: const Icon(
                      Icons.lock_outline,
                      color: Color(0xFF80D8FF),
                    ),
                    title: const Text(
                      'Oda şifresi',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onTap: () async {
                      Navigator.pop(context);
                      await _setPassword();
                    },
                  ),
                ListTile(
                  leading: const Icon(
                    Icons.admin_panel_settings_outlined,
                    color: Color(0xFFFF8A65),
                  ),
                  title: const Text(
                    'Üye yönetimi',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    '${session.members.length} üye',
                    style: const TextStyle(color: Colors.white54),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    unawaited(_showAdminSheet());
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Future<void> _leave() async {
    final controller = ref.read(roomSessionProvider(widget.roomId).notifier);
    try {
      await controller.leave();
    } on Object {
      // Ayrılma hatası olsa bile geri dön.
    }
    if (mounted) {
      context.go(AppRoutes.home);
    }
  }

  Future<void> _showPowerSheet() async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF1A1A22),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.picture_in_picture_alt_rounded,
                      color: Color(0xFFFFC94A)),
                  title: const Text(
                    'Odayı küçült',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: const Text(
                    'Odadan çıkmadan uygulamada gez',
                    style: TextStyle(color: Colors.white54),
                  ),
                  onTap: () => Navigator.pop(context, 'minimize'),
                ),
                ListTile(
                  leading: const Icon(Icons.logout_rounded, color: Colors.white70),
                  title: const Text(
                    'Odadan çık',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onTap: () => Navigator.pop(context, 'leave'),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (!mounted || action == null) {
      return;
    }
    final controller = ref.read(roomSessionProvider(widget.roomId).notifier);
    if (action == 'minimize') {
      controller.minimizeToPip();
      context.go(AppRoutes.home);
      return;
    }
    await _leave();
  }

  Future<void> _showMicLayoutSheet() async {
    final session = ref.read(roomSessionProvider(widget.roomId));
    final room = session.room;
    final me = ref.read(authUserProvider)?.id;
    if (room == null || me == null || room.ownerId != me) {
      return;
    }
    // Güncel bakiye — stale/null FutureProvider.value 0 göstermesin.
    ref.invalidate(myWalletProvider);
    WalletBalances? wallet;
    try {
      wallet = await ref.read(myWalletProvider.future);
    } on Object {
      wallet = ref.read(myWalletProvider).value;
    }
    if (!mounted) {
      return;
    }
    final picked = await MicLayoutSheet.show(
      context: context,
      current: room.micLayout,
      throneUnlocked: room.throneUnlocked,
      vipUnlocked: room.vipUnlocked,
      specialUnlocked: room.specialUnlocked,
      coinBalance: wallet?.coins ?? 0,
    );
    if (picked == null || !mounted || picked == room.micLayout) {
      return;
    }
    final unlock = switch (picked) {
      'throne' when !room.throneUnlocked => (
          title: 'Kral koltuk',
          body: '2 kral koltuk + 10 mik. İlk açılış 7000 jeton.',
          price: 7000,
        ),
      'vip' when !room.vipUnlocked => (
          title: 'VIP mik',
          body: '2 VIP + 6 mik. İlk açılış 3000 jeton.',
          price: 3000,
        ),
      'special' when !room.specialUnlocked => (
          title: 'Özel mik',
          body: '10 kral koltuk arayüzü. İlk açılış 2000 jeton.',
          price: 2000,
        ),
      _ => null,
    };
    if (unlock != null) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(unlock.title),
          content: Text('${unlock.body} Onaylıyor musun?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text('${unlock.price} öde'),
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
    final isOwnSeat = seat.userId != null && seat.userId == me;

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

    // Başkasının dolu koltuğu → profil kartı
    if (!seat.isEmpty && !isOwnSeat) {
      await showRoomMemberCardSheet(
        context: context,
        ref: ref,
        userId: seat.userId!,
        fallbackName: seat.displayName,
        fallbackAvatar: seat.avatarUrl,
        onGift: () => unawaited(_showGiftSheet()),
        onFollowRoom: () => unawaited(
          ref.read(roomHistoryStoreProvider).toggleFollow(widget.roomId),
        ),
        onMention: () => _mentionMember(
          userId: seat.userId!,
          displayName: seat.displayName,
        ),
      );
      return;
    }

    // Kilitli boş koltuk + üye: işlem yok
    if (seat.isEmpty && seat.isLocked && !isStaff) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bu koltuk kilitli')),
        );
      }
      return;
    }

    final action = await showSeatActionSheet(
      context: context,
      seat: seat,
      isStaff: isStaff,
      onMic: onMic,
      isOwnSeat: isOwnSeat,
    );
    if (action == null || action == SeatAction.cancel || !mounted) {
      return;
    }

    await run(() async {
      switch (action) {
        case SeatAction.sit:
          await controller.takeSeat(seat.seatIndex);
        case SeatAction.leave:
          await controller.leaveSeat();
        case SeatAction.toggleMute:
          await controller.setSeatState(
            seatIndex: seat.seatIndex,
            locked: seat.isLocked,
            muted: !seat.isMuted,
            clear: false,
          );
        case SeatAction.toggleLock:
          await controller.setSeatState(
            seatIndex: seat.seatIndex,
            locked: !seat.isLocked,
            muted: seat.isMuted,
            clear: !seat.isLocked && seat.userId != null,
          );
        case SeatAction.cancel:
          break;
      }
    });
  }

  Future<void> _showGiftSheet() async {
    final session = ref.read(roomSessionProvider(widget.roomId));
    final gifts = ref.read(giftCatalogProvider).value ?? const [];
    final me = ref.read(authUserProvider)?.id;
    final wallet = ref.read(myWalletProvider).value;
    // Kendine hediye dahil — yalnızken de panel açılsın.
    final receivers = <RoomMember>[
      for (final member in session.members)
        if (member.userId == me)
          RoomMember(
            roomId: member.roomId,
            userId: member.userId,
            role: member.role,
            isMuted: member.isMuted,
            displayName: 'Kendim',
            avatarUrl: member.avatarUrl,
          )
        else
          member,
    ];
    if (gifts.isEmpty) {
      return;
    }
    if (receivers.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Alıcı bulunamadı')),
        );
      }
      return;
    }

    RoomMember? meReceiver;
    for (final m in receivers) {
      if (m.userId == me) {
        meReceiver = m;
        break;
      }
    }
    final picked = await GiftPanelSheet.show(
      context: context,
      gifts: gifts,
      receivers: receivers,
      initialReceiver: meReceiver ?? receivers.first,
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
      unawaited(HapticFeedback.mediumImpact());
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
              if (myRole.isOwner) ...[
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.grid_view_rounded),
                  title: const Text('Oda türü'),
                  subtitle: const Text('Kral / VIP / özel + klasik mik'),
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

  Future<void> _editRoomAnnouncement() async {
    final current =
        ref.read(roomSessionProvider(widget.roomId)).room?.announcement ?? '';
    final controller = TextEditingController(text: current);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF141820),
          title: const Text(
            'Oda duyurusu',
            style: TextStyle(color: Colors.white),
          ),
          content: TextField(
            controller: controller,
            maxLength: 300,
            maxLines: 4,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'Odaya duyuru yaz…',
              hintStyle: TextStyle(color: Colors.white38),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Kaydet'),
            ),
          ],
        );
      },
    );
    final text = controller.text.trim();
    controller.dispose();
    if (ok != true || !mounted) {
      return;
    }
    try {
      await ref
          .read(roomSessionProvider(widget.roomId).notifier)
          .updateRoomProfile(announcement: text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Duyuru güncellendi')),
        );
      }
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyRoomError(error))),
        );
      }
    }
  }

  Future<void> _editRoomCover() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 88,
    );
    if (picked == null || !mounted) {
      return;
    }
    try {
      final bytes = await picked.readAsBytes();
      final name = picked.name.toLowerCase();
      final ext = name.contains('.') ? name.split('.').last : 'jpg';
      final controller =
          ref.read(roomSessionProvider(widget.roomId).notifier);
      final url = await controller.uploadRoomCover(
        bytes: bytes,
        ext: ext,
        mimeType: picked.mimeType,
      );
      if (url == null) {
        throw StateError('Kapak yüklenemedi');
      }
      await controller.updateRoomProfile(coverUrl: url);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Oda profili güncellendi')),
        );
      }
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyRoomError(error))),
        );
      }
    }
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
    final ownerId = session.room?.ownerId;
    final ownerClan = ownerId == null
        ? null
        : ref.watch(familyOfUserProvider(ownerId)).value?.name;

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
              const Positioned.fill(child: RoomAtmosphereOverlay()),
              Column(
                children: [
                  // —— Falla tarzı üst bar ——
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 8, 0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              GestureDetector(
                                onTap: () =>
                                    unawaited(_showRoomSettingsSheet()),
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    gradient: const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        Color(0xFFFFE082),
                                        Color(0xFFFF6B9D),
                                        Color(0xFF7C4DFF),
                                      ],
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFFFF6B9D)
                                            .withValues(alpha: 0.35),
                                        blurRadius: 12,
                                      ),
                                    ],
                                  ),
                                  padding: const EdgeInsets.all(1.6),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(10.5),
                                      color:
                                          Colors.black.withValues(alpha: 0.45),
                                      image: session.room?.coverUrl == null
                                          ? null
                                          : DecorationImage(
                                              image: NetworkImage(
                                                session.room!.coverUrl!,
                                              ),
                                              fit: BoxFit.cover,
                                            ),
                                    ),
                                    child: session.room?.coverUrl == null
                                        ? const Icon(
                                            Icons.graphic_eq_rounded,
                                            color: Colors.white70,
                                            size: 22,
                                          )
                                        : null,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 9,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              gradient: const LinearGradient(
                                                colors: [
                                                  Color(0xFF5C0A1A),
                                                  Color(0xFFB8860B),
                                                  Color(0xFFFFE082),
                                                ],
                                              ),
                                              border: Border.all(
                                                color: const Color(0xFFFFE082)
                                                    .withValues(alpha: 0.65),
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: const Color(0xFFFFD54F)
                                                      .withValues(alpha: 0.28),
                                                  blurRadius: 10,
                                                ),
                                              ],
                                            ),
                                            child: Text(
                                              session.room?.title ??
                                                  l10n.roomTitleFallback,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w900,
                                                fontSize: 12,
                                                letterSpacing: 0.2,
                                              ),
                                            ),
                                          ),
                                        ),
                                        if (ownerClan != null &&
                                            ownerClan.isNotEmpty) ...[
                                          const SizedBox(width: 6),
                                          Flexible(
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                                gradient:
                                                    const LinearGradient(
                                                  colors: [
                                                    Color(0xFF5C0A1A),
                                                    Color(0xFFB8860B),
                                                    Color(0xFFFFE082),
                                                  ],
                                                ),
                                                border: Border.all(
                                                  color: const Color(0xFFFFE082)
                                                      .withValues(alpha: 0.7),
                                                ),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: const Color(
                                                      0xFFFFD54F,
                                                    ).withValues(alpha: 0.3),
                                                    blurRadius: 8,
                                                  ),
                                                ],
                                              ),
                                              child: Text(
                                                '·$ownerClan',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      session.room?.displayId != null
                                          ? 'ID:${session.room!.displayId}'
                                          : 'Oda',
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.85,
                                        ),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _TopIconButton(
                              icon: Icons.ios_share_rounded,
                              onTap: () => unawaited(
                                showRoomShareSheet(
                                  context: context,
                                  ref: ref,
                                  roomId: widget.roomId,
                                  roomTitle: session.room?.title ?? 'Oda',
                                  inviteCode: session.room?.inviteCode,
                                  displayId: session.room?.displayId,
                                ),
                              ),
                            ),
                            _TopIconButton(
                              icon: Icons.power_settings_new,
                              onTap: () => unawaited(_showPowerSheet()),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Share/power’ın hemen altında: kupa + avatarlar + kişi sayısı
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 2, 10, 0),
                    child: Row(
                      children: [
                        InkWell(
                          onTap: () => unawaited(
                            showRoomTrophySheet(
                              context: context,
                              ref: ref,
                              roomId: widget.roomId,
                            ),
                          ),
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 2,
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.emoji_events,
                                  color: Color(0xFFFFC94A),
                                  size: 16,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${session.members.length}',
                                  style: const TextStyle(
                                    color: Color(0xFFFFC94A),
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        _RoomMemberAvatars(
                          members: session.members,
                          roomId: widget.roomId,
                          onGift: () => unawaited(_showGiftSheet()),
                          onMention: (m) => _mentionMember(
                            userId: m.userId,
                            displayName: m.displayName,
                          ),
                        ),
                      ],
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
                  // Mik sahnesi — içeriğe göre yükseklik (boş boşluk bırakma)
                  if (session.loading && session.seats.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else
                    MicStage(
                      layout: session.room?.micLayout ?? 'ten',
                      seats: () {
                        final myG = ref.watch(myGenderProvider).value;
                        if (me == null ||
                            myG == null ||
                            myG == ProfileGender.unspecified) {
                          return session.seats;
                        }
                        return [
                          for (final s in session.seats)
                            if (s.userId == me &&
                                (s.gender == null ||
                                    s.gender == ProfileGender.unspecified))
                              s.copyWith(gender: myG)
                            else
                              s,
                        ];
                      }(),
                      myUserId: me,
                      canModerate: myMember?.isStaff == true,
                      speakingByUserId: session.speakingByUserId,
                      onSeatTap: (seat) => unawaited(
                        _handleSeatTap(
                          seat: seat,
                          isStaff: myMember?.isStaff == true,
                          onMic: session.seats.any((s) => s.userId == me),
                          me: me,
                        ),
                      ),
                    ),
                  // —— Sohbet sekmeleri + feed (miklerin hemen altı) ——
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 2, 58, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              for (final entry in const [
                                (0, 'Tüm'),
                                (1, 'Sohbet'),
                                (2, 'Hediye'),
                              ])
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: GestureDetector(
                                    onTap: () =>
                                        setState(() => _chatTab = entry.$1),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _chatTab == entry.$1
                                            ? Colors.black.withValues(
                                                alpha: 0.55,
                                              )
                                            : Colors.black.withValues(
                                                alpha: 0.22,
                                              ),
                                        borderRadius: BorderRadius.circular(99),
                                        border: Border.all(
                                          color: Colors.white.withValues(
                                            alpha: _chatTab == entry.$1
                                                ? 0.28
                                                : 0.12,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        entry.$2,
                                        style: TextStyle(
                                          color: _chatTab == entry.$1
                                              ? Colors.white
                                              : Colors.white70,
                                          fontWeight: _chatTab == entry.$1
                                              ? FontWeight.w800
                                              : FontWeight.w600,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Expanded(
                            child: ListView(
                              padding: EdgeInsets.zero,
                              children: [
                                if (_chatTab == 0)
                                  const Padding(
                                    padding: EdgeInsets.only(bottom: 8),
                                    child: Text(
                                      'HadiKonuş’a hoş geldiniz, lütfen medenice sohbet edin. '
                                      'Kaba, hileli, yasadışı mesajlar gönderenler banlanacaktır.',
                                      style: TextStyle(
                                        color: Color(0xFF69F0AE),
                                        fontWeight: FontWeight.w600,
                                        fontSize: 11,
                                        height: 1.35,
                                      ),
                                    ),
                                  ),
                                if (_chatTab == 0 &&
                                    session.room?.announcement.isNotEmpty ==
                                        true)
                                  _ChatBubble(
                                    child: Text.rich(
                                      TextSpan(
                                        children: [
                                          const TextSpan(
                                            text: 'Duyuru:\n',
                                            style: TextStyle(
                                              color: Color(0xFF69F0AE),
                                              fontWeight: FontWeight.w800,
                                              fontSize: 11,
                                            ),
                                          ),
                                          TextSpan(
                                            text: session.room!.announcement,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 11,
                                              height: 1.3,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                if (_chatTab == 0 &&
                                    (myMember?.displayName != null ||
                                        me != null))
                                  _ChatBubble(
                                    child: Text.rich(
                                      TextSpan(
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                        ),
                                        children: [
                                          TextSpan(
                                            text:
                                                myMember?.displayName ?? 'Sen',
                                            style: const TextStyle(
                                              color: Color(0xFF69F0AE),
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          const TextSpan(
                                            text: ' odaya hoş geldiniz',
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                for (final message in session.messages)
                                  if (!(message.isSystem &&
                                      message.body.endsWith(
                                        ' odaya hoş geldiniz',
                                      ) &&
                                      message.senderId == me))
                                    if (_chatTab == 0 ||
                                        (_chatTab == 1 &&
                                            !message.isGift &&
                                            !message.isSystem) ||
                                        (_chatTab == 2 && message.isGift))
                                      _roomChatLine(
                                        message: message,
                                        systemLabel: l10n.systemLabel,
                                        onOpenProfile: message.senderId == null
                                            ? null
                                            : () => unawaited(
                                                  showRoomMemberCardSheet(
                                                    context: context,
                                                    ref: ref,
                                                    userId: message.senderId!,
                                                    fallbackName:
                                                        message.senderName,
                                                    fallbackAvatar: message
                                                        .senderAvatarUrl,
                                                    onGift: () => unawaited(
                                                      _showGiftSheet(),
                                                    ),
                                                    onFollowRoom: () =>
                                                        unawaited(
                                                      ref
                                                          .read(
                                                            roomHistoryStoreProvider,
                                                          )
                                                          .toggleFollow(
                                                            widget.roomId,
                                                          ),
                                                    ),
                                                    onMention: () =>
                                                        _mentionMember(
                                                      userId:
                                                          message.senderId!,
                                                      displayName:
                                                          message.senderName,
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
                  if (pk != null)
                    Builder(
                      builder: (context) {
                        final gifts =
                            ref.watch(giftCatalogProvider).asData?.value;
                        String? giftLabel;
                        final giftId = pk.scoreGiftId;
                        if (giftId != null && gifts != null) {
                          for (final g in gifts) {
                            if (g.id == giftId) {
                              giftLabel = g.nameTr;
                              break;
                            }
                          }
                        }
                        return PkBottomBar(
                          match: pk,
                          redName:
                              session.memberFor(pk.redUserId)?.displayName ??
                                  'Kırmızı',
                          blueName:
                              session.memberFor(pk.blueUserId)?.displayName ??
                                  'Bekleniyor',
                          giftLabel: giftLabel,
                          opponentRoomTitle: pk.opponentRoomId == null
                              ? null
                              : 'odalar arası',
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
                        );
                      },
                    ),
                  if (_composerOpen) ...[
                    if (_mentionOpen)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 58, 4),
                        child: _MentionPicker(
                          members: [
                            for (final m in session.members)
                              if (_mentionQuery.isEmpty ||
                                  (m.displayName ?? '')
                                      .toLowerCase()
                                      .contains(_mentionQuery))
                                m,
                          ],
                          onPick: _insertMention,
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 58, 6),
                      child: Container(
                        height: 40,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          color: Colors.black.withValues(alpha: 0.4),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.18),
                          ),
                        ),
                        child: TextField(
                          controller: _chatController,
                          focusNode: _chatFocus,
                          autofocus: true,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: l10n.roomChatHint,
                            hintStyle: TextStyle(
                              color: Colors.white.withValues(alpha: 0.45),
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                          ),
                          onSubmitted: (value) async {
                            _chatController.clear();
                            setState(() {
                              _composerOpen = false;
                              _mentionOpen = false;
                            });
                            try {
                              await controller.sendChat(value);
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
                        ),
                      ),
                    ),
                  ],
                  // —— Alt bar (Falla SS: geniş “Bir şey söyl…” + az ikon + hediye) ——
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              setState(() => _composerOpen = true);
                              _chatFocus.requestFocus();
                            },
                            child: Container(
                              height: 42,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.42),
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.16),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.chat_bubble_outline,
                                    color: Colors.white.withValues(alpha: 0.85),
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Bir şey söyl...',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.55,
                                      ),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _GlassCircleButton(
                          icon: session.speakerMuted
                              ? Icons.volume_off_outlined
                              : Icons.volume_up_outlined,
                          onTap: () =>
                              unawaited(controller.toggleSpeakerMute()),
                        ),
                        const SizedBox(width: 6),
                        _GlassCircleButton(
                          icon: session.localMuted
                              ? Icons.mic_off_rounded
                              : Icons.mic_rounded,
                          onTap: () =>
                              unawaited(controller.toggleLocalMute()),
                        ),
                        const SizedBox(width: 6),
                        _GlassCircleButton(
                          icon: Icons.notifications_none,
                          onTap: () => unawaited(_showPacketSheet()),
                        ),
                        const SizedBox(width: 6),
                        _GlassCircleButton(
                          icon: Icons.apps,
                          onTap: () => unawaited(_showToolsSheet()),
                        ),
                        const SizedBox(width: 8),
                        _AccentCircleButton(
                          onTap: () => unawaited(_showGiftSheet()),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFFFF5AC8),
                              Color(0xFF7C4DFF),
                              Color(0xFF00E676),
                            ],
                          ),
                          child: const Icon(
                            Icons.card_giftcard_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              // Sağ yan oyun kısayolu (sohbet alanı sağında, miklerin altında)
              Positioned(
                right: 8,
                bottom: 108,
                child: Column(
                  children: [
                    if (session.packets.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _AccentCircleButton(
                          onTap: () => unawaited(_showPacketSheet()),
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFB300), Color(0xFFF57C00)],
                          ),
                          child: const Icon(
                            Icons.redeem,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                    _AccentCircleButton(
                      onTap: () => setState(() => _casinoOpen = !_casinoOpen),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF9C27B0), Color(0xFFE91E63)],
                      ),
                      child: Icon(
                        _casinoOpen
                            ? Icons.close
                            : Icons.sports_esports,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                  ],
                ),
              ),
              if (_casinoOpen)
                RoomCasinoPanel(
                  roomId: widget.roomId,
                  onClose: () => setState(() => _casinoOpen = false),
                ),
              GiftFlyTray(event: session.giftBurst),
              if (session.giftBurst != null &&
                  session.giftBurst!.gift.isFullscreen)
                GiftBurstOverlay(
                  gift: session.giftBurst!.gift,
                  onDone: controller.clearGiftBurst,
                ),
            ],
          ),
        ),
      ),
    );
  }
}


Widget _roomChatLine({
  required RoomChatMessage message,
  required String systemLabel,
  VoidCallback? onOpenProfile,
}) {
  final welcomeSuffix = ' odaya hoş geldiniz';
  if (message.isSystem && message.body.endsWith(welcomeSuffix)) {
    final name = message.body.substring(
      0,
      message.body.length - welcomeSuffix.length,
    );
    return _ChatBubble(
      child: Text.rich(
        TextSpan(
          style: const TextStyle(color: Colors.white, fontSize: 12),
          children: [
            const TextSpan(text: ''),
            TextSpan(
              text: name,
              style: const TextStyle(
                color: Color(0xFF69F0AE),
                fontWeight: FontWeight.w800,
              ),
            ),
            const TextSpan(text: ' odaya hoş geldiniz'),
          ],
        ),
      ),
    );
  }

  if (message.isSystem) {
    return _ChatBubble(
      child: Text(
        message.body,
        style: const TextStyle(
          color: Color(0xFF69F0AE),
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  final name = message.senderName ?? systemLabel;
  final avatar = message.senderAvatarUrl;
  return _ChatBubble(
    fancyKey: message.bubbleId,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: onOpenProfile,
          behavior: HitTestBehavior.opaque,
          child: Row(
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: const Color(0xFF5C6BC0),
                backgroundImage:
                    avatar != null && avatar.isNotEmpty ? NetworkImage(avatar) : null,
                child: avatar == null || avatar.isEmpty
                    ? Text(
                        name.isEmpty ? '?' : name.substring(0, 1).toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: message.isGift
                        ? AppColors.nightGold
                        : AppColors.nightTeal,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              LevelPillsRow(
                wealthLevel: message.wealthLevel,
                charmLevel: message.charmLevel,
                activityLevel: message.activityLevel,
                compact: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text.rich(TextSpan(children: _mentionSpans(message.body))),
      ],
    ),
  );
}

List<InlineSpan> _mentionSpans(String body) {
  final spans = <InlineSpan>[];
  final re = RegExp(r'@([^\s@]+)');
  var start = 0;
  for (final match in re.allMatches(body)) {
    if (match.start > start) {
      spans.add(
        TextSpan(
          text: body.substring(start, match.start),
          style: const TextStyle(color: Colors.white, fontSize: 12),
        ),
      );
    }
    spans.add(
      TextSpan(
        text: match.group(0),
        style: const TextStyle(
          color: Color(0xFF40C4FF),
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
    start = match.end;
  }
  if (start < body.length) {
    spans.add(
      TextSpan(
        text: body.substring(start),
        style: const TextStyle(color: Colors.white, fontSize: 12),
      ),
    );
  }
  if (spans.isEmpty) {
    spans.add(
      TextSpan(
        text: body,
        style: const TextStyle(color: Colors.white, fontSize: 12),
      ),
    );
  }
  return spans;
}

class _MentionPicker extends StatelessWidget {
  const _MentionPicker({
    required this.members,
    required this.onPick,
  });

  final List<RoomMember> members;
  final void Function(RoomMember member) onPick;

  @override
  Widget build(BuildContext context) {
    if (members.isEmpty) {
      return const SizedBox.shrink();
    }
    return Material(
      color: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxHeight: 140),
        decoration: BoxDecoration(
          color: const Color(0xEE1A1F2E),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white24),
        ),
        child: ListView.separated(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 4),
          itemCount: members.length.clamp(0, 8),
          separatorBuilder: (_, _) =>
              const Divider(height: 1, color: Colors.white12),
          itemBuilder: (context, index) {
            final m = members[index];
            final name = m.displayName ?? 'Üye';
            return InkWell(
              onTap: () => onPick(m),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 12,
                      backgroundColor: const Color(0xFF5C6BC0),
                      backgroundImage:
                          m.avatarUrl != null && m.avatarUrl!.isNotEmpty
                              ? NetworkImage(m.avatarUrl!)
                              : null,
                      child: m.avatarUrl == null || m.avatarUrl!.isEmpty
                          ? Text(
                              name.substring(0, 1).toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '@$name',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.child, this.fancyKey});

  final Widget child;
  final String? fancyKey;

  @override
  Widget build(BuildContext context) {
    final fancy = fancyKey != null && fancyKey!.isNotEmpty;
    final colors = fancy ? _bubbleColorsFor(fancyKey!) : null;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: colors == null ? Colors.black.withValues(alpha: 0.32) : null,
          gradient: colors == null
              ? null
              : LinearGradient(
                  colors: [
                    colors.first.withValues(alpha: 0.55),
                    colors.last.withValues(alpha: 0.35),
                  ],
                ),
          borderRadius: BorderRadius.circular(12),
          border: colors == null
              ? null
              : Border.all(color: colors.first.withValues(alpha: 0.7)),
          boxShadow: colors == null
              ? null
              : [
                  BoxShadow(
                    color: colors.last.withValues(alpha: 0.35),
                    blurRadius: 8,
                  ),
                ],
        ),
        child: child,
      ),
    );
  }

  static List<Color> _bubbleColorsFor(String id) {
    final hash = id.codeUnits.fold<int>(0, (a, b) => a + b);
    const palettes = [
      [Color(0xFFFFD54F), Color(0xFFFF8F00)],
      [Color(0xFFFF4081), Color(0xFFF50057)],
      [Color(0xFF00E5FF), Color(0xFF2979FF)],
      [Color(0xFFE040FB), Color(0xFF7C4DFF)],
      [Color(0xFF69F0AE), Color(0xFF00BFA5)],
    ];
    return palettes[hash % palettes.length];
  }
}

class _TopIconButton extends StatelessWidget {
  const _TopIconButton({required this.icon, required this.onTap});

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
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.black.withValues(alpha: 0.28),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      ),
    );
  }
}

class _RoomMemberAvatars extends ConsumerWidget {
  const _RoomMemberAvatars({
    required this.members,
    required this.roomId,
    required this.onGift,
    this.onMention,
  });

  final List<RoomMember> members;
  final String roomId;
  final VoidCallback onGift;
  final void Function(RoomMember member)? onMention;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = members;
    return Container(
      height: 34,
      padding: const EdgeInsets.only(left: 4, right: 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.black.withValues(alpha: 0.55),
            Colors.black.withValues(alpha: 0.35),
          ],
        ),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (list.isNotEmpty)
            SizedBox(
              width: (8 + list.length * 28.0).clamp(28.0, 132.0),
              height: 28,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: list.length,
                itemBuilder: (context, index) {
                  final m = list[index];
                  final letter = (m.displayName ?? '?').trim();
                  return Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: GestureDetector(
                      onTap: () => unawaited(
                        showRoomMemberCardSheet(
                          context: context,
                          ref: ref,
                          userId: m.userId,
                          fallbackName: m.displayName,
                          fallbackAvatar: m.avatarUrl,
                          onGift: onGift,
                          onFollowRoom: () => unawaited(
                            ref
                                .read(roomHistoryStoreProvider)
                                .toggleFollow(roomId),
                          ),
                          onMention: onMention == null
                              ? null
                              : () => onMention!(m),
                        ),
                      ),
                      child: CircleAvatar(
                        radius: 12,
                        backgroundColor: const Color(0xFF5C6BC0),
                        backgroundImage:
                            m.avatarUrl != null && m.avatarUrl!.isNotEmpty
                                ? NetworkImage(m.avatarUrl!)
                                : null,
                        child: m.avatarUrl == null || m.avatarUrl!.isEmpty
                            ? Text(
                                letter.isEmpty
                                    ? '?'
                                    : letter.substring(0, 1).toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              )
                            : null,
                      ),
                    ),
                  );
                },
              ),
            ),
          const Icon(Icons.person, color: Colors.white70, size: 14),
          const SizedBox(width: 2),
          Text(
            '${list.length}',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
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
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.22),
                Colors.white.withValues(alpha: 0.08),
              ],
            ),
            border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.28),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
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
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: gradient,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.35),
              width: 1.4,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFF6B9D).withValues(alpha: 0.45),
                blurRadius: 16,
                spreadRadius: 1,
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(child: child),
        ),
      ),
    );
  }
}

