import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/routing/routes.dart';
import 'package:hadikonus/features/auth/presentation/auth_controller.dart';
import 'package:hadikonus/features/profile/data/profile_repository.dart';
import 'package:hadikonus/features/social/data/social_repository.dart';
import 'package:hadikonus/l10n/generated/app_localizations.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(myProfileProvider);
    final user = ref.watch(authUserProvider);
    final cp = ref.watch(myCpProvider);
    final family = ref.watch(myFamilyProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.profileTitle),
        actions: [
          IconButton(
            tooltip: l10n.settingsTitle,
            onPressed: () => context.push(AppRoutes.settings),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: profile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('$error')),
        data: (value) {
          if (value == null) {
            return Center(child: Text(l10n.profileMissing));
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              CircleAvatar(
                radius: 40,
                child: Text(
                  value.displayName.isEmpty
                      ? '?'
                      : value.displayName.substring(0, 1).toUpperCase(),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                value.displayName,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (value.username != null) Text('@${value.username}'),
              if (value.luckyId != null)
                Text('${l10n.luckyIdLabel}: ${value.luckyId}'),
              const SizedBox(height: 8),
              Text('${l10n.levelLabel}: ${value.level}'),
              Text(user?.email ?? ''),
              if (value.bio.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(value.bio),
              ],
              if (cp.value != null) ...[
                const SizedBox(height: 12),
                Text(l10n.cpWith(cp.value!.otherDisplayName)),
              ],
              if (family.value != null) ...[
                const SizedBox(height: 8),
                Text(
                  '${l10n.myFamilyTitle}: ${family.value!.name} · Lv ${family.value!.level}',
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => context.push(AppRoutes.editProfile),
                child: Text(l10n.editProfile),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                key: const Key('sign-out'),
                onPressed: () async {
                  await ref.read(authActionProvider.notifier).signOut();
                  if (context.mounted) {
                    context.go(AppRoutes.login);
                  }
                },
                child: Text(l10n.signOut),
              ),
            ],
          );
        },
      ),
    );
  }
}
