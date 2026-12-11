import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({this.size = 88, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.045),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.28),
        gradient: const SweepGradient(
          colors: [
            AppColors.gold,
            AppColors.coral,
            AppColors.nightGold,
            AppColors.gold,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.coral.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * 0.24),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.coral, AppColors.amber, AppColors.night],
          ),
        ),
        child: Icon(
          Icons.mic_rounded,
          color: Colors.white,
          size: size * 0.46,
        ),
      ),
    );
  }
}
