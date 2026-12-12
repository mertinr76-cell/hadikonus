import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/features/auth/presentation/auth_controller.dart';
import 'package:hadikonus/features/profile/data/profile_repository.dart';
import 'package:hadikonus/features/rooms/data/room_models.dart';
import 'package:hadikonus/features/rooms/data/rooms_repository.dart';
import 'package:hadikonus/features/rooms/presentation/room_controller.dart';

Future<void> showPkStartSheet(
  BuildContext context,
  WidgetRef ref, {
  required String roomId,
  required List<RoomMember> members,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF1A1A22),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _PkStartSheet(roomId: roomId, members: members),
  );
}

class _PkStartSheet extends ConsumerStatefulWidget {
  const _PkStartSheet({required this.roomId, required this.members});

  final String roomId;
  final List<RoomMember> members;

  @override
  ConsumerState<_PkStartSheet> createState() => _PkStartSheetState();
}

class _PkStartSheetState extends ConsumerState<_PkStartSheet> {
  String? _opponentId;
  String? _opponentRoomId;
  String? _giftId;
  int _seconds = 180;
  bool _busy = false;
  List<VoiceRoom> _rooms = const [];
  List<GiftCatalogItem> _gifts = const [];

  static const _durations = <(int, String)>[
    (60, '1 dk'),
    (180, '3 dk'),
    (300, '5 dk'),
    (600, '10 dk'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_load());
    });
  }

  Future<void> _load() async {
    final roomsRepo = ref.read(roomsRepositoryProvider);
    try {
      final rooms = await roomsRepo?.listActiveRooms() ?? const <VoiceRoom>[];
      final gifts = await roomsRepo?.fetchGifts() ?? const <GiftCatalogItem>[];
      if (!mounted) {
        return;
      }
      setState(() {
        _rooms = rooms.where((r) => r.id != widget.roomId).toList();
        _gifts = gifts;
        _giftId = gifts.isEmpty ? null : gifts.first.id;
      });
    } on Object {
      // ignore
    }
  }

  Future<void> _start() async {
    if (_giftId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('PK için bir hediye seçmelisin')),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(roomSessionProvider(widget.roomId).notifier).startPk(
            seconds: _seconds,
            opponentId: _opponentId,
            giftId: _giftId,
            opponentRoomId: _opponentRoomId,
          );
      ref.invalidate(myWalletProvider);
      if (mounted) {
        Navigator.pop(context);
      }
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyRoomError(error))),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(authUserProvider)?.id;
    final others = widget.members
        .where((m) => m.userId != me)
        .toList(growable: false);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 12,
          bottom: 24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'VS',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFFFFC94A),
                  fontSize: 42,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 4,
                  height: 1,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'PK Maçı',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF7CFFB2),
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Skor yalnız seçtiğin hediyeyle artar. Rakip oda seçebilirsin.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60, fontSize: 13),
              ),
              const SizedBox(height: 18),
              const Text(
                'Skor hediyesi',
                style: TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 88,
                child: _gifts.isEmpty
                    ? const Center(
                        child: Text(
                          'Hediye kataloğu yükleniyor…',
                          style: TextStyle(color: Colors.white54),
                        ),
                      )
                    : ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _gifts.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final g = _gifts[index];
                          final selected = _giftId == g.id;
                          return InkWell(
                            onTap: _busy
                                ? null
                                : () => setState(() => _giftId = g.id),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: 76,
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.teal.withValues(alpha: 0.35)
                                    : const Color(0xFF2A2A35),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: selected
                                      ? AppColors.teal
                                      : Colors.white24,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    g.nameTr,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${g.coinPrice}',
                                    style: const TextStyle(
                                      color: Color(0xFFFFC94A),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Süre',
                style: TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (secs, label) in _durations)
                    ChoiceChip(
                      label: Text(label),
                      selected: _seconds == secs,
                      onSelected: _busy
                          ? null
                          : (_) => setState(() => _seconds = secs),
                      selectedColor: AppColors.teal.withValues(alpha: 0.45),
                      labelStyle: TextStyle(
                        color: _seconds == secs
                            ? Colors.white
                            : const Color(0xFFE8E8EF),
                        fontWeight: FontWeight.w600,
                      ),
                      backgroundColor: const Color(0xFF2A2A35),
                      side: BorderSide(
                        color:
                            _seconds == secs ? AppColors.teal : Colors.white24,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Rakip oda (opsiyonel)',
                style: TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 56,
                child: _rooms.isEmpty
                    ? const Text(
                        'Başka aktif oda yok',
                        style: TextStyle(color: Colors.white38, fontSize: 12),
                      )
                    : ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _rooms.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final room = _rooms[index];
                          final selected = _opponentRoomId == room.id;
                          return ChoiceChip(
                            label: Text(room.title),
                            selected: selected,
                            onSelected: _busy
                                ? null
                                : (_) => setState(() {
                                      _opponentRoomId =
                                          selected ? null : room.id;
                                      if (!selected) {
                                        _opponentId = null;
                                      }
                                    }),
                            selectedColor:
                                AppColors.teal.withValues(alpha: 0.45),
                            labelStyle: TextStyle(
                              color: selected
                                  ? Colors.white
                                  : const Color(0xFFE8E8EF),
                            ),
                            backgroundColor: const Color(0xFF2A2A35),
                            side: BorderSide(
                              color: selected ? AppColors.teal : Colors.white24,
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Odadaki rakipler',
                style: TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              if (others.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Şu an odada başka üye yok. Meydan okuyarak başlatabilirsin.',
                    style: TextStyle(color: Colors.white54),
                  ),
                )
              else
                SizedBox(
                  height: 120,
                  child: GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 0.78,
                    ),
                    itemCount: others.length,
                    itemBuilder: (context, index) {
                      final member = others[index];
                      final selected = _opponentId == member.userId;
                      final name = member.displayName ?? '?';
                      return InkWell(
                        onTap: _busy
                            ? null
                            : () => setState(() {
                                  _opponentId =
                                      selected ? null : member.userId;
                                  if (!selected) {
                                    _opponentRoomId = null;
                                  }
                                }),
                        borderRadius: BorderRadius.circular(12),
                        child: Column(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: selected
                                      ? const Color(0xFFFFC94A)
                                      : Colors.white24,
                                  width: selected ? 2.5 : 1,
                                ),
                                color: Colors.white12,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                name.isEmpty ? '?' : name.substring(0, 1),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: selected
                                    ? const Color(0xFFFFC94A)
                                    : Colors.white70,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 12),
              const Text(
                'Yalnız seçilen hediye skor bara işler. 20 altın başlangıç ücreti.',
                style: TextStyle(color: Colors.white38, fontSize: 11),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _busy ? null : () => unawaited(_start()),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF2ECC71),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  _opponentRoomId != null
                      ? 'Odalar arası PK başlat (20 altın)'
                      : _opponentId == null
                          ? 'PK Maçı Başlat (20 altın) — meydan'
                          : 'PK Maçı Başlat (20 altın)',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
