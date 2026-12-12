import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/routing/routes.dart';
import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/features/home/presentation/daily_reward_dialog.dart';
import 'package:hadikonus/features/mall/data/svip_repository.dart';
import 'package:hadikonus/features/profile/data/profile_repository.dart';
import 'package:hadikonus/features/profile/presentation/widgets/gender_badge.dart';
import 'package:hadikonus/features/profile/presentation/widgets/level_pills.dart';
import 'package:hadikonus/features/profile/presentation/widgets/user_id_badges.dart';
import 'package:hadikonus/features/social/data/social_repository.dart';
import 'package:hadikonus/l10n/generated/app_localizations.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(myProfileProvider);
    final card = ref.watch(myProfileCardProvider);
    final svip = ref.watch(mySvipProvider);
    final gender = ref.watch(myGenderProvider).value;
    final cp = ref.watch(myCpProvider);
    final family = ref.watch(myFamilyProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pageBg = isDark ? const Color(0xFF0E1116) : const Color(0xFFF3F5F8);
    final cardBg = isDark ? const Color(0xFF171B22) : Colors.white;
    final ink = isDark ? Colors.white : AppColors.ink;
    final muted = isDark ? Colors.white54 : Colors.black45;

    return Scaffold(
      backgroundColor: pageBg,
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
                pinned: true,
                backgroundColor: cardBg,
                foregroundColor: ink,
                elevation: 0,
                actions: [
                  IconButton(
                    tooltip: l10n.settingsTitle,
                    onPressed: () => context.push(AppRoutes.settings),
                    icon: const Icon(Icons.settings_outlined),
                  ),
                ],
                expandedHeight: 148,
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    color: cardBg,
                    padding: const EdgeInsets.fromLTRB(16, 68, 16, 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GestureDetector(
                          onTap: () => context.push(AppRoutes.editProfile),
                          child: Container(
                            padding: const EdgeInsets.all(2.5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFFFFD54F),
                                  Color(0xFFFF2D95),
                                  Color(0xFF00E5FF),
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFFF2D95)
                                      .withValues(alpha: 0.28),
                                  blurRadius: 12,
                                ),
                              ],
                            ),
                            child: CircleAvatar(
                              radius: 34,
                              backgroundColor: Colors.white,
                              backgroundImage: value.avatarUrl != null &&
                                      value.avatarUrl!.isNotEmpty
                                  ? NetworkImage(value.avatarUrl!)
                                  : null,
                              child: value.avatarUrl == null ||
                                      value.avatarUrl!.isEmpty
                                  ? Text(
                                      value.displayName.isEmpty
                                          ? '?'
                                          : value.displayName
                                              .substring(0, 1)
                                              .toUpperCase(),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 24,
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      value.displayName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 18,
                                        color: ink,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  GestureDetector(
                                    onTap: () => context.push(AppRoutes.svip),
                                    child: _FancyBadge(
                                      label: () {
                                        final fromProfile = value.svipLevel;
                                        final fromLocal =
                                            svip.value?.level ?? 0;
                                        final lv = fromProfile > fromLocal
                                            ? fromProfile
                                            : fromLocal;
                                        return lv > 0 ? 'SVIP$lv' : 'SVIP';
                                      }(),
                                      colors: const [
                                        Color(0xFFFF6E40),
                                        Color(0xFFFFAB40),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  _FancyBadge(
                                    label: 'LV.${value.level}',
                                    colors: const [
                                      Color(0xFFB8860B),
                                      Color(0xFFFFD54F),
                                    ],
                                  ),
                                ],
                              ),
                              if (value.username != null)
                                Text(
                                  '@${value.username}',
                                  style: TextStyle(
                                    color: muted,
                                    fontSize: 12,
                                  ),
                                ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  UserIdBadges(
                                    publicId: value.publicId,
                                    luckyId: value.luckyId,
                                    onDark: isDark,
                                  ),
                                  GenderBadge(
                                    gender: gender ?? value.gender,
                                    compact: true,
                                    onDark: isDark,
                                  ),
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
              // Seviye rozetleri app bar dışında — taşma şeridi olmasın.
              SliverToBoxAdapter(
                child: Container(
                  color: cardBg,
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LevelPillsRow(
                        wealthLevel: card.value?.wealthLevel ?? 1,
                        charmLevel: card.value?.charmLevel ?? 1,
                        activityLevel: card.value?.activityLevel ?? 1,
                        wealthXp: card.value?.wealthXp,
                        charmXp: card.value?.charmXp,
                        activityXp: card.value?.activityXp,
                        showProgress: true,
                        onTap: () => context.push(AppRoutes.levelInfo),
                      ),
                      if ((card.value?.wealthLevel ?? 0) >= 20 ||
                          (card.value?.activityLevel ?? 0) >= 5) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(99),
                            color: const Color(0xFFFFC94A).withValues(
                              alpha: 0.14,
                            ),
                            border: Border.all(
                              color: const Color(0xFFFFC94A).withValues(
                                alpha: 0.45,
                              ),
                            ),
                          ),
                          child: const Text(
                            'Salon yıldızı',
                            style: TextStyle(
                              color: Color(0xFFFFC94A),
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                      if (value.bio.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          value.bio,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Builder(
                        builder: (context) {
                          final social = ref.watch(mySocialCountsProvider);
                          final c = social.value;
                          return Row(
                            children: [
                              _StatChip(
                                label: 'Ziyaretçi',
                                value: '${c?.visitors ?? 0}',
                                dark: isDark,
                                onTap: () =>
                                    context.push(AppRoutes.notifications),
                              ),
                              _StatChip(
                                label: 'Takipçi',
                                value: '${c?.followers ?? 0}',
                                dark: isDark,
                                onTap: () =>
                                    context.push(AppRoutes.notifications),
                              ),
                              _StatChip(
                                label: 'Takip',
                                value: '${c?.following ?? 0}',
                                dark: isDark,
                                onTap: () =>
                                    context.push(AppRoutes.notifications),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              // —— Kozmetik vitrin + günlük ——
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Material(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Kozmetik vitrin',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: ink,
                                ),
                              ),
                              const Spacer(),
                              TextButton(
                                onPressed: () => context.push(AppRoutes.bag),
                                child: const Text('Çanta'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _EquipChip(
                                label: value.activeFrameId == null
                                    ? 'Çerçeve yok'
                                    : 'Çerçeve kuşanılı',
                                active: value.activeFrameId != null,
                              ),
                              _EquipChip(
                                label: value.activeBubbleId == null
                                    ? 'Balon yok'
                                    : 'Balon kuşanılı',
                                active: value.activeBubbleId != null,
                              ),
                              _EquipChip(
                                label: value.activeEntranceId == null
                                    ? 'Giriş yok'
                                    : 'Giriş kuşanılı',
                                active: value.activeEntranceId != null,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: () => unawaited(
                              maybeShowDailyRewardDialog(context, ref),
                            ),
                            icon: const Icon(Icons.card_giftcard, size: 18),
                            label: const Text('Günlük ödül'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // —— Cüzdan (VIP / SVIP kartları; düz altın-elmas yok) ——
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                  child: Material(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(18),
                    elevation: 0,
                    child: InkWell(
                      onTap: () => context.push('/wallet'),
                      borderRadius: BorderRadius.circular(18),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 10, 14),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Cüzdan',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                    color: ink,
                                  ),
                                ),
                                const Spacer(),
                                Icon(
                                  Icons.chevron_right,
                                  color: ink.withValues(alpha: 0.35),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _WalletPromoCard(
                                    title: 'VIP',
                                    subtitle: 'Altın · jeton',
                                    colors: isDark
                                        ? const [
                                            Color(0xFF3A3010),
                                            Color(0xFF5A4A12),
                                          ]
                                        : const [
                                            Color(0xFFFFF3C4),
                                            Color(0xFFFFE082),
                                          ],
                                    accent: const Color(0xFFFFD54F),
                                    icon: Icons.workspace_premium,
                                    onTap: () =>
                                        context.push('/wallet?tab=gold'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _WalletPromoCard(
                                    title: 'SVIP',
                                    subtitle: () {
                                      final fromProfile = value.svipLevel;
                                      final fromLocal = svip.value?.level ?? 0;
                                      final lv = fromProfile > fromLocal
                                          ? fromProfile
                                          : fromLocal;
                                      return lv > 0
                                          ? 'Seviye $lv'
                                          : 'Çekim ile yüksel';
                                    }(),
                                    colors: isDark
                                        ? const [
                                            Color(0xFF3A1A12),
                                            Color(0xFF5A2A1A),
                                          ]
                                        : const [
                                            Color(0xFFFFE0D6),
                                            Color(0xFFFFAB91),
                                          ],
                                    accent: const Color(0xFFFF8A65),
                                    icon: Icons.shield,
                                    onTap: () => context.push(AppRoutes.svip),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 4,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 6,
                      childAspectRatio: 0.82,
                      children: [
                        _HubTile(
                          icon: Icons.emoji_events,
                          label: l10n.hubAchievement,
                          color: const Color(0xFFFF8A65),
                          onTap: () => context.push(AppRoutes.leaderboard),
                        ),
                        _HubTile(
                          icon: Icons.shield,
                          label: 'SVIP',
                          color: const Color(0xFFFF6E40),
                          onTap: () => context.push(AppRoutes.svip),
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
                          onTap: () => context.push(AppRoutes.levelInfo),
                        ),
                        _HubTile(
                          icon: Icons.inventory_2,
                          label: 'Çanta',
                          color: const Color(0xFF7E57C2),
                          onTap: () => context.push(AppRoutes.bag),
                        ),
                        _HubTile(
                          icon: Icons.shopping_bag,
                          label: 'Öğe Dükkanı',
                          color: const Color(0xFF66BB6A),
                          onTap: () => context.push(AppRoutes.mall),
                        ),
                        _HubTile(
                          icon: Icons.badge,
                          label: l10n.specialIdTitle,
                          color: const Color(0xFF42A5F5),
                          onTap: () => context.push(AppRoutes.specialId),
                        ),
                        _HubTile(
                          icon: Icons.workspace_premium,
                          label: 'VIP',
                          color: const Color(0xFFEC407A),
                          onTap: () => context.push(AppRoutes.vip),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _MenuRow(
                      icon: Icons.favorite,
                      color: AppColors.coral,
                      title: 'Çift alanı',
                      dark: isDark,
                      subtitle: cp.value == null
                          ? null
                          : l10n.cpWith(cp.value!.otherDisplayName),
                      onTap: () => context.go(AppRoutes.social),
                    ),
                    const SizedBox(height: 8),
                    _MenuRow(
                      icon: Icons.groups,
                      color: const Color(0xFF5C6BC0),
                      title: 'Klan',
                      dark: isDark,
                      subtitle: family.value == null
                          ? null
                          : '${family.value!.name} · Lv ${family.value!.level}',
                      onTap: () => context.go(AppRoutes.social),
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

class _FancyBadge extends StatelessWidget {
  const _FancyBadge({required this.label, required this.colors});

  final String label;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        gradient: LinearGradient(colors: colors),
        boxShadow: [
          BoxShadow(
            color: colors.last.withValues(alpha: 0.35),
            blurRadius: 6,
          ),
        ],
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _EquipChip extends StatelessWidget {
  const _EquipChip({required this.label, required this.active});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        color: active
            ? const Color(0xFFFFC94A).withValues(alpha: 0.16)
            : Colors.white10,
        border: Border.all(
          color: active
              ? const Color(0xFFFFC94A).withValues(alpha: 0.5)
              : Colors.white24,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: active ? const Color(0xFFFFC94A) : Colors.white54,
          fontWeight: FontWeight.w700,
          fontSize: 11,
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.label,
    required this.value,
    this.dark = false,
    this.onTap,
  });

  final String label;
  final String value;
  final bool dark;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '$value ',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: dark ? Colors.white : AppColors.ink,
                  fontSize: 13,
                ),
              ),
              TextSpan(
                text: label,
                style: TextStyle(
                  color: dark
                      ? Colors.white54
                      : Colors.black.withValues(alpha: 0.45),
                  fontSize: 12,
                ),
              ),
            ],
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class _WalletPromoCard extends StatelessWidget {
  const _WalletPromoCard({
    required this.title,
    required this.subtitle,
    required this.colors,
    required this.accent,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final List<Color> colors;
  final Color accent;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Ink(
        height: 72,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
          border: Border.all(color: accent.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: accent,
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: accent.withValues(alpha: 0.75),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    accent.withValues(alpha: 0.85),
                    accent,
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.35),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.dark = false,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: dark ? const Color(0xFF171B22) : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: dark ? 0.22 : 0.12),
          child: Icon(icon, color: color),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: dark ? Colors.white : null,
          ),
        ),
        subtitle: subtitle == null
            ? null
            : Text(
                subtitle!,
                style: TextStyle(color: dark ? Colors.white54 : null),
              ),
        trailing: Icon(
          Icons.chevron_right,
          color: dark ? Colors.white38 : Colors.black38,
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
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  color.withValues(alpha: 0.22),
                  color.withValues(alpha: 0.08),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.18),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white70
                  : AppColors.ink,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
