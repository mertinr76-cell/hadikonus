import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';

/// Sayısal genel ID + (varsa) renkli özel ID rozeti.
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
    final muted = onDark ? Colors.white70 : Colors.black54;
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          'ID:$publicId',
          style: TextStyle(
            color: muted,
            fontSize: compact ? 12 : 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        if (luckyId != null && luckyId!.trim().isNotEmpty)
          _LuckyIdChip(luckyId: luckyId!.trim(), compact: compact),
      ],
    );
  }
}

class _LuckyIdChip extends StatelessWidget {
  const _LuckyIdChip({required this.luckyId, required this.compact});

  final String luckyId;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = _paletteFor(luckyId);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colors),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: colors.last.withValues(alpha: 0.35),
            blurRadius: 8,
          ),
        ],
      ),
      child: Text(
        luckyId,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: compact ? 11 : 12,
          letterSpacing: 0.4,
        ),
      ),
    );
  }

  static List<Color> _paletteFor(String id) {
    final lower = id.toLowerCase();
    if (RegExp(r'^(.)\1+$').hasMatch(lower) || lower == '777' || lower == '888') {
      return const [Color(0xFFFFD54F), AppColors.coral];
    }
    if (RegExp(r'^\d+$').hasMatch(lower)) {
      return const [Color(0xFF7C4DFF), Color(0xFF00BFA5)];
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
