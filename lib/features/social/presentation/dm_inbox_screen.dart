import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/routing/routes.dart';
import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/core/theme/app_surfaces.dart';
import 'package:hadikonus/features/social/data/social_models.dart';
import 'package:hadikonus/features/social/data/social_repository.dart';
import 'package:hadikonus/features/social/presentation/family_emblem.dart';
import 'package:hadikonus/l10n/generated/app_localizations.dart';

class DmInboxScreen extends ConsumerWidget {
  const DmInboxScreen({super.key});

  Future<void> _startChat(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController();
    List<ProfileSearchHit> hits = const [];
    final selected = await showModalBottomSheet<ProfileSearchHit>(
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
                children: [
                  Text(
                    l10n.newMessageTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller,
                    decoration: InputDecoration(
                      hintText: l10n.searchPeopleHint,
                    ),
                    onChanged: (value) async {
                      final repo = ref.read(socialRepositoryProvider);
                      final next = await repo?.searchProfiles(value) ?? const [];
                      setModal(() => hits = next);
                    },
                  ),
                  SizedBox(
                    height: 240,
                    child: ListView.builder(
                      itemCount: hits.length,
                      itemBuilder: (context, index) {
                        final hit = hits[index];
                        return ListTile(
                          title: Text(hit.displayName),
                          subtitle: hit.username == null
                              ? null
                              : Text('@${hit.username}'),
                          onTap: () => Navigator.pop(context, hit),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    controller.dispose();
    if (selected != null && context.mounted) {
      await context.push(AppRoutes.dmPath(selected.id));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final threads = ref.watch(dmThreadsProvider);
    final family = ref.watch(myFamilyProvider);

    final s = AppSurfaces.of(context);
    return Scaffold(
      backgroundColor: s.page,
      appBar: AppBar(
        backgroundColor: s.card,
        foregroundColor: s.ink,
        title: Text(
          l10n.navWallet,
          style: TextStyle(fontWeight: FontWeight.w900, color: s.ink),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => unawaited(_startChat(context, ref)),
        child: const Icon(Icons.message),
      ),
      body: threads.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Text(
            friendlySocialError(error),
            style: TextStyle(color: s.ink),
          ),
        ),
        data: (items) {
          final clan = family.value;
          final empty = items.isEmpty && clan == null;
          if (empty) {
            return Center(
              child: Text(
                l10n.noMessagesYet,
                style: TextStyle(color: s.muted),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(dmThreadsProvider);
              ref.invalidate(myFamilyProvider);
              await ref.read(dmThreadsProvider.future);
            },
            child: ListView.separated(
              itemCount: items.length + (clan != null ? 1 : 0),
              separatorBuilder: (_, _) => Divider(height: 1, color: s.divider),
              itemBuilder: (context, index) {
                if (clan != null && index == 0) {
                  return Material(
                    color: s.card,
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.gold.withValues(alpha: 0.22),
                        child: Icon(
                          familyEmblemIcon(clan.emblemKey),
                          color: AppColors.goldDeep,
                        ),
                      ),
                      title: Text(
                        'Klan · ${clan.name}',
                        style: TextStyle(
                          color: s.ink,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      subtitle: Text(
                        'Klan üyeleriyle toplu sohbet',
                        style: TextStyle(color: s.muted),
                      ),
                      trailing: const Icon(Icons.forum_outlined),
                      onTap: () => context.push(
                        AppRoutes.familyChatPath(clan.id),
                      ),
                    ),
                  );
                }
                final thread = items[clan != null ? index - 1 : index];
                return Material(
                  color: s.card,
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: s.panel,
                      child: Text(
                        thread.otherDisplayName.isEmpty
                            ? '?'
                            : thread.otherDisplayName
                                .substring(0, 1)
                                .toUpperCase(),
                        style: TextStyle(color: s.ink),
                      ),
                    ),
                    title: Text(
                      thread.otherDisplayName,
                      style: TextStyle(
                        color: s.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      thread.lastBody ?? '',
                      style: TextStyle(color: s.muted),
                    ),
                    onTap: () => context.push(
                      AppRoutes.dmPath(thread.otherUserId),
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
}
