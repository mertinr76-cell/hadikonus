import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';

/// Dükkan / çanta grid’inde Falla tarzı görsel önizleme.
class CosmeticArt extends StatelessWidget {
  const CosmeticArt({
    super.key,
    required this.kind,
    this.assetKey,
    this.label,
    this.size = 88,
  });

  final String kind;
  final String? assetKey;
  final String? label;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = _palette(assetKey ?? kind);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _CosmeticPainter(
          kind: kind,
          colors: colors,
          seed: (assetKey ?? kind + (label ?? '')).hashCode,
        ),
        child: kind == 'bubble'
            ? Align(
                alignment: Alignment.center,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    'Merhaba',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.95),
                      fontWeight: FontWeight.w800,
                      fontSize: size * 0.12,
                    ),
                  ),
                ),
              )
            : null,
      ),
    );
  }

  static List<Color> _palette(String key) {
    final h = key.hashCode.abs();
    const sets = [
      [Color(0xFFFFD54F), Color(0xFFFF6F00), Color(0xFFFF4081)],
      [Color(0xFF00E5FF), Color(0xFF2979FF), Color(0xFFD500F9)],
      [Color(0xFF69F0AE), Color(0xFF00BFA5), Color(0xFF1DE9B6)],
      [Color(0xFFFF80AB), Color(0xFFE040FB), Color(0xFFFFD740)],
      [Color(0xFFFFAB40), Color(0xFFFF5252), Color(0xFFFFD740)],
      [AppColors.gold, AppColors.coral, Color(0xFF7C4DFF)],
    ];
    return sets[h % sets.length];
  }
}

class _CosmeticPainter extends CustomPainter {
  _CosmeticPainter({
    required this.kind,
    required this.colors,
    required this.seed,
  });

  final String kind;
  final List<Color> colors;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide * 0.42;
    switch (kind) {
      case 'frame':
        _paintFrame(canvas, c, r);
      case 'entrance':
        _paintEntrance(canvas, c, r);
      case 'bubble':
        _paintBubble(canvas, size);
      case 'lucky_id':
        _paintIdBadge(canvas, c, r);
      default:
        _paintFrame(canvas, c, r);
    }
  }

  void _paintFrame(Canvas canvas, Offset c, double r) {
    final ring = Paint()
      ..shader = SweepGradient(colors: [...colors, colors.first]).createShader(
        Rect.fromCircle(center: c, radius: r),
      )
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.18;
    canvas.drawCircle(c, r, ring);
    final glow = Paint()
      ..color = colors.first.withValues(alpha: 0.28)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawCircle(c, r * 0.78, glow);
    final fill = Paint()..color = const Color(0xFF1A1A22);
    canvas.drawCircle(c, r * 0.72, fill);
    // decorative spikes
    final spike = Paint()..color = colors[1].withValues(alpha: 0.9);
    for (var i = 0; i < 8; i++) {
      final a = (i / 8) * math.pi * 2 + seed * 0.01;
      final p1 = c + Offset(math.cos(a), math.sin(a)) * (r * 0.95);
      final p2 = c + Offset(math.cos(a), math.sin(a)) * (r * 1.12);
      canvas.drawLine(p1, p2, spike..strokeWidth = 2.2);
    }
  }

  void _paintEntrance(Canvas canvas, Offset c, double r) {
    final body = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors,
      ).createShader(Rect.fromCircle(center: c, radius: r));
    final path = Path()
      ..moveTo(c.dx - r * 0.7, c.dy + r * 0.2)
      ..lineTo(c.dx + r * 0.55, c.dy - r * 0.15)
      ..lineTo(c.dx + r * 0.35, c.dy + r * 0.35)
      ..close();
    canvas.drawPath(path, body);
    canvas.drawCircle(
      c + Offset(-r * 0.15, -r * 0.35),
      r * 0.18,
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
  }

  void _paintBubble(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.08, size.height * 0.18, size.width * 0.84, size.height * 0.55),
      const Radius.circular(14),
    );
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [
          colors.first.withValues(alpha: 0.85),
          colors.last.withValues(alpha: 0.65),
        ],
      ).createShader(rect.outerRect);
    canvas.drawRRect(rect, paint);
    canvas.drawRRect(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Colors.white.withValues(alpha: 0.55),
    );
    // sparkles
    final spark = Paint()..color = Colors.white.withValues(alpha: 0.9);
    canvas.drawCircle(Offset(size.width * 0.18, size.height * 0.22), 2.2, spark);
    canvas.drawCircle(Offset(size.width * 0.82, size.height * 0.28), 1.8, spark);
    canvas.drawCircle(Offset(size.width * 0.75, size.height * 0.65), 2.0, spark);
  }

  void _paintIdBadge(Canvas canvas, Offset c, double r) {
    final shield = Path()
      ..moveTo(c.dx, c.dy - r)
      ..lineTo(c.dx + r * 0.85, c.dy - r * 0.35)
      ..lineTo(c.dx + r * 0.7, c.dy + r * 0.55)
      ..lineTo(c.dx, c.dy + r)
      ..lineTo(c.dx - r * 0.7, c.dy + r * 0.55)
      ..lineTo(c.dx - r * 0.85, c.dy - r * 0.35)
      ..close();
    canvas.drawPath(
      shield,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
  }

  @override
  bool shouldRepaint(covariant _CosmeticPainter oldDelegate) {
    return oldDelegate.kind != kind ||
        oldDelegate.seed != seed ||
        oldDelegate.colors != colors;
  }
}
