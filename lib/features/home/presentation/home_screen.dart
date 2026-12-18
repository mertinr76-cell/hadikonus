import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/routing/routes.dart';
import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/core/theme/app_surfaces.dart';
import 'package:hadikonus/features/auth/presentation/auth_controller.dart';
import 'package:hadikonus/features/home/data/room_history_store.dart';
import 'package:hadikonus/features/home/presentation/daily_reward_dialog.dart';
import 'package:hadikonus/features/rooms/data/room_models.dart';
import 'package:hadikonus/features/rooms/data/rooms_repository.dart';
import 'package:hadikonus/features/rooms/presentation/create_room_sheet.dart';
import 'package:hadikonus/features/rooms/room_look.dart';
import 'package:hadikonus/l10n/generated/app_localizations.dart';

/// Ana “Oda” ekranı: sayfa 0 kişisel, sayfa 1 keşif (İlgili/Popüler/Yeni).
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _pageController = PageController();
  int _homePage = 0; // 0 kişisel, 1 keşif
  int _section = 0; // keşif: 0 ilgili, 1 popüler, 2 yeni
  int _tab = 0; // kişisel: 0 son, 1 katılınan, 2 takip
  bool _dailyTried = false;
  List<VoiceRoom> _rooms = const [];
  VoiceRoom? _myRoom;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_bootstrap());
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    await _reload();
    if (!_dailyTried && mounted) {
      _dailyTried = true;
      await maybeShowDailyRewardDialog(context, ref);
    }
  }

  Future<void> _reload() async {
    final user = ref.read(authUserProvider);
    final repo = ref.read(roomsRepositoryProvider);
    final history = ref.read(roomHistoryStoreProvider);
    if (repo == null || user == null) {
      setState(() {
        _loading = false;
        _rooms = const [];
        _myRoom = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final my = await repo.fetchMyActiveRoom(user.id);
      List<VoiceRoom> list;
      if (_homePage == 1) {
        if (_section == 1) {
          list = await repo.listActiveRooms();
          int score(VoiceRoom r) =>
              r.giftHeat ~/ 1000 +
              r.liveMemberCount * 10 +
              (r.coverUrl != null && r.coverUrl!.isNotEmpty ? 2 : 0) +
              (r.announcement.isNotEmpty ? 1 : 0);
          list = [...list]..sort((a, b) => score(b).compareTo(score(a)));
        } else if (_section == 2) {
          list = await repo.listActiveRooms();
          list = [...list]..sort((a, b) {
              final aAt = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
              final bAt = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
              return bAt.compareTo(aAt);
            });
        } else {
          // İlgili (keşif): aktif odalar
          list = await repo.listActiveRooms();
        }
      } else {
        switch (_tab) {
          case 1:
            list = await repo.listJoinedRooms(user.id);
          case 2:
            final ids = await history.followedIds();
            list = await repo.listRoomsByIds(ids);
          case 0:
          default:
            final ids = await history.recentIds();
            if (ids.isEmpty) {
              list = (await repo.listActiveRooms()).take(12).toList();
            } else {
              list = await repo.listRoomsByIds(ids);
            }
        }
      }
      if (!mounted) {
        return;
      }
      final filtered = (my == null || _homePage != 0)
          ? list
          : [for (final r in list) if (r.id != my.id) r];
      setState(() {
        _myRoom = my;
        _rooms = filtered;
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = friendlyRoomError(error);
      });
    }
  }

  Future<void> _joinRoom({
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
      await ref.read(roomHistoryStoreProvider).pushRecent(roomId);
      if (context.mounted) {
        await context.push(AppRoutes.roomPath(roomId));
        unawaited(_reload());
      }
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyRoomError(error))),
        );
      }
    }
  }

  Future<void> _goHomePage(int page) async {
    if (page == _homePage || !_pageController.hasClients) {
      return;
    }
    await _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  String get _emptyCopy {
    if (_homePage == 1) {
      return _section == 1
          ? 'Popüler oda henüz yok.'
          : _section == 2
              ? 'Yeni oda henüz yok.'
              : 'İlgili oda henüz yok.';
    }
    return _tab == 2
        ? 'Henüz takip ettiğin oda yok. Odadayken takip ekleyebilirsin.'
        : _tab == 1
            ? 'Katıldığın oda geçmişi boş.'
            : 'Son girilen oda yok. Bir odaya girince burada görünür.';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = AppSurfaces.of(context);

    return Scaffold(
      backgroundColor: s.page,
      body: Stack(
        children: [
          Column(
            children: [
              Material(
                color: s.card,
                child: SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      SizedBox(
                        height: kToolbarHeight,
                        child: Row(
                          children: [
                            const SizedBox(width: 16),
                            Expanded(
                              child: Text(
                                l10n.navHome,
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 20,
                                  color: s.ink,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Oda oluştur',
                              onPressed: () async {
                                await showCreateRoomSheet(context, ref);
                                unawaited(_reload());
                              },
                              icon: const Icon(Icons.add_circle_outline),
                            ),
                            IconButton(
                              tooltip: l10n.leaderboardTitle,
                              onPressed: () =>
                                  context.push(AppRoutes.leaderboard),
                              icon: const Icon(Icons.emoji_events_outlined),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 96,
                              child: _homePage == 1
                                  ? TextButton(
                                      onPressed: () =>
                                          unawaited(_goHomePage(0)),
                                      style: TextButton.styleFrom(
                                        foregroundColor: AppColors.tealDeep,
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.chevron_left_rounded, size: 22),
                                      Text('Odam', style: TextStyle(fontWeight: FontWeight.w800)),
                                    ],
                                  ),
                                )
                              : null,
                        ),
                        Expanded(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              for (var i = 0; i < 2; i++)
                                GestureDetector(
                                  onTap: () => unawaited(_goHomePage(i)),
                                  behavior: HitTestBehavior.opaque,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 8,
                                    ),
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 180),
                                      width: _homePage == i ? 16 : 7,
                                      height: 7,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(99),
                                        color: _homePage == i
                                            ? AppColors.teal
                                            : s.muted.withValues(alpha: 0.35),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                            SizedBox(
                              width: 96,
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: _homePage == 0
                                    ? TextButton(
                                        onPressed: () =>
                                            unawaited(_goHomePage(1)),
                                        style: TextButton.styleFrom(
                                          foregroundColor: AppColors.tealDeep,
                                          visualDensity: VisualDensity.compact,
                                          padding: EdgeInsets.zero,
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              'Keşfet',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            Icon(
                                              Icons.chevron_right_rounded,
                                              size: 22,
                                            ),
                                          ],
                                        ),
                                      )
                                    : null,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (page) {
                    setState(() => _homePage = page);
                    unawaited(_reload());
                  },
                  children: [
                    _buildPersonalPage(s),
                    _buildDiscoverPage(s),
                  ],
                ),
              ),
            ],
          ),
          // Günlük ödül — Oda sağ alt hediye kutusu
          Positioned(
            right: 16,
            bottom: 20,
            child: SafeArea(
              child: _DailyGiftBoxButton(
                onTap: () => unawaited(
                  maybeShowDailyRewardDialog(context, ref),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalPage(AppSurfaces s) {
    return RefreshIndicator(
      color: AppColors.tealDeep,
      onRefresh: _reload,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (_myRoom != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Odam',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        color: s.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _FallaRoomRow(
                      room: _myRoom!,
                      highlight: true,
                      onTap: () => unawaited(
                        _joinRoom(
                          roomId: _myRoom!.id,
                          locked: _myRoom!.isLocked,
                        ),
                      ),
                      onFollow: null,
                    ),
                  ],
                ),
              ),
            ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
              child: Row(
                children: [
                  for (final entry in const [
                    (0, 'Son girilen'),
                    (1, 'Katılınan'),
                    (2, 'Takip'),
                  ])
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: _HomeTabChip(
                          label: entry.$2,
                          selected: _tab == entry.$1,
                          onTap: () {
                            setState(() => _tab = entry.$1);
                            unawaited(_reload());
                          },
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          ..._roomListSlivers(s, showFollow: true),
        ],
      ),
    );
  }

  Widget _buildDiscoverPage(AppSurfaces s) {
    return RefreshIndicator(
      color: AppColors.tealDeep,
      onRefresh: _reload,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: Row(
                children: [
                  for (final entry in const [
                    (0, 'İlgili'),
                    (1, 'Popüler'),
                    (2, 'Yeni'),
                  ])
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: _HomeTabChip(
                          label: entry.$2,
                          selected: _section == entry.$1,
                          onTap: () {
                            setState(() => _section = entry.$1);
                            unawaited(_reload());
                          },
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          ..._roomListSlivers(s, showFollow: false),
        ],
      ),
    );
  }

  List<Widget> _roomListSlivers(AppSurfaces s, {required bool showFollow}) {
    if (_loading) {
      return [
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
      ];
    }
    if (_error != null) {
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(_error!, style: TextStyle(color: s.ink)),
          ),
        ),
      ];
    }
    if (_rooms.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Text(
              _emptyCopy,
              textAlign: TextAlign.center,
              style: TextStyle(color: s.muted),
            ),
          ),
        ),
      ];
    }
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        sliver: SliverList.separated(
          itemCount: _rooms.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final room = _rooms[index];
            return _FallaRoomRow(
              room: room,
              onTap: () => unawaited(
                _joinRoom(
                  roomId: room.id,
                  locked: room.isLocked,
                ),
              ),
              onFollow: showFollow
                  ? () async {
                      await ref
                          .read(roomHistoryStoreProvider)
                          .toggleFollow(room.id);
                      if (_tab == 2) {
                        unawaited(_reload());
                      }
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Takip listesi güncellendi'),
                          ),
                        );
                      }
                    }
                  : null,
            );
          },
        ),
      ),
    ];
  }
}

class _HomeTabChip extends StatelessWidget {
  const _HomeTabChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppSurfaces.of(context);
    return Material(
      color: selected
          ? AppColors.teal.withValues(alpha: s.isDark ? 0.28 : 0.16)
          : s.card,
      borderRadius: BorderRadius.circular(99),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 12,
              color: selected
                  ? (s.isDark ? AppColors.teal : AppColors.tealDeep)
                  : s.muted,
            ),
          ),
        ),
      ),
    );
  }
}

class _FallaRoomRow extends StatelessWidget {
  const _FallaRoomRow({
    required this.room,
    required this.onTap,
    this.onFollow,
    this.highlight = false,
  });

  final VoiceRoom room;
  final VoidCallback onTap;
  final VoidCallback? onFollow;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = AppSurfaces.of(context);
    final colors = RoomLook.colorsFor(room.backgroundKey);
    return Material(
      color: s.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: highlight
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.gold.withValues(alpha: 0.55),
                    width: 1.4,
                  ),
                )
              : null,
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
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: s.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      room.announcement.isEmpty
                          ? l10n.homeBody
                          : room.announcement,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: s.muted, fontSize: 12),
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
                        if (room.liveMemberCount > 0)
                          _Chip(
                            '${room.liveMemberCount} canlı',
                            const Color(0xFF43A047),
                          ),
                        if (room.heatLevel > 0)
                          _Chip(
                            room.heatLevel >= 3
                                ? 'Ateş'
                                : room.heatLevel >= 2
                                    ? 'Sıcak'
                                    : 'Isınıyor',
                            room.heatLevel >= 3
                                ? const Color(0xFFFF1744)
                                : room.heatLevel >= 2
                                    ? const Color(0xFFFF6D00)
                                    : AppColors.goldDeep,
                          ),
                        if (room.displayId != null)
                          _Chip('ID ${room.displayId}', AppColors.goldDeep),
                      ],
                    ),
                  ],
                ),
              ),
              if (onFollow != null)
                IconButton(
                  tooltip: 'Takip',
                  onPressed: onFollow,
                  icon: const Icon(Icons.favorite_border, color: AppColors.coral),
                )
              else
                Column(
                  children: [
                    Icon(
                      Icons.local_fire_department,
                      color: room.heatLevel >= 2
                          ? const Color(0xFFFF6D00)
                          : Colors.grey.shade500,
                      size: 18,
                    ),
                    Text(
                      '${room.liveMemberCount}',
                      style: TextStyle(
                        color: s.ink,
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

class _DailyGiftBoxButton extends StatefulWidget {
  const _DailyGiftBoxButton({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_DailyGiftBoxButton> createState() => _DailyGiftBoxButtonState();
}

class _DailyGiftBoxButtonState extends State<_DailyGiftBoxButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bob;

  @override
  void initState() {
    super.initState();
    _bob = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _bob,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_bob.value);
        return Transform.translate(
          offset: Offset(0, -4 * t),
          child: child,
        );
      },
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFFFD54F), Color(0xFFFF6F00), Color(0xFFE91E63)],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFE91E63).withValues(alpha: 0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
              border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 2),
            ),
            child: const Icon(
              Icons.card_giftcard_rounded,
              color: Colors.white,
              size: 28,
            ),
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
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
