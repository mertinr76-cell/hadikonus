import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({
    this.size = 88,
    this.useLogo = true,
    super.key,
  });

  final double size;
  final bool useLogo;

  @override
  Widget build(BuildContext context) {
    if (useLogo) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * 0.28),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFF2D95).withValues(alpha: 0.45),
              blurRadius: 28,
              spreadRadius: 1,
            ),
            BoxShadow(
              color: const Color(0xFF00E5FF).withValues(alpha: 0.28),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.28),
          child: Image.asset(
            'assets/brand/hadikonus_logo.jpg',
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _FallbackMark(size: size),
          ),
        ),
      );
    }
    return _FallbackMark(size: size);
  }
}

class _FallbackMark extends StatelessWidget {
  const _FallbackMark({required this.size});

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
            Color(0xFFFFD54F),
            Color(0xFFFF2D95),
            Color(0xFF00E5FF),
            Color(0xFFFFD54F),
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
            colors: [Color(0xFFFF6B9A), Color(0xFF7B1FA2), Color(0xFF1A0A2E)],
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
