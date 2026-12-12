import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/widgets/branded_empty.dart';
import 'package:hadikonus/features/games/data/games_repository.dart';
import 'package:hadikonus/features/rooms/data/rooms_repository.dart';

Future<void> showRoomTrophySheet({
  required BuildContext context,
  required WidgetRef ref,
  required String roomId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: const Color(0xFF14141C),
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (context) => _RoomTrophySheet(roomId: roomId),
  );
}

class _RoomTrophySheet extends ConsumerStatefulWidget {
  const _RoomTrophySheet({required this.roomId});

  final String roomId;

  @override
  ConsumerState<_RoomTrophySheet> createState() => _RoomTrophySheetState();
}

class _RoomTrophySheetState extends ConsumerState<_RoomTrophySheet>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);
  List<LeaderboardEntry> _daily = const [];
  List<LeaderboardEntry> _weekly = const [];
  List<LeaderboardEntry> _monthly = const [];
  var _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_load());
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final repo = ref.read(roomsRepositoryProvider);
    if (repo == null) {
      setState(() => _loading = false);
      return;
    }
    try {
      final daily = await repo.roomTrophyBoard(roomId: widget.roomId, days: 1);
      final weekly = await repo.roomTrophyBoard(roomId: widget.roomId, days: 7);
      final monthly =
          await repo.roomTrophyBoard(roomId: widget.roomId, days: 30);
      if (!mounted) {
        return;
      }
      setState(() {
        _daily = daily;
        _weekly = weekly;
        _monthly = monthly;
        _loading = false;
      });
    } on Object {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  List<LeaderboardEntry> _forTab(int i) => switch (i) {
        0 => _daily,
        1 => _weekly,
        _ => _monthly,
      };

  String _kingLabel(int i) => switch (i) {
        0 => 'Bu gecenin kralı',
        1 => 'Haftanın kralı',
        _ => 'Ayın kralı',
      };

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.68,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Oda Kupası',
              style: TextStyle(
                color: Color(0xFFFFC94A),
                fontWeight: FontWeight.w900,
                fontSize: 20,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Hediye atanların canlı sıralaması',
              style: TextStyle(color: Colors.white54, fontSize: 12),
            ),
            TabBar(
              controller: _tabs,
              labelColor: const Color(0xFFFFC94A),
              unselectedLabelColor: Colors.white54,
              indicatorColor: const Color(0xFFFFC94A),
              tabs: const [
                Tab(text: 'Günlük'),
                Tab(text: 'Haftalık'),
                Tab(text: 'Aylık'),
              ],
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : AnimatedBuilder(
                      animation: _tabs,
                      builder: (context, _) {
                        final entries = _forTab(_tabs.index);
                        return Column(
                          children: [
                            if (entries.isNotEmpty)
                              _KingBanner(
                                label: _kingLabel(_tabs.index),
                                name: entries.first.displayName,
                                score: entries.first.score,
                              ),
                            Expanded(
                              child: TabBarView(
                                controller: _tabs,
                                children: [
                                  _TrophyList(entries: _daily),
                                  _TrophyList(entries: _weekly),
                                  _TrophyList(entries: _monthly),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KingBanner extends StatefulWidget {
  const _KingBanner({
    required this.label,
    required this.name,
    required this.score,
  });

  final String label;
  final String name;
  final int score;

  @override
  State<_KingBanner> createState() => _KingBannerState();
}

class _KingBannerState extends State<_KingBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                colors: [Color(0xFF3A2A0A), Color(0xFF1A1408)],
              ),
              border: Border.all(color: const Color(0xFFFFC94A), width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFFC94A).withValues(alpha: 0.22),
                  blurRadius: 16,
                ),
              ],
            ),
            child: Row(
              children: [
                const Icon(Icons.emoji_events, color: Color(0xFFFFC94A), size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.label,
                        style: const TextStyle(
                          color: Color(0xFFFFC94A),
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        ),
                      ),
                      Text(
                        widget.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${widget.score}',
                  style: const TextStyle(
                    color: Color(0xFFFFC94A),
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _ctrl,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _ConfettiPainter(progress: _ctrl.value),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress >= 1) {
      return;
    }
    final rnd = math.Random(7);
    const colors = [
      Color(0xFFFFC94A),
      Color(0xFFFF2D95),
      Color(0xFF00E5FF),
      Color(0xFFFFFFFF),
    ];
    for (var i = 0; i < 28; i++) {
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * size.height * progress;
      final paint = Paint()
        ..color = colors[i % colors.length]
            .withValues(alpha: (1 - progress) * 0.85);
      canvas.drawRect(
        Rect.fromCenter(center: Offset(x, y), width: 3, height: 6),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _TrophyList extends StatelessWidget {
  const _TrophyList({required this.entries});

  final List<LeaderboardEntry> entries;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return const BrandedEmpty(
        icon: Icons.emoji_events_outlined,
        title: 'Henüz hediye yok',
        subtitle: 'Odada hediye atınca kupa sıralaması burada canlanır.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      itemCount: entries.length,
      separatorBuilder: (_, _) =>
          const Divider(color: Colors.white12, height: 1),
      itemBuilder: (context, index) {
        final e = entries[index];
        final rankColor = index == 0
            ? const Color(0xFFFFC94A)
            : index == 1
                ? const Color(0xFFCFD8DC)
                : index == 2
                    ? const Color(0xFFFFAB91)
                    : Colors.white70;
        return ListTile(
          dense: true,
          leading: CircleAvatar(
            radius: 14,
            backgroundColor: rankColor.withValues(alpha: 0.18),
            child: Text(
              '${index + 1}',
              style: TextStyle(
                fontSize: 13,
                color: rankColor,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          title: Text(
            e.displayName,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          trailing: Text(
            '${e.score}',
            style: const TextStyle(
              color: Color(0xFFFFC94A),
              fontWeight: FontWeight.w900,
            ),
          ),
        );
      },
    );
  }
}
