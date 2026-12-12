import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/features/rooms/data/room_models.dart';
import 'package:hadikonus/features/rooms/falla_imported_assets.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/gift_art.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/speaking_voice_ring.dart';

/// Falla SS ölçeği: sabit daire boyutu + eşit aralık (Expanded ile şişirme yok).
class MicStage extends StatelessWidget {
  const MicStage({
    super.key,
    required this.layout,
    required this.seats,
    required this.myUserId,
    required this.canModerate,
    required this.onSeatTap,
    this.speakingByUserId = const {},
  });

  final String layout;
  final List<MicSeat> seats;
  final String? myUserId;
  final bool canModerate;
  final void Function(MicSeat seat) onSeatTap;
  final Map<String, int> speakingByUserId;

  /// 10’lu mod referans çapı (SS).
  static const double refSeat = 54;
  static const double refThrone = 66;
  static const double refGapY = 14;

  MicSeat? _at(int index) {
    for (final seat in seats) {
      if (seat.seatIndex == index) {
        return seat;
      }
    }
    return null;
  }

  Widget _tile(int index, {required double size, required bool throne}) {
    final seat = _at(index);
    if (seat == null) {
      return SizedBox(width: size + 22, height: size + 28);
    }
    final vol = seat.userId == null
        ? 0
        : (speakingByUserId[seat.userId!] ?? 0);
    return SeatTile(
      seat: seat,
      isMine: seat.userId == myUserId,
      isThrone: throne,
      canModerate: canModerate,
      size: size,
      speakingVolume: vol,
      onTap: () => onSeatTap(seat),
    );
  }

  Widget _row(
    List<int> indices, {
    required double size,
    required bool throne,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (final i in indices)
          _tile(i, size: size, throne: throne),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    switch (layout) {
      case 'five':
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
          child: _row([0, 1, 2, 3, 4], size: refSeat, throne: false),
        );
      case 'fifteen':
        const size = 46.0;
        return Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
          child: Column(
            children: [
              _row([0, 1, 2, 3, 4], size: size, throne: false),
              const SizedBox(height: 12),
              _row([5, 6, 7, 8, 9], size: size, throne: false),
              const SizedBox(height: 12),
              _row([10, 11, 12, 13, 14], size: size, throne: false),
            ],
          ),
        );
      case 'twenty':
        const size = 38.0;
        return Padding(
          padding: const EdgeInsets.fromLTRB(6, 12, 6, 4),
          child: Column(
            children: [
              _row([0, 1, 2, 3, 4, 5, 6, 7, 8, 9], size: size, throne: false),
              const SizedBox(height: 10),
              _row(
                [10, 11, 12, 13, 14, 15, 16, 17, 18, 19],
                size: size,
                throne: false,
              ),
            ],
          ),
        );
      case 'throne':
        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _tile(0, size: refThrone, throne: true),
                  const SizedBox(width: 28),
                  _tile(1, size: refThrone, throne: true),
                ],
              ),
              const SizedBox(height: refGapY),
              _row([2, 3, 4, 5, 6], size: refSeat, throne: false),
              const SizedBox(height: refGapY),
              _row([7, 8, 9, 10, 11], size: refSeat, throne: false),
            ],
          ),
        );
      case 'ten':
      default:
        return Padding(
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
          child: Column(
            children: [
              _row([0, 1, 2, 3, 4], size: refSeat, throne: false),
              const SizedBox(height: refGapY),
              _row([5, 6, 7, 8, 9], size: refSeat, throne: false),
            ],
          ),
        );
    }
  }
}

class SeatTile extends StatelessWidget {
  const SeatTile({
    super.key,
    required this.seat,
    required this.isMine,
    required this.isThrone,
    required this.canModerate,
    required this.size,
    required this.onTap,
    this.speakingVolume = 0,
  });

  final MicSeat seat;
  final bool isMine;
  final bool isThrone;
  final bool canModerate;
  final double size;
  final VoidCallback onTap;
  final int speakingVolume;

  @override
  Widget build(BuildContext context) {
    final filled = !seat.isEmpty;
    final iconSize = (size * 0.38).clamp(14.0, 26.0);
    // Sessizken dalga yok — yalnızca gerçek konuşma seviyesi.
    final speaking = filled && !seat.isMuted && speakingVolume >= 18;
    final intensity = (speakingVolume / 180).clamp(0.35, 1.0);

    Widget avatar;
    if (seat.isLocked) {
      avatar = Image.asset(
        FallaAssets.micLock,
        width: iconSize + 6,
        height: iconSize + 6,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => Icon(
          Icons.lock,
          color: Colors.white.withValues(alpha: 0.92),
          size: iconSize,
        ),
      );
    } else if (filled) {
      final url = seat.avatarUrl;
      if (url != null && url.isNotEmpty) {
        avatar = ClipOval(
          child: Image.network(
            url,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Icon(
              Icons.person,
              color: seat.isMuted ? Colors.white54 : Colors.white,
              size: iconSize + 2,
            ),
          ),
        );
      } else {
        avatar = Icon(
          Icons.person,
          color: seat.isMuted ? Colors.white54 : Colors.white,
          size: iconSize + 2,
        );
      }
    } else if (isThrone) {
      avatar = ThroneSeatArt(size: size - 12);
    } else {
      avatar = Icon(
        Icons.mic,
        color: Colors.white.withValues(alpha: 0.95),
        size: iconSize,
      );
    }

    final frameColors = seat.hasFrame ? _frameColorsFor(seat.activeFrameId!) : null;
    final ringColor = frameColors?.first ??
        (isMine
            ? AppColors.gold.withValues(alpha: 0.9)
            : isThrone
                ? const Color(0xFFFFC107).withValues(alpha: 0.75)
                : Colors.white.withValues(alpha: 0.28));

    final emptyGlow = !filled && !seat.isLocked;
    final avatarCore = Container(
      width: size + (frameColors != null ? 5 : 0),
      height: size + (frameColors != null ? 5 : 0),
      padding: frameColors != null ? const EdgeInsets.all(2.5) : EdgeInsets.zero,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: frameColors == null
            ? null
            : LinearGradient(colors: frameColors),
        boxShadow: [
          if (frameColors != null)
            BoxShadow(
              color: frameColors.last.withValues(alpha: 0.5),
              blurRadius: 8,
            ),
          if (emptyGlow)
            BoxShadow(
              color: const Color(0xFFFF6B9D).withValues(alpha: 0.22),
              blurRadius: 10,
              spreadRadius: 0.5,
            ),
          if (isMine)
            BoxShadow(
              color: AppColors.gold.withValues(alpha: 0.35),
              blurRadius: 12,
            ),
        ],
      ),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: filled
                ? [
                    Colors.white.withValues(alpha: 0.22),
                    Colors.white.withValues(alpha: 0.1),
                  ]
                : [
                    Colors.white.withValues(alpha: 0.2),
                    Colors.white.withValues(alpha: 0.08),
                  ],
          ),
          border: Border.all(
            color: ringColor,
            width: isMine || isThrone || frameColors != null ? 1.6 : 1.15,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Center(child: avatar),
      ),
    );

    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: SizedBox(
        width: size + 24,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: size * 1.55,
              height: size * 1.55,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  SpeakingVoiceRing(
                    size: size,
                    gender: seat.gender,
                    active: speaking,
                    intensity: intensity,
                  ),
                  avatarCore,
                ],
              ),
            ),
            Text(
              filled
                  ? (seat.displayName ?? 'NO.${seat.seatIndex + 1}')
                  : 'NO.${seat.seatIndex + 1}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.95),
                fontSize: size >= 50 ? 10 : 8.5,
                fontWeight: FontWeight.w600,
                height: 1.05,
              ),
            ),
            if (seat.isMuted)
              Image.asset(
                FallaAssets.micMute,
                width: 14,
                height: 14,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.mic_off,
                  size: 10,
                  color: Colors.white70,
                ),
              ),
          ],
        ),
      ),
    );
  }

  static List<Color> _frameColorsFor(String id) {
    final hash = id.codeUnits.fold<int>(0, (a, b) => a + b);
    const palettes = [
      [Color(0xFFFFD54F), Color(0xFFFF6F00)],
      [Color(0xFF00E5FF), Color(0xFFD500F9)],
      [Color(0xFFFF4081), Color(0xFFFFD740)],
      [Color(0xFF69F0AE), Color(0xFF00B0FF)],
    ];
    return palettes[hash % palettes.length];
  }
}
