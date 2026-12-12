import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/features/games/presentation/chance_game_screen.dart';
import 'package:hadikonus/features/rooms/presentation/room_controller.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/pk_start_sheet.dart';

Future<void> showRoomGamesSheet(
  BuildContext context,
  WidgetRef ref, {
  required String roomId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: const Color(0xFF16151E),
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (context) => _RoomGamesSheet(roomId: roomId),
  );
}

class _RoomGamesSheet extends ConsumerWidget {
  const _RoomGamesSheet({required this.roomId});

  final String roomId;

  Future<void> _openGame(
    BuildContext context,
    WidgetRef ref,
    ChanceGameMeta meta,
  ) async {
    Navigator.pop(context);
    await showChanceGameScreen(
      context,
      ref,
      roomId: roomId,
      gameCode: meta.code,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
            const Text(
              'Oda oyunları',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Her oyunun kendi ekranı var — yaklaşık %20 kazanma',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white54, fontSize: 12),
            ),
            const SizedBox(height: 16),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: ChanceGameMeta.all.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.25,
              ),
              itemBuilder: (context, index) {
                final meta = ChanceGameMeta.all[index];
                return _GameTile(
                  meta: meta,
                  onTap: () => unawaited(_openGame(context, ref, meta)),
                );
              },
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final session = ref.read(roomSessionProvider(roomId));
                if (session.pk != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Bu odada zaten süren bir PK var.'),
                    ),
                  );
                  return;
                }
                Navigator.pop(context);
                await showPkStartSheet(
                  context,
                  ref,
                  roomId: roomId,
                  members: session.members,
                );
              },
              icon: const Icon(Icons.sports_mma, color: Color(0xFFFFC94A)),
              label: const Text(
                'PK Maçı (20 altın)',
                style: TextStyle(
                  color: Color(0xFFFFC94A),
                  fontWeight: FontWeight.w800,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFFFFC94A)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GameTile extends StatelessWidget {
  const _GameTile({required this.meta, required this.onTap});

  final ChanceGameMeta meta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
              colors: [
                meta.accent.withValues(alpha: 0.55),
                const Color(0xFF1A1A22),
              ],
            ),
            border: Border.all(color: meta.accent.withValues(alpha: 0.7)),
          ),
          child: Stack(
            children: [
              if (meta.asset != null)
                Positioned(
                  right: -8,
                  bottom: -10,
                  child: Opacity(
                    opacity: 0.35,
                    child: Image.asset(
                      meta.asset!,
                      width: 78,
                      height: 78,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(meta.icon, color: meta.accent2, size: 26),
                    const Spacer(),
                    Text(
                      meta.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      meta.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
