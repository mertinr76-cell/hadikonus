import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/features/social/data/social_models.dart';

IconData familyEmblemIcon(String key) {
  return switch (key) {
    'star' => Icons.star_rounded,
    'fire' => Icons.local_fire_department_rounded,
    'moon' => Icons.nightlight_round,
    'wolf' => Icons.pets_rounded,
    'rose' => Icons.local_florist_rounded,
    'sword' => Icons.gavel_rounded,
    'diamond' => Icons.diamond_rounded,
    _ => Icons.workspace_premium_rounded,
  };
}

/// Klan arması: yüklenen görsel/GIF varsa onu, yoksa varsayılan ikon.
class FamilyEmblemAvatar extends StatelessWidget {
  const FamilyEmblemAvatar({
    super.key,
    required this.family,
    this.radius = 22,
  });

  final FamilyInfo family;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final url = family.emblemUrl?.trim();
    final size = radius * 2;
    if (url != null && url.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          url,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _fallback(size),
        ),
      );
    }
    return _fallback(size);
  }

  Widget _fallback(double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.gold.withValues(alpha: 0.2),
      ),
      child: Icon(
        familyEmblemIcon(family.emblemKey),
        color: AppColors.goldDeep,
        size: size * 0.5,
      ),
    );
  }
}
