import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/features/games/data/games_repository.dart';
import 'package:hadikonus/features/rooms/data/rooms_repository.dart';

Future<void> showRoomTrophySheet({
  required BuildContext context,
  required WidgetRef ref,
  required String roomId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: const Color(0xFF1A1A22),
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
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
      final monthly = await repo.roomTrophyBoard(roomId: widget.roomId, days: 30);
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

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.62,
        child: Column(
          children: [
            const SizedBox(height: 10),
            const Text(
              'Oda Kupası',
              style: TextStyle(
                color: Color(0xFFFFC94A),
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Hediye gönderenler sıralaması',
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
                  : TabBarView(
                      controller: _tabs,
                      children: [
                        _TrophyList(entries: _daily),
                        _TrophyList(entries: _weekly),
                        _TrophyList(entries: _monthly),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrophyList extends StatelessWidget {
  const _TrophyList({required this.entries});

  final List<LeaderboardEntry> entries;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return const Center(
        child: Text(
          'Henüz hediye yok',
          style: TextStyle(color: Colors.white54),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      itemCount: entries.length,
      separatorBuilder: (_, _) => const Divider(color: Colors.white12, height: 1),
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
          leading: Text(
            '${index + 1}',
            style: TextStyle(
              fontSize: 16,
              color: rankColor,
              fontWeight: FontWeight.w900,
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
