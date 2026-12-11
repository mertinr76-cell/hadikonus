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
      backgroundColor: AppColors.night,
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
                expandedHeight: 230,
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
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFF4A148C),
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
                            colors: [Colors.transparent, Color(0xE60A0709)],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 20,
                        right: 20,
                        bottom: 18,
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
                              ),
                              child: CircleAvatar(
                                radius: 38,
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
                                          fontSize: 26,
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
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.coral.withValues(
                                        alpha: 0.25,
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: AppColors.coral.withValues(
                                          alpha: 0.6,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      'LV ${value.level}',
                                      style: const TextStyle(
                                        color: AppColors.nightGold,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                      ),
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
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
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
                          onTap: () => context.go(AppRoutes.wallet),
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
                          onTap: () => context.go(AppRoutes.wallet),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 4,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.9,
                    children: [
                      _HubTile(
                        icon: Icons.storefront_rounded,
                        label: l10n.hubShop,
                        color: const Color(0xFFFF8A65),
                        onTap: () => context.go(AppRoutes.mall),
                      ),
                      _HubTile(
                        icon: Icons.workspace_premium_rounded,
                        label: l10n.hubNoble,
                        color: AppColors.gold,
                        onTap: () => context.push(AppRoutes.leaderboard),
                      ),
                      _HubTile(
                        icon: Icons.stars_rounded,
                        label: l10n.hubLevel,
                        color: const Color(0xFF4FC3F7),
                        onTap: () => context.push(AppRoutes.editProfile),
                      ),
                      _HubTile(
                        icon: Icons.groups_rounded,
                        label: l10n.hubFamily,
                        color: const Color(0xFFBA68C8),
                        onTap: () => context.go(AppRoutes.social),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    if (value.bio.isNotEmpty) ...[
                      Text(
                        value.bio,
                        style: const TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (user?.email != null)
                      Text(
                        user!.email!,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.45),
                          fontSize: 12,
                        ),
                      ),
                    if (cp.value != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        l10n.cpWith(cp.value!.otherDisplayName),
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                    if (family.value != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        '${l10n.myFamilyTitle}: ${family.value!.name} · Lv ${family.value!.level}',
                        style: const TextStyle(color: Colors.white),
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
      child: Ink(
        decoration: BoxDecoration(
          color: AppColors.nightPanel,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
