import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/features/social/data/social_repository.dart';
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
      await ref.read(socialRepositoryProvider)?.createFamily(name);
      ref.invalidate(myFamilyProvider);
      ref.invalidate(familiesProvider);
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
    final mine = ref.watch(myFamilyProvider);
    final families = ref.watch(familiesProvider);
    final cp = ref.watch(myCpProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.cpTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  cp.value == null
                      ? l10n.cpEmpty
                      : l10n.cpWith(cp.value!.otherDisplayName),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.myFamilyTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                if (mine.value == null) ...[
                  Text(l10n.noFamilyYet),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: () => unawaited(_create(context, ref)),
                    child: Text(l10n.createFamilyAction),
                  ),
                ] else ...[
                  Text(
                    mine.value!.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    l10n.familyStats(
                      mine.value!.level,
                      mine.value!.memberCount,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          l10n.familiesTitle,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        families.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Text(friendlySocialError(error)),
          data: (items) {
            if (items.isEmpty) {
              return Text(l10n.noFamiliesYet);
            }
            return Column(
              children: [
                for (final family in items)
                  Card(
                    child: ListTile(
                      title: Text(family.name),
                      subtitle: Text(
                        l10n.familyStats(family.level, family.memberCount),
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
