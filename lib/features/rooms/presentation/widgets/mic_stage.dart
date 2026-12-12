import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/features/rooms/data/room_models.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/gift_art.dart';

/// Mik düzenine göre koltuk sahnesi (5 / 5+5 / 10+10 / taht+10).
class MicStage extends StatelessWidget {
  const MicStage({
    super.key,
    required this.layout,
    required this.seats,
    required this.myUserId,
    required this.canModerate,
    required this.onSeatTap,
  });

  final String layout;
  final List<MicSeat> seats;
  final String? myUserId;
  final bool canModerate;
  final void Function(MicSeat seat) onSeatTap;

  MicSeat? _at(int index) {
    for (final seat in seats) {
      if (seat.seatIndex == index) {
        return seat;
      }
    }
    return null;
  }

  Widget _tile(int index, {required bool throne}) {
    final seat = _at(index);
    if (seat == null) {
      return const SizedBox.shrink();
    }
    return SeatTile(
      seat: seat,
      isMine: seat.userId == myUserId,
      isThrone: throne,
      canModerate: canModerate,
      onTap: () => onSeatTap(seat),
    );
  }

  Widget _row(List<int> indices, {required bool throne}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (final i in indices)
          Expanded(child: _tile(i, throne: throne)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    switch (layout) {
      case 'five':
        return Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
          child: _row([0, 1, 2, 3, 4], throne: false),
        );
      case 'fifteen':
        return Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
          child: Column(
            children: [
              _row([0, 1, 2, 3, 4], throne: false),
              const SizedBox(height: 8),
              _row([5, 6, 7, 8, 9], throne: false),
              const SizedBox(height: 8),
              _row([10, 11, 12, 13, 14], throne: false),
            ],
          ),
        );
      case 'twenty':
        return Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
          child: Column(
            children: [
              _row([0, 1, 2, 3, 4, 5, 6, 7, 8, 9], throne: false),
              const SizedBox(height: 8),
              _row([10, 11, 12, 13, 14, 15, 16, 17, 18, 19], throne: false),
            ],
          ),
        );
      case 'throne':
        return Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(width: 88, child: _tile(0, throne: true)),
                  const SizedBox(width: 24),
                  SizedBox(width: 88, child: _tile(1, throne: true)),
                ],
              ),
              const SizedBox(height: 10),
              _row([2, 3, 4, 5, 6], throne: false),
              const SizedBox(height: 8),
              _row([7, 8, 9, 10, 11], throne: false),
            ],
          ),
        );
      case 'ten':
      default:
        return Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 2),
          child: Column(
            children: [
              _row([0, 1, 2, 3, 4], throne: false),
              const SizedBox(height: 8),
              _row([5, 6, 7, 8, 9], throne: false),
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
    required this.onTap,
  });

  final MicSeat seat;
  final bool isMine;
  final bool isThrone;
  final bool canModerate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final filled = !seat.isEmpty;
    final size = isThrone ? 70.0 : 56.0;

    Widget avatar;
    if (seat.isLocked) {
      avatar = Icon(Icons.lock, color: Colors.white.withValues(alpha: 0.92), size: 22);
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
              size: isThrone ? 28 : 24,
            ),
          ),
        );
      } else {
        avatar = Icon(
          Icons.person,
          color: seat.isMuted ? Colors.white54 : Colors.white,
          size: isThrone ? 28 : 24,
        );
      }
    } else if (isThrone) {
      avatar = ThroneSeatArt(size: size - 10);
    } else {
      avatar = Icon(
        Icons.mic,
        color: Colors.white.withValues(alpha: 0.92),
        size: 22,
      );
    }

    final frameColors = seat.hasFrame
        ? _frameColorsFor(seat.activeFrameId!)
        : null;
    final ringColor = frameColors?.first ??
        (isMine
            ? AppColors.gold.withValues(alpha: 0.85)
            : isThrone
                ? const Color(0xFFFFC107).withValues(alpha: 0.7)
                : Colors.white.withValues(alpha: 0.22));

    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: size + (frameColors != null ? 6 : 0),
            height: size + (frameColors != null ? 6 : 0),
            padding: frameColors != null ? const EdgeInsets.all(3) : EdgeInsets.zero,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: frameColors == null
                  ? null
                  : LinearGradient(colors: frameColors),
              boxShadow: frameColors == null
                  ? null
                  : [
                      BoxShadow(
                        color: frameColors.last.withValues(alpha: 0.55),
                        blurRadius: 10,
                      ),
                    ],
            ),
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: isThrone ? 0.16 : 0.14),
                border: Border.all(
                  color: ringColor,
                  width: isMine || isThrone || frameColors != null ? 1.8 : 1,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Center(child: avatar),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            filled
                ? (seat.displayName ?? 'NO.${seat.seatIndex + 1}')
                : 'NO.${seat.seatIndex + 1}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.95),
              fontSize: isThrone ? 10 : 9,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (seat.isMuted)
            const Icon(Icons.mic_off, size: 10, color: Colors.white70),
        ],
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
