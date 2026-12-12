import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';

/// Tek satır ID: özel numara varsa o renkli gösterilir; ayrı rozet yok.
class UserIdBadges extends StatelessWidget {
  const UserIdBadges({
    super.key,
    required this.publicId,
    this.luckyId,
    this.compact = false,
    this.onDark = false,
  });

  final int publicId;
  final String? luckyId;
  final bool compact;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final fancy = luckyId != null && luckyId!.trim().isNotEmpty;
    final shown = fancy ? luckyId!.trim() : '$publicId';
    final label = 'ID:$shown';
    final fontSize = compact ? 12.0 : 13.0;

    if (!fancy) {
      return Text(
        label,
        style: TextStyle(
          color: onDark ? Colors.white70 : Colors.black54,
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
        ),
      );
    }

    final colors = _paletteFor(shown);
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) => LinearGradient(
        colors: colors,
      ).createShader(bounds),
      child: Text(
        label,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.3,
          shadows: [
            Shadow(
              color: colors.last.withValues(alpha: 0.55),
              blurRadius: 8,
            ),
          ],
        ),
      ),
    );
  }

  static List<Color> _paletteFor(String id) {
    final lower = id.toLowerCase();
    if (RegExp(r'^(.)\1+$').hasMatch(lower) ||
        lower == '777' ||
        lower == '888') {
      return const [Color(0xFFFFF59D), Color(0xFFFFD54F), AppColors.coral];
    }
    if (RegExp(r'^\d+$').hasMatch(lower)) {
      return const [Color(0xFF80D8FF), Color(0xFFEA80FC), Color(0xFFFFD740)];
    }
    final hash = lower.codeUnits.fold<int>(0, (a, b) => a + b);
    const palettes = [
      [Color(0xFFFF6B6B), Color(0xFFFFD93D)],
      [Color(0xFF4FACFE), Color(0xFF00F2FE)],
      [Color(0xFFF093FB), Color(0xFFF5576C)],
      [Color(0xFF43E97B), Color(0xFF38F9D7)],
      [Color(0xFFFA709A), Color(0xFFFEE140)],
      [AppColors.gold, AppColors.coral],
    ];
    return palettes[hash % palettes.length];
  }
}
