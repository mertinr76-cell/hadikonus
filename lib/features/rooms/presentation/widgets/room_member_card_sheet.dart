import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/features/profile/data/profile_models.dart';
import 'package:hadikonus/features/profile/data/profile_repository.dart';
import 'package:hadikonus/features/profile/presentation/widgets/gender_badge.dart';
import 'package:hadikonus/features/profile/presentation/widgets/user_id_badges.dart';
import 'package:hadikonus/features/rooms/data/room_models.dart';

Future<void> showRoomMemberCardSheet({
  required BuildContext context,
  required WidgetRef ref,
  required String userId,
  String? fallbackName,
  String? fallbackAvatar,
  VoidCallback? onGift,
  VoidCallback? onFollowRoom,
  VoidCallback? onMention,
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
  });

  final String userId;
  final String? fallbackName;
  final String? fallbackAvatar;
  final VoidCallback? onGift;
  final VoidCallback? onFollowRoom;
  final VoidCallback? onMention;

  @override
  ConsumerState<_RoomMemberCardBody> createState() =>
      _RoomMemberCardBodyState();
}

class _RoomMemberCardBodyState extends ConsumerState<_RoomMemberCardBody> {
  UserProfile? _profile;
  Object? _error;
  var _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _load();
    });
  }

  Future<void> _load() async {
    final repo = ref.read(profileRepositoryProvider);
    if (repo == null) {
      setState(() {
        _loading = false;
        _error = 'Profil yok';
      });
      return;
    }
    try {
      final p = await repo.fetchProfile(widget.userId);
      if (!mounted) {
        return;
      }
      setState(() {
        _profile = p;
        _loading = false;
      });
    } on Object catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = _profile?.displayName ?? widget.fallbackName ?? 'Üye';
    final avatar = _profile?.avatarUrl ?? widget.fallbackAvatar;

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 12),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2A1040), Color(0xFF121826)],
        ),
        border: Border.all(
          color: const Color(0xFFFFD54F).withValues(alpha: 0.35),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFF2D95).withValues(alpha: 0.25),
            blurRadius: 20,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: _loading
            ? const Padding(
                padding: EdgeInsets.all(28),
                child: Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              )
            : _error != null && _profile == null
                ? Text(
                    '$_error',
                    style: const TextStyle(color: Colors.white70),
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [
                              Color(0xFFFFD54F),
                              Color(0xFFFF2D95),
                              Color(0xFF00E5FF),
                            ],
                          ),
                        ),
                        child: CircleAvatar(
                          radius: 40,
                          backgroundColor: Colors.black,
                          backgroundImage: avatar != null && avatar.isNotEmpty
                              ? NetworkImage(avatar)
                              : null,
                          child: avatar == null || avatar.isEmpty
                              ? Text(
                                  name.isEmpty
                                      ? '?'
                                      : name.substring(0, 1).toUpperCase(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 28,
                                  ),
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                        ),
                      ),
                      if (_profile?.username != null)
                        Text(
                          '@${_profile!.username}',
                          style: const TextStyle(color: Colors.white54),
                        ),
                      const SizedBox(height: 8),
                      UserIdBadges(
                        publicId: _profile?.publicId ?? 0,
                        luckyId: _profile?.luckyId,
                        onDark: true,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        alignment: WrapAlignment.center,
                        children: [
                          _GlowChip(
                            label: 'LV ${_profile?.level ?? 1}',
                            colors: const [
                              Color(0xFFB8860B),
                              Color(0xFFFFD54F),
                            ],
                          ),
                          if ((_profile?.svipLevel ?? 0) > 0)
                            _GlowChip(
                              label: _profile!.svipBadge,
                              colors: const [
                                Color(0xFFFF6E40),
                                Color(0xFFFFAB40),
                              ],
                            ),
                          GenderBadge(
                            gender: _profile?.gender,
                            onDark: true,
                          ),
                        ],
                      ),
                      if (_profile?.bio.isNotEmpty == true) ...[
                        const SizedBox(height: 10),
                        Text(
                          _profile!.bio,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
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
                                widget.onGift?.call();
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _ActionBtn(
                              label: 'Takip oda',
                              icon: Icons.favorite,
                              gradient: const [
                                Color(0xFF7C4DFF),
                                Color(0xFF00E5FF),
                              ],
                              onTap: () {
                                Navigator.pop(context);
                                widget.onFollowRoom?.call();
                              },
                            ),
                          ),
                        ],
                      ),
                      if (widget.onMention != null) ...[
                        const SizedBox(height: 10),
                        _ActionBtn(
                          label: 'Etiketle',
                          icon: Icons.alternate_email,
                          gradient: const [
                            Color(0xFF26A69A),
                            Color(0xFF00BCD4),
                          ],
                          onTap: () {
                            Navigator.pop(context);
                            widget.onMention?.call();
                          },
                        ),
                      ],
                    ],
                  ),
      ),
    );
  }
}

class _GlowChip extends StatelessWidget {
  const _GlowChip({required this.label, required this.colors});

  final String label;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        gradient: LinearGradient(colors: colors),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: 11,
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
          height: 46,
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
  );
}
