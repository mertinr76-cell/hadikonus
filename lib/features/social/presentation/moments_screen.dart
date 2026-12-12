import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/core/theme/app_surfaces.dart';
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
                    onPressed: () async {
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

    final s = AppSurfaces.of(context);
    return Scaffold(
      backgroundColor: s.page,
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.tealDeep,
        onPressed: () => unawaited(_compose(context, ref)),
        child: const Icon(Icons.edit, color: Colors.white),
      ),
      body: moments.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Text(
            friendlySocialError(error),
            style: TextStyle(color: s.ink),
          ),
        ),
        data: (items) {
          if (items.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.auto_awesome,
                    size: 64,
                    color: AppColors.teal.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.noMomentsYet,
                    style: TextStyle(color: s.muted),
                  ),
                ],
              ),
            );
          }
          return RefreshIndicator(
            color: AppColors.tealDeep,
            onRefresh: () async {
              ref.invalidate(momentsProvider);
              await ref.read(momentsProvider.future);
            },
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 100),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final post = items[index];
                final initial = (post.authorName ?? '?').substring(0, 1);
                return Container(
                  decoration: BoxDecoration(
                    color: s.card,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: AppColors.teal.withValues(
                              alpha: 0.2,
                            ),
                            child: Text(
                              initial.toUpperCase(),
                              style: TextStyle(
                                color: s.isDark
                                    ? AppColors.teal
                                    : AppColors.tealDeep,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  post.authorName ?? 'Üye',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: s.ink,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 4,
                                  children: [
                                    _Badge(
                                      'LV',
                                      AppColors.coral,
                                    ),
                                    _Badge(
                                      'HOT',
                                      const Color(0xFF7C4DFF),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (post.body.trim().isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          post.body,
                          style: const TextStyle(
                            color: AppColors.ink,
                            height: 1.35,
                          ),
                        ),
                      ],
                      if (post.mediaPath != null) ...[
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            post.mediaPath!,
                            height: 200,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                const SizedBox(height: 40),
                          ),
                        ),
                      ],
                      const SizedBox(height: 4),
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
                              color: post.likedByMe
                                  ? AppColors.coral
                                  : Colors.black45,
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
                          const Spacer(),
                          TextButton(
                            onPressed: () => unawaited(
                              _giftMoment(
                                context,
                                ref,
                                post.authorId,
                                post.id,
                              ),
                            ),
                            child: Text(l10n.giftAction),
                          ),
                        ],
                      ),
                    ],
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

class _Badge extends StatelessWidget {
  const _Badge(this.label, this.color);

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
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
