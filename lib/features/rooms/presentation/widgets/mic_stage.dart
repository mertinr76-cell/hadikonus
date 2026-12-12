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
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
          child: Column(
            children: [
              _row([0, 1, 2, 3, 4], throne: false),
              const SizedBox(height: 10),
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
    final size = isThrone ? 72.0 : 56.0;
    final ring = seat.isLocked
        ? Colors.white24
        : isMine
            ? AppColors.nightGold
            : isThrone
                ? const Color(0xFFFFC107)
                : filled
                    ? AppColors.gold.withValues(alpha: 0.85)
                    : Colors.white24;

    Widget avatar;
    if (seat.isLocked) {
      avatar = const Icon(Icons.lock, color: Colors.white70, size: 22);
    } else if (filled) {
      avatar = Icon(
        Icons.person,
        color: isMutedColor,
        size: isThrone ? 30 : 24,
      );
    } else if (isThrone) {
      avatar = ThroneSeatArt(size: size - 8);
    } else {
      avatar = Icon(
        Icons.mic_none,
        color: AppColors.nightGold,
        size: isThrone ? 28 : 22,
      );
    }

    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: size,
            height: size,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: SweepGradient(
                colors: seat.isLocked
                    ? const [
                        Color(0xFF546E7A),
                        Color(0xFF37474F),
                        Color(0xFF546E7A),
                      ]
                    : [
                        ring,
                        isThrone
                            ? const Color(0xFFFF80AB)
                            : AppColors.coral.withValues(
                                alpha: filled ? 0.9 : 0.35,
                              ),
                        ring,
                      ],
              ),
              boxShadow: [
                if ((filled || isMine || isThrone) && !seat.isLocked)
                  BoxShadow(
                    color: (isThrone ? const Color(0xFFFFC107) : AppColors.gold)
                        .withValues(alpha: 0.4),
                    blurRadius: isThrone ? 16 : 10,
                  ),
              ],
            ),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: seat.isLocked
                    ? const Color(0xFF37474F)
                    : filled
                        ? AppColors.nightPanel
                        : isThrone
                            ? const Color(0xFF3E2723)
                            : AppColors.nightChip,
              ),
              clipBehavior: Clip.antiAlias,
              child: Center(child: avatar),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            filled
                ? (seat.displayName ?? 'NO.${seat.seatIndex + 1}')
                : 'NO.${seat.seatIndex + 1}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isThrone ? const Color(0xFFFFC107) : Colors.white,
              fontSize: isThrone ? 11 : 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (seat.isMuted)
            const Icon(Icons.volume_off, size: 11, color: Colors.white70),
          if (canModerate && filled)
            const Icon(Icons.more_horiz, size: 11, color: Colors.white54),
        ],
      ),
    );
  }

  Color get isMutedColor =>
      seat.isMuted ? Colors.white54 : AppColors.nightGold;
}
