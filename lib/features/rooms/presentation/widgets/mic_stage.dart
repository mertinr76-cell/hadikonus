import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/features/rooms/data/room_models.dart';
import 'package:hadikonus/features/rooms/falla_imported_assets.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/gift_art.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/speaking_voice_ring.dart';

enum SeatKind { normal, throne, vip, special }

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
  static const double refVip = 62;
  static const double refGapY = 14;

  MicSeat? _at(int index) {
    for (final seat in seats) {
      if (seat.seatIndex == index) {
        return seat;
      }
    }
    return null;
  }

  Widget _tile(
    int index, {
    required double size,
    required SeatKind kind,
  }) {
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
      kind: kind,
      canModerate: canModerate,
      size: size,
      speakingVolume: vol,
      onTap: () => onSeatTap(seat),
    );
  }

  Widget _row(
    List<int> indices, {
    required double size,
    required SeatKind kind,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (final i in indices) _tile(i, size: size, kind: kind),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    switch (layout) {
      case 'five':
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
          child: _row([0, 1, 2, 3, 4], size: refSeat, kind: SeatKind.normal),
        );
      case 'fifteen':
        const size = 46.0;
        return Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
          child: Column(
            children: [
              _row([0, 1, 2, 3, 4], size: size, kind: SeatKind.normal),
              const SizedBox(height: 12),
              _row([5, 6, 7, 8, 9], size: size, kind: SeatKind.normal),
              const SizedBox(height: 12),
              _row([10, 11, 12, 13, 14], size: size, kind: SeatKind.normal),
            ],
          ),
        );
      case 'twenty':
        const size = 38.0;
        return Padding(
          padding: const EdgeInsets.fromLTRB(6, 12, 6, 4),
          child: Column(
            children: [
              _row(
                [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
                size: size,
                kind: SeatKind.normal,
              ),
              const SizedBox(height: 10),
              _row(
                [10, 11, 12, 13, 14, 15, 16, 17, 18, 19],
                size: size,
                kind: SeatKind.normal,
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
                  _tile(0, size: refThrone, kind: SeatKind.throne),
                  const SizedBox(width: 28),
                  _tile(1, size: refThrone, kind: SeatKind.throne),
                ],
              ),
              const SizedBox(height: refGapY),
              _row([2, 3, 4, 5, 6], size: refSeat, kind: SeatKind.normal),
              const SizedBox(height: refGapY),
              _row([7, 8, 9, 10, 11], size: refSeat, kind: SeatKind.normal),
            ],
          ),
        );
      case 'vip':
        return Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _tile(0, size: refVip, kind: SeatKind.vip),
                  const SizedBox(width: 28),
                  _tile(1, size: refVip, kind: SeatKind.vip),
                ],
              ),
              const SizedBox(height: refGapY),
              _row([2, 3, 4], size: refSeat, kind: SeatKind.normal),
              const SizedBox(height: refGapY),
              _row([5, 6, 7], size: refSeat, kind: SeatKind.normal),
            ],
          ),
        );
      case 'special':
        return Padding(
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
          child: Column(
            children: [
              _row([0, 1, 2, 3, 4], size: refSeat, kind: SeatKind.special),
              const SizedBox(height: refGapY),
              _row([5, 6, 7, 8, 9], size: refSeat, kind: SeatKind.special),
            ],
          ),
        );
      case 'ten':
      default:
        return Padding(
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
          child: Column(
            children: [
              _row([0, 1, 2, 3, 4], size: refSeat, kind: SeatKind.normal),
              const SizedBox(height: refGapY),
              _row([5, 6, 7, 8, 9], size: refSeat, kind: SeatKind.normal),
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
    required this.kind,
    required this.canModerate,
    required this.size,
    required this.onTap,
    this.speakingVolume = 0,
  });

  final MicSeat seat;
  final bool isMine;
  final SeatKind kind;
  final bool canModerate;
  final double size;
  final VoidCallback onTap;
  final int speakingVolume;

  @override
  Widget build(BuildContext context) {
    final filled = !seat.isEmpty;
    final iconSize = (size * 0.38).clamp(14.0, 26.0);
    final speaking = filled && !seat.isMuted && speakingVolume >= 18;
    final intensity = (speakingVolume / 180).clamp(0.35, 1.0);

    Widget avatar;
    if (seat.isLocked) {
      avatar = Icon(
        Icons.lock,
        color: Colors.white.withValues(alpha: 0.92),
        size: iconSize,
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
    } else {
      avatar = switch (kind) {
        SeatKind.throne => ThroneSeatArt(size: size - 12),
        SeatKind.vip => _VipEmptySeat(size: size, iconSize: iconSize),
        SeatKind.special => _SpecialEmptySeat(
            size: size,
            seatIndex: seat.seatIndex,
            iconSize: iconSize,
          ),
        SeatKind.normal => Icon(
            Icons.mic,
            color: Colors.white.withValues(alpha: 0.95),
            size: iconSize,
          ),
      };
    }

    final frameColors =
        seat.hasFrame ? _frameColorsFor(seat.activeFrameId!) : null;
    final kindRing = switch (kind) {
      SeatKind.throne => const Color(0xFFFFC107).withValues(alpha: 0.85),
      SeatKind.vip => const Color(0xFFE040FB).withValues(alpha: 0.85),
      SeatKind.special => const Color(0xFF00E5FF).withValues(alpha: 0.8),
      SeatKind.normal => Colors.white.withValues(alpha: 0.28),
    };
    final ringColor = frameColors?.first ??
        (isMine ? AppColors.gold.withValues(alpha: 0.9) : kindRing);

    final emptyGlow = !filled && !seat.isLocked;
    final glowColor = switch (kind) {
      SeatKind.throne => const Color(0xFFFFD54F),
      SeatKind.vip => const Color(0xFFE040FB),
      SeatKind.special => const Color(0xFF00E5FF),
      SeatKind.normal => const Color(0xFFFF6B9D),
    };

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
              color: glowColor.withValues(alpha: 0.28),
              blurRadius: 12,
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
            width: isMine ||
                    kind != SeatKind.normal ||
                    frameColors != null
                ? 1.7
                : 1.15,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Center(child: avatar),
      ),
    );

    final label = filled
        ? (seat.displayName ?? 'NO.${seat.seatIndex + 1}')
        : switch (kind) {
            SeatKind.throne => 'Kral ${seat.seatIndex + 1}',
            SeatKind.vip => 'VIP ${seat.seatIndex + 1}',
            SeatKind.special => 'Özel ${seat.seatIndex + 1}',
            SeatKind.normal => 'NO.${seat.seatIndex + 1}',
          };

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
                  if (kind == SeatKind.throne && filled)
                    Positioned(
                      top: 0,
                      child: Icon(
                        Icons.workspace_premium,
                        size: 16,
                        color: const Color(0xFFFFD54F).withValues(alpha: 0.95),
                      ),
                    ),
                  if (kind == SeatKind.vip && filled)
                    Positioned(
                      top: 0,
                      child: Icon(
                        Icons.diamond,
                        size: 14,
                        color: const Color(0xFFE040FB).withValues(alpha: 0.95),
                      ),
                    ),
                ],
              ),
            ),
            Text(
              label,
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
              const Icon(Icons.mic_off, size: 10, color: Colors.white70),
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

class _VipEmptySeat extends StatelessWidget {
  const _VipEmptySeat({required this.size, required this.iconSize});

  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Image.asset(
          FallaAssets.seatFxAt(1),
          width: size * 0.72,
          height: size * 0.72,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => Icon(
            Icons.workspace_premium,
            color: const Color(0xFFE040FB).withValues(alpha: 0.95),
            size: iconSize + 4,
          ),
        ),
      ],
    );
  }
}

class _SpecialEmptySeat extends StatelessWidget {
  const _SpecialEmptySeat({
    required this.size,
    required this.seatIndex,
    required this.iconSize,
  });

  final double size;
  final int seatIndex;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      FallaAssets.seatFxAt(seatIndex % 18),
      width: size * 0.78,
      height: size * 0.78,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => Icon(
        Icons.auto_awesome,
        color: const Color(0xFF00E5FF).withValues(alpha: 0.95),
        size: iconSize + 2,
      ),
    );
  }
}
