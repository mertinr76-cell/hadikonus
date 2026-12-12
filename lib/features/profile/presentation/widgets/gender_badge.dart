import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/features/profile/data/gender.dart';

/// Küçük cinsiyet rozeti — profil / oda kartı.
class GenderBadge extends StatelessWidget {
  const GenderBadge({
    super.key,
    required this.gender,
    this.compact = false,
    this.onDark = false,
  });

  final String? gender;
  final bool compact;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final g = ProfileGender.normalize(gender);
    if (g == ProfileGender.unspecified) {
      return const SizedBox.shrink();
    }
    final color = ProfileGender.badgeColor(g);
    final label = ProfileGender.labelTr(g);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        color: color.withValues(alpha: onDark ? 0.28 : 0.16),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ProfileGender.icon(g), size: compact ? 12 : 14, color: color),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              color: onDark ? Colors.white : color,
              fontSize: compact ? 10 : 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
