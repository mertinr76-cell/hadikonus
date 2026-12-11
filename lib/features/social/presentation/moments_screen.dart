import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/features/auth/presentation/auth_controller.dart';
import 'package:hadikonus/features/rooms/data/rooms_repository.dart';
import 'package:hadikonus/features/social/data/social_repository.dart';
import 'package:hadikonus/l10n/generated/app_localizations.dart';

class MomentsScreen extends ConsumerWidget {
  const MomentsScreen({super.key});

  Future<void> _compose(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final bodyController = TextEditingController();
    XFile? photo;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModal) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                20 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.newMomentTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: bodyController,
                    maxLines: 4,
                    decoration: InputDecoration(hintText: l10n.momentBodyHint),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: kIsWeb
                        ? null
                        : () async {
                            final picked = await ImagePicker().pickImage(
                              source: ImageSource.gallery,
                              imageQuality: 85,
                            );
                            if (picked != null) {
                              setModal(() => photo = picked);
                            }
                          },
                    icon: const Icon(Icons.photo),
                    label: Text(
                      photo == null ? l10n.addPhoto : l10n.photoSelected,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(l10n.publishAction),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    final body = bodyController.text.trim();
    bodyController.dispose();
    if (ok != true || !context.mounted) {
      return;
    }
    final user = ref.read(authUserProvider);
    final repo = ref.read(socialRepositoryProvider);
    if (user == null || repo == null) {
      return;
    }
    try {
      var kind = 'text';
      String? media;
      if (photo != null && !kIsWeb) {
        media = await repo.uploadMomentMedia(
          userId: user.id,
          localPath: photo!.path,
          ext: 'jpg',
        );
        kind = 'photo';
      }
      if (body.isEmpty && media == null) {
        return;
      }
      await repo.createMoment(
        authorId: user.id,
        kind: kind,
        body: body.isEmpty ? ' ' : body,
        mediaPath: media,
      );
      ref.invalidate(momentsProvider);
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlySocialError(error))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final moments = ref.watch(momentsProvider);
    final user = ref.watch(authUserProvider);

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => unawaited(_compose(context, ref)),
        child: const Icon(Icons.edit),
      ),
      body: moments.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text(friendlySocialError(error))),
        data: (items) {
          if (items.isEmpty) {
            return Center(child: Text(l10n.noMomentsYet));
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(momentsProvider);
              await ref.read(momentsProvider.future);
            },
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final post = items[index];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          post.authorName ?? 'Üye',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        if (post.body.trim().isNotEmpty) Text(post.body),
                        if (post.mediaPath != null) ...[
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(
                              post.mediaPath!,
                              height: 180,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  const SizedBox(height: 40),
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            TextButton.icon(
                              onPressed: user == null
                                  ? null
                                  : () async {
                                      final repo = ref.read(
                                        socialRepositoryProvider,
                                      );
                                      await repo?.toggleLike(
                                        momentId: post.id,
                                        userId: user.id,
                                        currentlyLiked: post.likedByMe,
                                      );
                                      ref.invalidate(momentsProvider);
                                    },
                              icon: Icon(
                                post.likedByMe
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                              ),
                              label: Text('${post.likeCount}'),
                            ),
                            TextButton.icon(
                              onPressed: () => unawaited(
                                _openComments(context, ref, post.id),
                              ),
                              icon: const Icon(Icons.chat_bubble_outline),
                              label: Text('${post.commentCount}'),
                            ),
                            TextButton.icon(
                              onPressed: () => unawaited(
                                _giftMoment(context, ref, post.authorId, post.id),
                              ),
                              icon: const Icon(Icons.card_giftcard),
                              label: Text(l10n.giftAction),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Future<void> _openComments(
    BuildContext context,
    WidgetRef ref,
    String momentId,
  ) async {
    final l10n = AppLocalizations.of(context);
    final repo = ref.read(socialRepositoryProvider);
    if (repo == null) {
      return;
    }
    final comments = await repo.listComments(momentId);
    final controller = TextEditingController();
    if (!context.mounted) {
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            16 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.commentsTitle),
              SizedBox(
                height: 220,
                child: ListView(
                  children: [
                    for (final comment in comments)
                      ListTile(
                        dense: true,
                        title: Text(comment.authorName ?? 'Üye'),
                        subtitle: Text(comment.body),
                      ),
                  ],
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      decoration: InputDecoration(
                        hintText: l10n.commentHint,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () async {
                      final user = ref.read(authUserProvider);
                      if (user == null || controller.text.trim().isEmpty) {
                        return;
                      }
                      await repo.addComment(
                        momentId: momentId,
                        authorId: user.id,
                        body: controller.text,
                      );
                      ref.invalidate(momentsProvider);
                      if (context.mounted) {
                        Navigator.pop(context);
                      }
                    },
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
    controller.dispose();
  }

  Future<void> _giftMoment(
    BuildContext context,
    WidgetRef ref,
    String receiverId,
    String momentId,
  ) async {
    final gifts = ref.read(giftCatalogProvider).value ??
        await ref.read(roomsRepositoryProvider)?.fetchGifts() ??
        const [];
    if (gifts.isEmpty || !context.mounted) {
      return;
    }
    final gift = gifts.first;
    try {
      await ref.read(socialRepositoryProvider)?.giftMoment(
            giftId: gift.id,
            receiverId: receiverId,
            momentId: momentId,
          );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).giftSent)),
        );
      }
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlySocialError(error))),
        );
      }
    }
  }
}
