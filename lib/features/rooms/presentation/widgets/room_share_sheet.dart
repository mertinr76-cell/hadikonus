import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/features/rooms/data/rooms_repository.dart';
import 'package:hadikonus/features/social/data/social_models.dart';
import 'package:hadikonus/features/social/data/social_repository.dart';

Future<void> showRoomShareSheet({
  required BuildContext context,
  required WidgetRef ref,
  required String roomId,
  required String roomTitle,
  String? inviteCode,
  int? displayId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: const Color(0xFF1A1A22),
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => _RoomShareSheet(
      roomId: roomId,
      roomTitle: roomTitle,
      inviteCode: inviteCode,
      displayId: displayId,
    ),
  );
}

class _RoomShareSheet extends ConsumerStatefulWidget {
  const _RoomShareSheet({
    required this.roomId,
    required this.roomTitle,
    this.inviteCode,
    this.displayId,
  });

  final String roomId;
  final String roomTitle;
  final String? inviteCode;
  final int? displayId;

  @override
  ConsumerState<_RoomShareSheet> createState() => _RoomShareSheetState();
}

class _RoomShareSheetState extends ConsumerState<_RoomShareSheet> {
  String? _code;
  List<ProfileSearchHit> _friends = const [];
  var _loadingFriends = true;

  String get _link {
    final code =
        _code ?? widget.inviteCode ?? widget.displayId?.toString() ?? widget.roomId;
    return 'https://hadikonus.app/join?code=$code';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_bootstrap());
    });
  }

  Future<void> _bootstrap() async {
    final rooms = ref.read(roomsRepositoryProvider);
    final social = ref.read(socialRepositoryProvider);
    try {
      final code = await rooms?.ensureInviteCode(widget.roomId);
      final friends = await social?.listFriends() ?? const <ProfileSearchHit>[];
      if (!mounted) {
        return;
      }
      setState(() {
        _code = code ?? widget.inviteCode;
        _friends = friends;
        _loadingFriends = false;
      });
    } on Object {
      if (mounted) {
        setState(() => _loadingFriends = false);
      }
    }
  }

  Future<void> _inviteFriend(ProfileSearchHit hit) async {
    try {
      await ref.read(roomsRepositoryProvider)?.sendRoomInviteDm(
            roomId: widget.roomId,
            otherUserId: hit.id,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${hit.displayName} kişisine davet gönderildi')),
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

  @override
  Widget build(BuildContext context) {
    final code = _code ?? widget.inviteCode ?? '…';
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Oda paylaş',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              widget.roomTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white54),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _ShareAction(
                    icon: Icons.link,
                    label: 'Link kopyala',
                    onTap: () async {
                      await Clipboard.setData(ClipboardData(text: _link));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Davet linki kopyalandı')),
                        );
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ShareAction(
                    icon: Icons.pin_outlined,
                    label: 'Davet kodu',
                    onTap: () async {
                      await Clipboard.setData(ClipboardData(text: code));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Kod: $code')),
                        );
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ShareAction(
                    icon: Icons.facebook,
                    label: 'Facebook',
                    onTap: () async {
                      final fb =
                          'https://www.facebook.com/sharer/sharer.php?u=${Uri.encodeComponent(_link)}';
                      await Clipboard.setData(ClipboardData(text: fb));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Facebook paylaşım linki kopyalandı',
                            ),
                          ),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Arkadaşlara davet (DM)',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 180,
              child: _loadingFriends
                  ? const Center(child: CircularProgressIndicator())
                  : _friends.isEmpty
                      ? const Center(
                          child: Text(
                            'Arkadaş listesi boş — önce arkadaş ekle.',
                            style: TextStyle(color: Colors.white54),
                            textAlign: TextAlign.center,
                          ),
                        )
                      : ListView.separated(
                          itemCount: _friends.length,
                          separatorBuilder: (_, _) =>
                              const Divider(color: Colors.white12, height: 1),
                          itemBuilder: (context, index) {
                            final f = _friends[index];
                            return ListTile(
                              dense: true,
                              title: Text(
                                f.displayName,
                                style: const TextStyle(color: Colors.white),
                              ),
                              subtitle: f.username == null
                                  ? null
                                  : Text(
                                      '@${f.username}',
                                      style: const TextStyle(
                                        color: Colors.white54,
                                      ),
                                    ),
                              trailing: TextButton(
                                onPressed: () => unawaited(_inviteFriend(f)),
                                child: const Text('Davet'),
                              ),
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

class _ShareAction extends StatelessWidget {
  const _ShareAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF262633),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              Icon(icon, color: const Color(0xFFFFC94A)),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
