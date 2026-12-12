import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/routing/routes.dart';
import 'package:hadikonus/features/auth/presentation/auth_controller.dart';
import 'package:hadikonus/features/profile/data/profile_card_models.dart';
import 'package:hadikonus/features/profile/data/profile_repository.dart';
import 'package:hadikonus/features/profile/presentation/widgets/gender_badge.dart';
import 'package:hadikonus/features/profile/presentation/widgets/level_pills.dart';
import 'package:hadikonus/features/rooms/data/room_models.dart';
import 'package:hadikonus/features/social/data/social_repository.dart';

Future<void> showRoomMemberCardSheet({
  required BuildContext context,
  required WidgetRef ref,
  required String userId,
  String? fallbackName,
  String? fallbackAvatar,
  VoidCallback? onGift,
  VoidCallback? onFollowRoom,
  VoidCallback? onMention,
  VoidCallback? onInviteMic,
  VoidCallback? onMute,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return _RoomMemberCardBody(
        userId: userId,
        fallbackName: fallbackName,
        fallbackAvatar: fallbackAvatar,
        onGift: onGift,
        onFollowRoom: onFollowRoom,
        onMention: onMention,
        onInviteMic: onInviteMic,
        onMute: onMute,
      );
    },
  );
}

class _RoomMemberCardBody extends ConsumerStatefulWidget {
  const _RoomMemberCardBody({
    required this.userId,
    this.fallbackName,
    this.fallbackAvatar,
    this.onGift,
    this.onFollowRoom,
    this.onMention,
    this.onInviteMic,
    this.onMute,
  });

  final String userId;
  final String? fallbackName;
  final String? fallbackAvatar;
  final VoidCallback? onGift;
  final VoidCallback? onFollowRoom;
  final VoidCallback? onMention;
  final VoidCallback? onInviteMic;
  final VoidCallback? onMute;

  @override
  ConsumerState<_RoomMemberCardBody> createState() =>
      _RoomMemberCardBodyState();
}

class _RoomMemberCardBodyState extends ConsumerState<_RoomMemberCardBody> {
  var _following = false;
  var _visitSent = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final me = ref.read(authUserProvider)?.id;
      final social = ref.read(socialRepositoryProvider);
      if (social == null || me == null || me == widget.userId) {
        return;
      }
      if (!_visitSent) {
        _visitSent = true;
        try {
          await social.recordProfileVisit(widget.userId);
        } on Object {
          // ignore
        }
      }
      try {
        final ok = await social.isFollowing(widget.userId);
        if (mounted) {
          setState(() => _following = ok);
        }
      } on Object {
        // ignore
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1A1F2A) : Colors.white;
    final ink = isDark ? Colors.white : const Color(0xFF1A1A1A);
    final muted = isDark ? Colors.white60 : Colors.black45;
    final async = ref.watch(profileCardProvider(widget.userId));
    final onGift = widget.onGift;
    final onFollowRoom = widget.onFollowRoom;
    final onMention = widget.onMention;
    final onInviteMic = widget.onInviteMic;
    final onMute = widget.onMute;
    final userId = widget.userId;
    final fallbackName = widget.fallbackName;
    final fallbackAvatar = widget.fallbackAvatar;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(12, 44, 12, 12),
            padding: const EdgeInsets.fromLTRB(14, 48, 14, 14),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: async.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Text('$e', style: TextStyle(color: muted)),
                  data: (card) {
                final data = card;
                final name = data?.displayName ?? fallbackName ?? 'Üye';
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // İsim + cinsiyet + durum + VIP
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: ink,
                              fontWeight: FontWeight.w900,
                              fontSize: 18,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        GenderBadge(
                          gender: data?.gender,
                          compact: true,
                          onDark: isDark,
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.person,
                          size: 16,
                          color: Colors.green.shade400,
                        ),
                        if ((data?.svipLevel ?? 0) > 0) ...[
                          const SizedBox(width: 4),
                          _CrownLv(level: data!.svipLevel),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    // SVIP · LV · ID | ülke
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      alignment: WrapAlignment.center,
                      children: [
                        _SvipChip(level: data?.svipLevel ?? 0),
                        _LvChip(level: data?.level ?? 1),
                        Text(
                          'ID:${data?.publicId ?? '—'} | ${data?.countryLabel ?? 'Turkey'}',
                          style: TextStyle(color: muted, fontSize: 12),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Klan + üç seviye
                    Row(
                      children: [
                        if (data?.family != null)
                          Flexible(child: _ClanBanner(family: data!.family!)),
                        if (data?.family != null) const SizedBox(width: 8),
                        LevelPillsRow(
                          wealthLevel: data?.wealthLevel ?? 1,
                          charmLevel: data?.charmLevel ?? 1,
                          activityLevel: data?.activityLevel ?? 1,
                          compact: true,
                          onTap: () {
                            Navigator.pop(context);
                            context.push(AppRoutes.levelInfo);
                          },
                        ),
                      ],
                    ),
                    if (data?.medals.isNotEmpty == true) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 34,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: data!.medals.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 6),
                          itemBuilder: (context, i) {
                            final m = data.medals[i];
                            return Tooltip(
                              message: m.label,
                              child: Container(
                                width: 34,
                                height: 34,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFFFE082),
                                      Color(0xFFFF8F00),
                                    ],
                                  ),
                                  border: Border.all(
                                    color: const Color(0xFFFFD54F),
                                  ),
                                ),
                                child: Text(
                                  m.icon,
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                    if (data?.bio.isNotEmpty == true) ...[
                      const SizedBox(height: 10),
                      Text(
                        data!.bio,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: muted, fontSize: 12),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _ActionBtn(
                            label: 'Hediye',
                            icon: Icons.card_giftcard,
                            gradient: const [
                              Color(0xFFFF8A65),
                              Color(0xFFE91E63),
                            ],
                            onTap: () {
                              Navigator.pop(context);
                              onGift?.call();
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _ActionBtn(
                            label: _following ? 'Takiptesin' : 'Takip et',
                            icon: Icons.favorite,
                            gradient: const [
                              Color(0xFF7C4DFF),
                              Color(0xFF00E5FF),
                            ],
                            onTap: () async {
                              final social = ref.read(socialRepositoryProvider);
                              final me = ref.read(authUserProvider)?.id;
                              if (social == null || me == null || me == userId) {
                                onFollowRoom?.call();
                                return;
                              }
                              try {
                                if (_following) {
                                  await social.unfollowUser(userId);
                                  setState(() => _following = false);
                                } else {
                                  await social.followUser(userId);
                                  setState(() => _following = true);
                                }
                                ref.invalidate(mySocialCountsProvider);
                              } on Object catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(friendlySocialError(e)),
                                    ),
                                  );
                                }
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _CircleIconBtn(
                          icon: Icons.mic_none,
                          color: muted,
                          onTap: () {
                            Navigator.pop(context);
                            onInviteMic?.call();
                          },
                        ),
                        const SizedBox(width: 28),
                        _CircleIconBtn(
                          icon: Icons.mic_off,
                          color: Colors.redAccent,
                          onTap: () {
                            Navigator.pop(context);
                            onMute?.call();
                          },
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
          // Avatar (kartın üstüne binen)
          Positioned(
            top: 0,
            child: async.when(
              loading: () => const CircleAvatar(radius: 40),
              error: (_, _) => _AvatarRing(
                name: fallbackName ?? '?',
                avatarUrl: fallbackAvatar,
              ),
              data: (card) => _AvatarRing(
                name: card?.displayName ?? fallbackName ?? '?',
                avatarUrl: card?.avatarUrl ?? fallbackAvatar,
              ),
            ),
          ),
          if (onMention != null)
            Positioned(
              top: 52,
              right: 22,
              child: Material(
                color: const Color(0xFF26A69A),
                borderRadius: BorderRadius.circular(99),
                child: InkWell(
                  onTap: () {
                    Navigator.pop(context);
                    onMention?.call();
                  },
                  borderRadius: BorderRadius.circular(99),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    child: Text(
                      '@ Etiket',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AvatarRing extends StatelessWidget {
  const _AvatarRing({required this.name, this.avatarUrl});
  final String name;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [Color(0xFFFFD54F), Color(0xFFFF2D95), Color(0xFF00E5FF)],
        ),
      ),
      child: CircleAvatar(
        radius: 40,
        backgroundColor: Colors.black,
        backgroundImage:
            avatarUrl != null && avatarUrl!.isNotEmpty ? NetworkImage(avatarUrl!) : null,
        child: avatarUrl == null || avatarUrl!.isEmpty
            ? Text(
                name.isEmpty ? '?' : name.substring(0, 1).toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 28,
                ),
              )
            : null,
      ),
    );
  }
}

class _SvipChip extends StatelessWidget {
  const _SvipChip({required this.level});
  final int level;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        gradient: const LinearGradient(
          colors: [Color(0xFFFF6E40), Color(0xFFFFAB40)],
        ),
      ),
      child: Text(
        level > 0 ? 'SVIP $level' : 'SVIP',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: 11,
        ),
      ),
    );
  }
}

class _LvChip extends StatelessWidget {
  const _LvChip({required this.level});
  final int level;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        gradient: const LinearGradient(
          colors: [Color(0xFFB8860B), Color(0xFFFFD54F)],
        ),
        border: Border.all(color: const Color(0xFFFFE082)),
      ),
      child: Text(
        'LV.$level',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: 10,
        ),
      ),
    );
  }
}

class _CrownLv extends StatelessWidget {
  const _CrownLv({required this.level});
  final int level;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFFF8F00),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.workspace_premium, size: 11, color: Colors.white),
          const SizedBox(width: 2),
          Text(
            '$level',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _ClanBanner extends StatelessWidget {
  const _ClanBanner({required this.family});
  final ProfileCardFamily family;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        gradient: const LinearGradient(
          colors: [Color(0xFFFFE082), Color(0xFFFFB300)],
        ),
        border: Border.all(color: const Color(0xFFFF8F00)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFC62828),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              _roman(family.level),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 10,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              family.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF4E342E),
                fontWeight: FontWeight.w900,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _roman(int n) {
    const map = [
      (100, 'C'),
      (90, 'XC'),
      (50, 'L'),
      (40, 'XL'),
      (10, 'X'),
      (9, 'IX'),
      (5, 'V'),
      (4, 'IV'),
      (1, 'I'),
    ];
    var v = n.clamp(1, 99);
    final buf = StringBuffer();
    for (final (val, sym) in map) {
      while (v >= val) {
        buf.write(sym);
        v -= val;
      }
    }
    return buf.toString();
  }
}

class _CircleIconBtn extends StatelessWidget {
  const _CircleIconBtn({
    required this.icon,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? const Color(0xFF262B36) : const Color(0xFFF2F2F2),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Icon(icon, color: color),
        ),
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  const _ActionBtn({
    required this.label,
    required this.icon,
    required this.gradient,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final List<Color> gradient;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          height: 42,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: LinearGradient(colors: gradient),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 18),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showMemberFromSeat({
  required BuildContext context,
  required WidgetRef ref,
  required MicSeat seat,
  VoidCallback? onGift,
  VoidCallback? onFollowRoom,
  VoidCallback? onMention,
  VoidCallback? onInviteMic,
  VoidCallback? onMute,
}) {
  if (seat.userId == null) {
    return Future.value();
  }
  return showRoomMemberCardSheet(
    context: context,
    ref: ref,
    userId: seat.userId!,
    fallbackName: seat.displayName,
    fallbackAvatar: seat.avatarUrl,
    onGift: onGift,
    onFollowRoom: onFollowRoom,
    onMention: onMention,
    onInviteMic: onInviteMic,
    onMute: onMute,
  );
}
