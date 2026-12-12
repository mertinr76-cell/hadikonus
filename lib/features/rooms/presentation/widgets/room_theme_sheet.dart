import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/features/rooms/room_look.dart';

/// Ücretsiz oda teması seçici — görsel grid.
class RoomThemeSheet extends StatelessWidget {
  const RoomThemeSheet({super.key, required this.current});

  final String current;

  static Future<String?> show({
    required BuildContext context,
    required String current,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF0E1A1C),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (context) => RoomThemeSheet(current: current),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Oda teması',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Ücretsiz — altın istemez',
              style: TextStyle(color: AppColors.nightGold, fontSize: 12),
            ),
            const SizedBox(height: 14),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: RoomLook.keys.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.72,
              ),
              itemBuilder: (context, index) {
                final key = RoomLook.keys[index];
                final selected = key == current ||
                    (current == 'night' && key == 'raven') ||
                    (current == 'shore' && key == 'ocean');
                final asset = RoomLook.assetFor(key)!;
                return GestureDetector(
                  onTap: () => Navigator.pop(context, key),
                  child: Column(
                    children: [
                      Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: selected
                                  ? AppColors.teal
                                  : Colors.white24,
                              width: selected ? 2.5 : 1,
                            ),
                            image: DecorationImage(
                              image: AssetImage(asset),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        RoomLook.labelTr(key),
                        style: TextStyle(
                          color: selected ? AppColors.teal : Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
