import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/routing/routes.dart';
import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/core/theme/app_surfaces.dart';
import 'package:hadikonus/features/auth/presentation/auth_controller.dart';
import 'package:hadikonus/features/rooms/data/rooms_repository.dart';
import 'package:hadikonus/features/social/data/social_models.dart';
import 'package:hadikonus/features/social/data/social_repository.dart';
import 'package:hadikonus/features/social/presentation/family_emblem.dart';

class FamilyDetailScreen extends ConsumerWidget {
  const FamilyDetailScreen({super.key, required this.familyId});

  final String familyId;

  Future<void> _editProfile(BuildContext context, WidgetRef ref, FamilyInfo family) async {
    final nameCtrl = TextEditingController(text: family.name);
    final bioCtrl = TextEditingController(text: family.bio);
    var emblem = family.emblemKey;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                8,
                16,
                16 + MediaQuery.viewInsetsOf(ctx).bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Klanı düzenle',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Klan adı'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: bioCtrl,
                    maxLength: 200,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Biyografi'),
                  ),
                  const SizedBox(height: 8),
                  const Text('Sembol', style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final key in FamilyEmblems.keys)
                        ChoiceChip(
                          selected: emblem == key,
                          label: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(familyEmblemIcon(key), size: 16),
                              const SizedBox(width: 4),
                              Text(FamilyEmblems.labelTr(key)),
                            ],
                          ),
                          onSelected: (_) => setModal(() => emblem = key),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Kaydet'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    final name = nameCtrl.text.trim();
    final bio = bioCtrl.text.trim();
    nameCtrl.dispose();
    bioCtrl.dispose();
    if (ok != true) {
      return;
    }
    try {
      await ref.read(socialRepositoryProvider)?.updateFamilyProfile(
            familyId: family.id,
            name: name,
            bio: bio,
            emblemKey: emblem,
          );
      ref.invalidate(myFamilyProvider);
      ref.invalidate(familiesProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Klan güncellendi')),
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

  Future<void> _setRole(
    BuildContext context,
    WidgetRef ref,
    FamilyMemberInfo member,
    String role,
  ) async {
    try {
      await ref.read(socialRepositoryProvider)?.setFamilyMemberRole(
            familyId: familyId,
            userId: member.userId,
            role: role,
          );
      ref.invalidate(familyMembersProvider(familyId));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              role == 'elder'
                  ? '${member.displayName} yönetici oldu'
                  : '${member.displayName} üye yapıldı',
            ),
          ),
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

  Future<void> _leave(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Klandan ayrıl'),
        content: const Text('Emin misin?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ayrıl'),
          ),
        ],
      ),
    );
    if (ok != true) {
      return;
    }
    try {
      await ref.read(socialRepositoryProvider)?.leaveFamily();
      ref.invalidate(myFamilyProvider);
      ref.invalidate(familiesProvider);
      if (context.mounted) {
        context.pop();
      }
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlySocialError(error))),
        );
      }
    }
  }

  Future<void> _joinRoom(
    BuildContext context,
    WidgetRef ref,
    FamilyMemberRoom room,
  ) async {
    final repo = ref.read(roomsRepositoryProvider);
    if (repo == null) {
      return;
    }
    try {
      await repo.joinRoom(roomId: room.roomId);
      if (context.mounted) {
        await context.push(AppRoutes.roomPath(room.roomId));
      }
    } on Object catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyRoomError(error))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppSurfaces.of(context);
    final me = ref.watch(authUserProvider)?.id;
    final familyAsync = ref.watch(myFamilyProvider);
    final members = ref.watch(familyMembersProvider(familyId));
    final rooms = ref.watch(familyMemberRoomsProvider(familyId));

    return Scaffold(
      backgroundColor: s.page,
      appBar: AppBar(
        backgroundColor: s.card,
        foregroundColor: s.ink,
        title: Text(
          'Klan',
          style: TextStyle(fontWeight: FontWeight.w900, color: s.ink),
        ),
        actions: [
          IconButton(
            tooltip: 'Klan sohbeti',
            onPressed: () => context.push(
              AppRoutes.familyChatPath(familyId),
            ),
            icon: const Icon(Icons.forum_outlined),
          ),
        ],
      ),
      body: familyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(friendlySocialError(e))),
        data: (family) {
          if (family == null || family.id != familyId) {
            return Center(
              child: Text(
                'Bu klana üye değilsin',
                style: TextStyle(color: s.muted),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              Card(
                color: s.card,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor:
                                AppColors.gold.withValues(alpha: 0.2),
                            child: Icon(
                              familyEmblemIcon(family.emblemKey),
                              color: AppColors.goldDeep,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  family.name,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 20,
                                    color: s.ink,
                                  ),
                                ),
                                Text(
                                  'SV ${family.level} · ${family.xp} XP · ${family.memberCount} üye',
                                  style: TextStyle(color: s.muted, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (family.bio.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(family.bio, style: TextStyle(color: s.ink)),
                      ],
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: () => context.push(
                              AppRoutes.familyChatPath(familyId),
                            ),
                            icon: const Icon(Icons.forum_outlined),
                            label: const Text('Klan sohbeti'),
                          ),
                          if (family.canManage)
                            OutlinedButton.icon(
                              onPressed: () => unawaited(
                                _editProfile(context, ref, family),
                              ),
                              icon: const Icon(Icons.edit_outlined),
                              label: const Text('Düzenle'),
                            ),
                          TextButton(
                            onPressed: () => unawaited(_leave(context, ref)),
                            child: const Text('Ayrıl'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Üye odaları',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  color: s.ink,
                ),
              ),
              const SizedBox(height: 8),
              rooms.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text(friendlySocialError(e)),
                data: (items) {
                  if (items.isEmpty) {
                    return Text(
                      'Üyelerin aktif odası yok.',
                      style: TextStyle(color: s.muted),
                    );
                  }
                  return Column(
                    children: [
                      for (final room in items)
                        Card(
                          color: s.card,
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: s.panel,
                              backgroundImage:
                                  room.coverUrl != null &&
                                      room.coverUrl!.isNotEmpty
                                  ? NetworkImage(room.coverUrl!)
                                  : null,
                              child: room.coverUrl == null ||
                                      room.coverUrl!.isEmpty
                                  ? Icon(
                                      room.isLocked
                                          ? Icons.lock
                                          : Icons.graphic_eq,
                                      color: s.ink,
                                    )
                                  : null,
                            ),
                            title: Text(
                              room.title,
                              style: TextStyle(
                                color: s.ink,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            subtitle: Text(
                              room.ownerName,
                              style: TextStyle(color: s.muted),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => unawaited(
                              _joinRoom(context, ref, room),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              Text(
                'Üyeler',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  color: s.ink,
                ),
              ),
              const SizedBox(height: 8),
              members.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text(friendlySocialError(e)),
                data: (items) {
                  return Column(
                    children: [
                      for (final m in items)
                        Card(
                          color: s.card,
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: s.panel,
                              backgroundImage:
                                  m.avatarUrl != null && m.avatarUrl!.isNotEmpty
                                  ? NetworkImage(m.avatarUrl!)
                                  : null,
                              child: m.avatarUrl == null || m.avatarUrl!.isEmpty
                                  ? Text(
                                      m.displayName.substring(0, 1).toUpperCase(),
                                      style: TextStyle(color: s.ink),
                                    )
                                  : null,
                            ),
                            title: Text(
                              m.displayName,
                              style: TextStyle(
                                color: s.ink,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            subtitle: Text(
                              m.isLeader
                                  ? 'Lider'
                                  : m.isElder
                                      ? 'Yönetici'
                                      : 'Üye',
                              style: TextStyle(color: s.muted),
                            ),
                            trailing: family.isLeader &&
                                    m.userId != me &&
                                    !m.isLeader
                                ? PopupMenuButton<String>(
                                    onSelected: (value) => unawaited(
                                      _setRole(context, ref, m, value),
                                    ),
                                    itemBuilder: (_) => [
                                      if (!m.isElder)
                                        const PopupMenuItem(
                                          value: 'elder',
                                          child: Text('Yönetici yap'),
                                        ),
                                      if (m.isElder)
                                        const PopupMenuItem(
                                          value: 'member',
                                          child: Text('Üyeliğe düşür'),
                                        ),
                                    ],
                                  )
                                : null,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
