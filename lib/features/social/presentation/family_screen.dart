import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/routing/routes.dart';
import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/core/theme/app_surfaces.dart';
import 'package:hadikonus/features/social/data/social_repository.dart';
import 'package:hadikonus/features/social/presentation/family_emblem.dart';
import 'package:hadikonus/l10n/generated/app_localizations.dart';

class FamilyScreen extends ConsumerWidget {
  const FamilyScreen({super.key});

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(l10n.createFamilyTitle),
          content: TextField(
            controller: controller,
            decoration: InputDecoration(labelText: l10n.familyNameLabel),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancelAction),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.createAction),
            ),
          ],
        );
      },
    );
    final name = controller.text.trim();
    controller.dispose();
    if (ok != true || name.isEmpty) {
      return;
    }
    try {
      final id = await ref.read(socialRepositoryProvider)?.createFamily(name);
      ref.invalidate(myFamilyProvider);
      ref.invalidate(familiesProvider);
      if (context.mounted && id != null) {
        await context.push(AppRoutes.familyDetailPath(id));
      }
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
    final s = AppSurfaces.of(context);
    final mine = ref.watch(myFamilyProvider);
    final families = ref.watch(familiesProvider);
    final cp = ref.watch(myCpProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        Card(
          color: s.card,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.cpTitle,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: s.ink,
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  cp.value == null
                      ? l10n.cpEmpty
                      : l10n.cpWith(cp.value!.otherDisplayName),
                  style: TextStyle(color: s.muted),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          color: s.card,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.myFamilyTitle,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: s.ink,
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 8),
                if (mine.value == null) ...[
                  Text(l10n.noFamilyYet, style: TextStyle(color: s.muted)),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: () => unawaited(_create(context, ref)),
                    child: Text(l10n.createFamilyAction),
                  ),
                ] else ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: AppColors.gold.withValues(alpha: 0.2),
                      child: Icon(
                        familyEmblemIcon(mine.value!.emblemKey),
                        color: AppColors.goldDeep,
                      ),
                    ),
                    title: Text(
                      mine.value!.name,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: s.ink,
                      ),
                    ),
                    subtitle: Text(
                      '${l10n.familyStats(mine.value!.level, mine.value!.memberCount)} · ${mine.value!.xp} XP',
                      style: TextStyle(color: s.muted),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push(
                      AppRoutes.familyDetailPath(mine.value!.id),
                    ),
                  ),
                  if (mine.value!.bio.isNotEmpty)
                    Text(mine.value!.bio, style: TextStyle(color: s.muted)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: () => context.push(
                          AppRoutes.familyChatPath(mine.value!.id),
                        ),
                        icon: const Icon(Icons.forum_outlined),
                        label: const Text('Klan sohbeti'),
                      ),
                      OutlinedButton(
                        onPressed: () => context.push(
                          AppRoutes.familyDetailPath(mine.value!.id),
                        ),
                        child: const Text('Yönet / düzenle'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          l10n.familiesTitle,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: s.ink,
                fontWeight: FontWeight.w900,
              ),
        ),
        const SizedBox(height: 8),
        families.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Text(friendlySocialError(error)),
          data: (items) {
            if (items.isEmpty) {
              return Text(l10n.noFamiliesYet, style: TextStyle(color: s.muted));
            }
            return Column(
              children: [
                for (final family in items)
                  Card(
                    color: s.card,
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.gold.withValues(alpha: 0.15),
                        child: Icon(
                          familyEmblemIcon(family.emblemKey),
                          color: AppColors.goldDeep,
                          size: 18,
                        ),
                      ),
                      title: Text(
                        family.name,
                        style: TextStyle(
                          color: s.ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      subtitle: Text(
                        '${l10n.familyStats(family.level, family.memberCount)} · ${family.xp} XP',
                        style: TextStyle(color: s.muted),
                      ),
                      trailing: mine.value == null
                          ? TextButton(
                              onPressed: () async {
                                try {
                                  await ref
                                      .read(socialRepositoryProvider)
                                      ?.joinFamily(family.id);
                                  ref.invalidate(myFamilyProvider);
                                  ref.invalidate(familiesProvider);
                                  if (context.mounted) {
                                    await context.push(
                                      AppRoutes.familyDetailPath(family.id),
                                    );
                                  }
                                } on Object catch (error) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          friendlySocialError(error),
                                        ),
                                      ),
                                    );
                                  }
                                }
                              },
                              child: Text(l10n.joinAction),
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
  }
}
