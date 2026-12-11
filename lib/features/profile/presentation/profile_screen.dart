import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/routing/routes.dart';
import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/features/auth/presentation/auth_controller.dart';
import 'package:hadikonus/features/profile/data/profile_repository.dart';
import 'package:hadikonus/features/profile/presentation/widgets/user_id_badges.dart';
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
      body: profile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('$error')),
        data: (value) {
          if (value == null) {
            return Center(child: Text(l10n.profileMissing));
          }
          return CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 220,
                pinned: true,
                backgroundColor: AppColors.night,
                actions: [
                  IconButton(
                    tooltip: l10n.settingsTitle,
                    onPressed: () => context.push(AppRoutes.settings),
                    icon: const Icon(Icons.settings_outlined),
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (value.coverUrl != null && value.coverUrl!.isNotEmpty)
                        Image.network(
                          value.coverUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const ColoredBox(
                            color: AppColors.nightPanel,
                          ),
                        )
                      else
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0xFF1B0E18),
                                AppColors.nightPanel,
                                AppColors.night,
                              ],
                            ),
                          ),
                        ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Color(0xCC0A0709),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 20,
                        right: 20,
                        bottom: 20,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.gold,
                                  width: 2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.gold.withValues(
                                      alpha: 0.35,
                                    ),
                                    blurRadius: 12,
                                  ),
                                ],
                              ),
                              child: CircleAvatar(
                                radius: 40,
                                backgroundColor: AppColors.nightChip,
                                backgroundImage:
                                    value.avatarUrl != null &&
                                        value.avatarUrl!.isNotEmpty
                                    ? NetworkImage(value.avatarUrl!)
                                    : null,
                                child:
                                    value.avatarUrl == null ||
                                        value.avatarUrl!.isEmpty
                                    ? Text(
                                        value.displayName.isEmpty
                                            ? '?'
                                            : value.displayName
                                                  .substring(0, 1)
                                                  .toUpperCase(),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 28,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      )
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    value.displayName,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  if (value.username != null)
                                    Text(
                                      '@${value.username}',
                                      style: const TextStyle(
                                        color: Colors.white70,
                                      ),
                                    ),
                                  const SizedBox(height: 6),
                                  UserIdBadges(
                                    publicId: value.publicId,
                                    luckyId: value.luckyId,
                                    onDark: true,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${l10n.levelLabel}: ${value.level}',
                                    style: const TextStyle(
                                      color: AppColors.nightGold,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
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
                  ]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
