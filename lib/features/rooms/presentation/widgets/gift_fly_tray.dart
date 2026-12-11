import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/features/rooms/data/room_models.dart';

/// Falla `FlyGiftLayout` benzeri sol şerit hediye tepsisi (orijinal çizim).
class GiftFlyTray extends StatelessWidget {
  const GiftFlyTray({super.key, this.gift});

  final GiftCatalogItem? gift;

  @override
  Widget build(BuildContext context) {
    if (gift == null) {
      return const SizedBox.shrink();
    }
    return Positioned(
      left: 12,
      top: 120,
      child: Material(
        color: Colors.transparent,
        child: AnimatedOpacity(
          opacity: 1,
          duration: const Duration(milliseconds: 200),
          child: Container(
            width: 180,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: LinearGradient(
                colors: [
                  Colors.black.withValues(alpha: 0.55),
                  AppColors.coral.withValues(alpha: 0.55),
                ],
              ),
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: SweepGradient(
                      colors: [
                        AppColors.nightGold,
                        AppColors.coral,
                        AppColors.teal,
                        AppColors.nightGold,
                      ],
                    ),
                  ),
                  child: const Icon(
                    Icons.card_giftcard,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    gift!.nameTr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
