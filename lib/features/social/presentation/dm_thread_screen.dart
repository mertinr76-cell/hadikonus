import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'package:hadikonus/core/routing/routes.dart';
import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/features/auth/presentation/auth_controller.dart';
import 'package:hadikonus/features/rooms/data/rooms_repository.dart';
import 'package:hadikonus/features/social/data/social_models.dart';
import 'package:hadikonus/features/social/data/social_repository.dart';
import 'package:hadikonus/l10n/generated/app_localizations.dart';

class RoomInvitePayload {
  const RoomInvitePayload({
    required this.roomId,
    required this.title,
    required this.code,
  });

  final String roomId;
  final String title;
  final String code;

  static RoomInvitePayload? tryParse(String body) {
    if (!body.startsWith('ROOM_INVITE|')) {
      return null;
    }
    final parts = body.split('|');
    if (parts.length < 4) {
      return null;
    }
    return RoomInvitePayload(
      roomId: parts[1],
      title: parts[2],
      code: parts[3],
    );
  }
}

final dmMessagesProvider =
    FutureProvider.autoDispose.family<List<DmMessage>, String>((
      ref,
      otherUserId,
    ) async {
      final repo = ref.watch(socialRepositoryProvider);
      final me = ref.watch(authUserProvider);
      if (repo == null || me == null) {
        return const [];
      }
      // Ensure thread exists by reading after optional empty send is not needed.
      final threads = await repo.listThreads(me.id);
      final existing = threads.where((t) => t.otherUserId == otherUserId);
      if (existing.isEmpty) {
        return const [];
      }
      return repo.listMessages(existing.first.id);
    });

class DmThreadScreen extends ConsumerStatefulWidget {
  const DmThreadScreen({super.key, required this.otherUserId});

  final String otherUserId;

  @override
  ConsumerState<DmThreadScreen> createState() => _DmThreadScreenState();
}

class _DmThreadScreenState extends ConsumerState<DmThreadScreen> {
  final _text = TextEditingController();
  final _recorder = AudioRecorder();
  bool _recording = false;

  Future<void> _joinInvite(RoomInvitePayload invite) async {
    final rooms = ref.read(roomsRepositoryProvider);
    try {
      await rooms?.joinRoom(roomId: invite.roomId);
      if (!mounted) {
        return;
      }
      await context.push(AppRoutes.roomPath(invite.roomId));
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyRoomError(error))),
      );
    }
  }

  @override
  void dispose() {
    _text.dispose();
    unawaited(_recorder.dispose());
    super.dispose();
  }

  Future<void> _sendText() async {
    final body = _text.text.trim();
    if (body.isEmpty) {
      return;
    }
    _text.clear();
    final repo = ref.read(socialRepositoryProvider);
    try {
      await repo?.sendDm(
        otherUserId: widget.otherUserId,
        kind: 'text',
        body: body,
      );
      ref.invalidate(dmMessagesProvider(widget.otherUserId));
      ref.invalidate(dmThreadsProvider);
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlySocialError(error))),
        );
      }
    }
  }

  Future<void> _sendImage() async {
    if (kIsWeb) {
      return;
    }
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null) {
      return;
    }
    final user = ref.read(authUserProvider);
    final repo = ref.read(socialRepositoryProvider);
    if (user == null || repo == null) {
      return;
    }
    try {
      final path = await repo.uploadMessageMedia(
        userId: user.id,
        localPath: picked.path,
        ext: 'jpg',
      );
      await repo.sendDm(
        otherUserId: widget.otherUserId,
        kind: 'image',
        mediaPath: path,
      );
      ref.invalidate(dmMessagesProvider(widget.otherUserId));
      ref.invalidate(dmThreadsProvider);
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlySocialError(error))),
        );
      }
    }
  }

  Future<void> _toggleRecord() async {
    if (kIsWeb) {
      return;
    }
    final repo = ref.read(socialRepositoryProvider);
    final user = ref.read(authUserProvider);
    if (repo == null || user == null) {
      return;
    }
    try {
      if (_recording) {
        final path = await _recorder.stop();
        setState(() => _recording = false);
        if (path == null) {
          return;
        }
        final uploaded = await repo.uploadMessageMedia(
          userId: user.id,
          localPath: path,
          ext: 'm4a',
        );
        await repo.sendDm(
          otherUserId: widget.otherUserId,
          kind: 'audio',
          mediaPath: uploaded,
        );
        ref.invalidate(dmMessagesProvider(widget.otherUserId));
        ref.invalidate(dmThreadsProvider);
      } else {
        if (!await _recorder.hasPermission()) {
          throw StateError('Mikrofon izni yok');
        }
        final dir = await getTemporaryDirectory();
        final filePath =
            '${dir.path}/dm_${DateTime.now().millisecondsSinceEpoch}.m4a';
        await _recorder.start(const RecordConfig(), path: filePath);
        setState(() => _recording = true);
      }
    } on Object catch (error) {
      setState(() => _recording = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlySocialError(error))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final messages = ref.watch(dmMessagesProvider(widget.otherUserId));
    final me = ref.watch(authUserProvider)?.id;
    final repo = ref.watch(socialRepositoryProvider);

    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: scheme.surfaceContainerHigh,
        title: Text(l10n.directMessageTitle),
      ),
      body: Column(
        children: [
          Expanded(
            child: messages.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) =>
                  Center(child: Text(friendlySocialError(error))),
              data: (items) {
                if (items.isEmpty) {
                  return Center(child: Text(l10n.startConversationHint));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final message = items[index];
                    final mine = message.senderId == me;
                    return Align(
                      alignment: mine
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width * 0.75,
                        ),
                        decoration: BoxDecoration(
                          color: mine
                              ? AppColors.coral.withValues(alpha: 0.85)
                              : Theme.of(context).colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(18),
                          border: message.bubbleId == null
                              ? null
                              : Border.all(color: AppColors.nightGold, width: 2),
                        ),
                        child: message.kind == 'image'
                            ? FutureBuilder<String?>(
                                future: repo?.messageMediaUrl(
                                  message.mediaPath,
                                ),
                                builder: (context, snapshot) {
                                  final url = snapshot.data;
                                  if (url == null) {
                                    return Text(l10n.imageUnavailable);
                                  }
                                  return Image.network(
                                    url,
                                    height: 160,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) =>
                                        Text(l10n.imageUnavailable),
                                  );
                                },
                              )
                            : message.kind == 'audio'
                            ? Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.mic),
                                  const SizedBox(width: 8),
                                  Text(l10n.voiceNoteLabel),
                                ],
                              )
                            : () {
                                final invite =
                                    RoomInvitePayload.tryParse(message.body);
                                if (invite == null) {
                                  return Text(
                                    message.body,
                                    style: TextStyle(
                                      color: mine ? Colors.white : null,
                                    ),
                                  );
                                }
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Oda daveti',
                                      style: TextStyle(
                                        color: mine
                                            ? Colors.white70
                                            : Colors.black54,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 11,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      invite.title,
                                      style: TextStyle(
                                        color: mine ? Colors.white : null,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Kod: ${invite.code}',
                                      style: TextStyle(
                                        color: mine
                                            ? Colors.white70
                                            : Colors.black54,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    FilledButton(
                                      onPressed: () => unawaited(
                                        _joinInvite(invite),
                                      ),
                                      style: FilledButton.styleFrom(
                                        minimumSize: const Size(0, 34),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                        ),
                                      ),
                                      child: const Text('Odaya katıl'),
                                    ),
                                  ],
                                );
                              }(),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => unawaited(_sendImage()),
                    icon: const Icon(Icons.image_outlined),
                  ),
                  IconButton(
                    onPressed: () => unawaited(_toggleRecord()),
                    icon: Icon(_recording ? Icons.stop : Icons.mic_none),
                    color: _recording ? AppColors.coral : null,
                  ),
                  Expanded(
                    child: TextField(
                      controller: _text,
                      decoration: InputDecoration(
                        hintText: l10n.messageHint,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                      ),
                      onSubmitted: (_) => unawaited(_sendText()),
                    ),
                  ),
                  IconButton.filled(
                    onPressed: () => unawaited(_sendText()),
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
