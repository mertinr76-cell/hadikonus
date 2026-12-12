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
    final wallet = ref.watch(myWalletProvider);
    final user = ref.watch(authUserProvider);
    final cp = ref.watch(myCpProvider);
    final family = ref.watch(myFamilyProvider);

    return Scaffold(
      backgroundColor: AppColors.paper,
      body: profile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('$error')),
        data: (value) {
          if (value == null) {
            return Center(child: Text(l10n.profileMissing));
          }
          return CustomScrollView(
            slivers: [
              // Light header like Falla "Ben"
              SliverAppBar(
                pinned: true,
                backgroundColor: Colors.white,
                actions: [
                  IconButton(
                    tooltip: l10n.settingsTitle,
                    onPressed: () => context.push(AppRoutes.settings),
                    icon: const Icon(Icons.settings_outlined),
                  ),
                ],
                expandedHeight: 160,
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    color: Colors.white,
                    padding: const EdgeInsets.fromLTRB(16, 72, 16, 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        GestureDetector(
                          onTap: () => context.push(AppRoutes.editProfile),
                          child: CircleAvatar(
                            radius: 36,
                            backgroundColor: AppColors.teal.withValues(
                              alpha: 0.2,
                            ),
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
                                      fontWeight: FontWeight.w800,
                                      fontSize: 24,
                                    ),
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                value.displayName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 18,
                                  color: AppColors.ink,
                                ),
                              ),
                              if (value.username != null)
                                Text(
                                  '@${value.username}',
                                  style: const TextStyle(color: Colors.black54),
                                ),
                              const SizedBox(height: 4),
                              UserIdBadges(
                                publicId: value.publicId,
                                luckyId: value.luckyId,
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 6,
                                children: [
                                  _Pill('LV ${value.level}', AppColors.coral),
                                  if (value.hasLuckyId)
                                    _Pill('SVIP', AppColors.goldDeep),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: _CurrencyCard(
                          title: l10n.diamondsLabel,
                          value: '${wallet.value?.diamonds ?? 0}',
                          gradient: const [
                            Color(0xFF7C4DFF),
                            Color(0xFF512DA8),
                          ],
                          icon: Icons.diamond,
                          onTap: () => context.push('/wallet'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _CurrencyCard(
                          title: l10n.coinsLabel,
                          value: '${wallet.value?.coins ?? 0}',
                          gradient: const [
                            Color(0xFFFFC107),
                            Color(0xFFFF6F00),
                          ],
                          icon: Icons.monetization_on,
                          onTap: () => context.push('/wallet'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 4,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 0.85,
                      children: [
                        _HubTile(
                          icon: Icons.emoji_events,
                          label: l10n.hubAchievement,
                          color: const Color(0xFFFF8A65),
                          onTap: () => context.push(AppRoutes.leaderboard),
                        ),
                        _HubTile(
                          icon: Icons.workspace_premium,
                          label: l10n.hubNoble,
                          color: AppColors.gold,
                          onTap: () => context.push('/mall'),
                        ),
                        _HubTile(
                          icon: Icons.sports_esports,
                          label: l10n.hubGames,
                          color: const Color(0xFFE53935),
                          onTap: () => context.go(AppRoutes.games),
                        ),
                        _HubTile(
                          icon: Icons.stars,
                          label: l10n.hubLevel,
                          color: const Color(0xFF43A047),
                          onTap: () => context.push(AppRoutes.editProfile),
                        ),
                        _HubTile(
                          icon: Icons.shopping_bag,
                          label: l10n.hubShop,
                          color: const Color(0xFF66BB6A),
                          onTap: () => context.push('/mall'),
                        ),
                        _HubTile(
                          icon: Icons.badge,
                          label: l10n.specialIdTitle,
                          color: const Color(0xFF42A5F5),
                          onTap: () => context.push(AppRoutes.specialId),
                        ),
                        _HubTile(
                          icon: Icons.groups,
                          label: l10n.hubFamily,
                          color: const Color(0xFFAB47BC),
                          onTap: () => context.go(AppRoutes.social),
                        ),
                        _HubTile(
                          icon: Icons.settings,
                          label: l10n.settingsTitle,
                          color: const Color(0xFF78909C),
                          onTap: () => context.push(AppRoutes.settings),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    if (value.bio.isNotEmpty) ...[
                      Text(value.bio),
                      const SizedBox(height: 12),
                    ],
                    if (user?.email != null)
                      Text(
                        user!.email!,
                        style: const TextStyle(
                          color: Colors.black45,
                          fontSize: 12,
                        ),
                      ),
                    if (cp.value != null) ...[
                      const SizedBox(height: 12),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.favorite, color: AppColors.coral),
                        title: Text(l10n.cpWith(cp.value!.otherDisplayName)),
                      ),
                    ],
                    if (family.value != null) ...[
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.groups),
                        title: Text(
                          '${l10n.myFamilyTitle}: ${family.value!.name} · Lv ${family.value!.level}',
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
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

class _Pill extends StatelessWidget {
  const _Pill(this.label, this.color);
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _CurrencyCard extends StatelessWidget {
  const _CurrencyCard({
    required this.title,
    required this.value,
    required this.gradient,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String value;
  final List<Color> gradient;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Ink(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(colors: gradient),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  Text(
                    value,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HubTile extends StatelessWidget {
  const _HubTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: color.withValues(alpha: 0.15),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
