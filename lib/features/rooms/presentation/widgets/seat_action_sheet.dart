import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/features/rooms/data/room_models.dart';

/// Oda mik koltuğu aksiyonları — Falla tarzı koyu sheet.
enum SeatAction {
  sit,
  leave,
  toggleMute,
  toggleLock,
  cancel,
}

Future<SeatAction?> showSeatActionSheet({
  required BuildContext context,
  required MicSeat seat,
  required bool isStaff,
  required bool onMic,
  required bool isOwnSeat,
}) {
  final bg = Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF141820)
      : const Color(0xFF1A1F27);

  return showModalBottomSheet<SeatAction>(
    context: context,
    backgroundColor: bg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (context) {
      final tiles = <Widget>[
        Center(
          child: Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(top: 10, bottom: 8),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFF6B9D), Color(0xFF7C4DFF)],
              ),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: LinearGradient(
                colors: [
                  const Color(0xFFFF6B9D).withValues(alpha: 0.18),
                  const Color(0xFF7C4DFF).withValues(alpha: 0.14),
                ],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
            ),
            child: Text(
              'NO.${seat.seatIndex + 1}',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.72),
                fontWeight: FontWeight.w800,
                fontSize: 13,
                letterSpacing: 0.6,
              ),
            ),
          ),
        ),
      ];

      void addAction({
        required SeatAction action,
        required String label,
        required IconData icon,
        Color? accent,
      }) {
        if (tiles.length > 2) {
          tiles.add(Divider(height: 1, color: Colors.white.withValues(alpha: 0.08)));
        }
        tiles.add(
          ListTile(
            leading: Icon(icon, color: accent ?? Colors.white70),
            title: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: accent ?? Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
            onTap: () => Navigator.pop(context, action),
          ),
        );
      }

      // —— Kendi mikinde (mikteyken) ——
      if (isOwnSeat) {
        addAction(
          action: SeatAction.leave,
          label: 'Mikten in',
          icon: Icons.mic_off_rounded,
          accent: const Color(0xFFFF6E6E),
        );
        if (isStaff) {
          addAction(
            action: SeatAction.toggleMute,
            label: seat.isMuted ? 'Mik aç' : 'Mik kapat',
            icon: seat.isMuted ? Icons.mic_rounded : Icons.mic_off_outlined,
            accent: seat.isMuted
                ? const Color(0xFF69F0AE)
                : const Color(0xFFFFD54F),
          );
          addAction(
            action: SeatAction.toggleLock,
            label: seat.isLocked ? 'Koltuğu aç' : 'Koltuğu kapat',
            icon: seat.isLocked ? Icons.lock_open_rounded : Icons.lock_rounded,
            accent: const Color(0xFF80D8FF),
          );
        }
      } else if (seat.isEmpty) {
        // —— Boş koltuk, mikte değilsen ——
        if (!onMic) {
          if (!seat.isLocked) {
            addAction(
              action: SeatAction.sit,
              label: 'Mike çık',
              icon: Icons.mic_rounded,
              accent: const Color(0xFF69F0AE),
            );
          }
          if (isStaff) {
            addAction(
              action: SeatAction.toggleMute,
              label: seat.isMuted ? 'Mik aç' : 'Mik kapat',
              icon: seat.isMuted ? Icons.mic_rounded : Icons.mic_off_outlined,
              accent: seat.isMuted
                  ? const Color(0xFF69F0AE)
                  : const Color(0xFFFFD54F),
            );
            addAction(
              action: SeatAction.toggleLock,
              label: seat.isLocked ? 'Koltuğu aç' : 'Koltuğu kapat',
              icon:
                  seat.isLocked ? Icons.lock_open_rounded : Icons.lock_rounded,
              accent: const Color(0xFF80D8FF),
            );
          }
        } else {
          // —— Mikteyken başka boş koltuk: geçiş + (admin) mute/lock ——
          if (!seat.isLocked) {
            addAction(
              action: SeatAction.sit,
              label: 'Bu mike geç',
              icon: Icons.swap_horiz_rounded,
              accent: const Color(0xFF69F0AE),
            );
          }
          if (isStaff) {
            addAction(
              action: SeatAction.toggleMute,
              label: seat.isMuted ? 'Mik aç' : 'Mik kapat',
              icon: seat.isMuted ? Icons.mic_rounded : Icons.mic_off_outlined,
              accent: seat.isMuted
                  ? const Color(0xFF69F0AE)
                  : const Color(0xFFFFD54F),
            );
            addAction(
              action: SeatAction.toggleLock,
              label: seat.isLocked ? 'Koltuğu aç' : 'Koltuğu kapat',
              icon:
                  seat.isLocked ? Icons.lock_open_rounded : Icons.lock_rounded,
              accent: const Color(0xFF80D8FF),
            );
          }
        }
      }

      tiles.add(Divider(height: 1, color: Colors.white.withValues(alpha: 0.08)));
      tiles.add(
        ListTile(
          title: const Text(
            'Vazgeç',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white54,
              fontWeight: FontWeight.w700,
            ),
          ),
          onTap: () => Navigator.pop(context, SeatAction.cancel),
        ),
      );

      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: tiles,
        ),
      );
    },
  );
}
