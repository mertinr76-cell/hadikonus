import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/features/games/presentation/chance_game_screen.dart';
import 'package:hadikonus/features/profile/data/profile_repository.dart';
import 'package:hadikonus/features/rooms/presentation/room_controller.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/pk_start_sheet.dart';

Future<void> showRoomGamesSheet(
  BuildContext context,
  WidgetRef ref, {
  required String roomId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: const Color(0xFF0C1210),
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
    final coins = ref.watch(myWalletProvider).asData?.value?.coins;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 18),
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
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CASINO LOBİ',
                        style: TextStyle(
                          color: Color(0xFFFFD54F),
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                          letterSpacing: 1.2,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Uygulama altını ile oyna · gerçek para yok',
                        style: TextStyle(color: Colors.white54, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black45,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: const Color(0xFFFFD54F)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.monetization_on,
                        color: Color(0xFFFFD54F),
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        coins == null ? '…' : '$coins',
                        style: const TextStyle(
                          color: Color(0xFFFFD54F),
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: ChanceGameMeta.all.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.15,
              ),
              itemBuilder: (context, index) {
                final meta = ChanceGameMeta.all[index];
                return _LobbyTile(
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
                'PK MASASI (20 altın)',
                style: TextStyle(
                  color: Color(0xFFFFC94A),
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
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

class _LobbyTile extends StatelessWidget {
  const _LobbyTile({required this.meta, required this.onTap});

  final ChanceGameMeta meta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: meta.rail, width: 2),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                meta.felt,
                Color.lerp(meta.felt, Colors.black, 0.55)!,
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: meta.neon.withValues(alpha: 0.18),
                blurRadius: 12,
              ),
            ],
          ),
          child: Stack(
            children: [
              if (meta.asset != null)
                Positioned(
                  right: -6,
                  bottom: -8,
                  child: Opacity(
                    opacity: 0.28,
                    child: Image.asset(
                      meta.asset!,
                      width: 72,
                      height: 72,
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
                    Icon(meta.icon, color: meta.neon, size: 24),
                    const Spacer(),
                    Text(
                      meta.title,
                      style: TextStyle(
                        color: meta.neon,
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      meta.tagline,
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
