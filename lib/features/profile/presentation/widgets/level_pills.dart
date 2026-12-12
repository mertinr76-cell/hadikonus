import 'package:material_ui/material_ui.dart';

/// Falla tarzı üç rozet: Zenginlik · Cazibe · Aktiflik
class LevelPillsRow extends StatelessWidget {
  const LevelPillsRow({
    super.key,
    required this.wealthLevel,
    required this.charmLevel,
    required this.activityLevel,
    this.compact = false,
    this.onTap,
  });

  final int wealthLevel;
  final int charmLevel;
  final int activityLevel;
  final bool compact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _LevelPill(
          icon: Icons.diamond,
          value: wealthLevel,
          colors: const [Color(0xFF5C1A9E), Color(0xFFE91E63)],
          compact: compact,
        ),
        SizedBox(width: compact ? 4 : 6),
        _LevelPill(
          icon: Icons.favorite,
          value: charmLevel,
          colors: const [Color(0xFF4A148C), Color(0xFF7B1FA2)],
          compact: compact,
          crowned: true,
        ),
        SizedBox(width: compact ? 4 : 6),
        _LevelPill(
          icon: Icons.star,
          value: activityLevel,
          colors: const [Color(0xFFFF4081), Color(0xFFFFAB40)],
          compact: compact,
        ),
      ],
    );
    if (onTap == null) {
      return row;
    }
    return GestureDetector(onTap: onTap, child: row);
  }
}

class _LevelPill extends StatelessWidget {
  const _LevelPill({
    required this.icon,
    required this.value,
    required this.colors,
    this.compact = false,
    this.crowned = false,
  });

  final IconData icon;
  final int value;
  final List<Color> colors;
  final bool compact;
  final bool crowned;

  @override
  Widget build(BuildContext context) {
    final h = compact ? 22.0 : 26.0;
    return Container(
      height: h,
      padding: EdgeInsets.only(
        left: compact ? 4 : 5,
        right: compact ? 8 : 10,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        gradient: LinearGradient(colors: colors),
        border: Border.all(color: const Color(0xFFFFD54F), width: 1),
        boxShadow: [
          BoxShadow(
            color: colors.last.withValues(alpha: 0.35),
            blurRadius: 6,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(icon, color: Colors.white, size: compact ? 13 : 15),
              if (crowned)
                const Positioned(
                  top: -5,
                  left: 2,
                  child: Icon(
                    Icons.workspace_premium,
                    color: Color(0xFFFFD54F),
                    size: 9,
                  ),
                ),
            ],
          ),
          SizedBox(width: compact ? 3 : 4),
          Text(
            '$value',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontStyle: FontStyle.italic,
              fontSize: compact ? 11 : 12,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}
