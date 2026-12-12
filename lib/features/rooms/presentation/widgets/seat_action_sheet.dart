import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/features/rooms/data/room_models.dart';

/// Oda mik koltuğu aksiyonları — Falla referans sıralaması.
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
  // Referans SS: açık renk iOS action sheet.
  const sheetBg = Color(0xFFF2F3F5);
  const cancelBg = Color(0xFFFFFFFF);
  const labelColor = Color(0xFF1C1C1E);
  const divider = Color(0xFFD1D1D6);

  return showModalBottomSheet<SeatAction>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (context) {
      final actions = <({SeatAction action, String label})>[];

      void add(SeatAction action, String label) {
        actions.add((action: action, label: label));
      }

      if (isOwnSeat) {
        // Mikteyken kendi koltuğu
        add(SeatAction.leave, 'Mikten in');
        if (isStaff) {
          add(
            SeatAction.toggleMute,
            seat.isMuted ? 'Mik aç' : 'Mik kapat',
          );
          add(
            SeatAction.toggleLock,
            seat.isLocked ? 'Koltuğu aç' : 'Koltuğu kapat',
          );
        }
      } else if (seat.isEmpty && seat.isLocked) {
        // Referans: kilitli boş koltukta yalnızca "Koltuğu aç"
        if (isStaff) {
          add(SeatAction.toggleLock, 'Koltuğu aç');
        }
      } else if (seat.isEmpty) {
        if (!onMic) {
          // Mikte değil + boş açık koltuk
          add(SeatAction.sit, 'Mike çık');
          if (isStaff) {
            add(
              SeatAction.toggleMute,
              seat.isMuted ? 'Mik aç' : 'Mik kapat',
            );
            add(
              SeatAction.toggleLock,
              seat.isLocked ? 'Koltuğu aç' : 'Koltuğu kapat',
            );
          }
        } else {
          // Mikteyken başka açık boş koltuk
          add(SeatAction.sit, 'Bu mike geç');
          if (isStaff) {
            add(
              SeatAction.toggleMute,
              seat.isMuted ? 'Mik aç' : 'Mik kapat',
            );
            add(
              SeatAction.toggleLock,
              seat.isLocked ? 'Koltuğu aç' : 'Koltuğu kapat',
            );
          }
        }
      }

      if (actions.isEmpty) {
        // Üye + kilitli: işlem yok
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (Navigator.of(context).canPop()) {
            Navigator.pop(context);
          }
        });
        return const SizedBox.shrink();
      }

      Widget actionTile(({SeatAction action, String label}) item, {bool last = false}) {
        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => Navigator.pop(context, item.action),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                border: last
                    ? null
                    : const Border(
                        bottom: BorderSide(color: divider, width: 0.6),
                      ),
              ),
              child: Text(
                item.label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: labelColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 18,
                ),
              ),
            ),
          ),
        );
      }

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: ColoredBox(
                  color: sheetBg,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < actions.length; i++)
                        actionTile(
                          actions[i],
                          last: i == actions.length - 1,
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Material(
                  color: cancelBg,
                  child: InkWell(
                    onTap: () => Navigator.pop(context, SeatAction.cancel),
                    child: const SizedBox(
                      width: double.infinity,
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          'İptal et',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: labelColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
