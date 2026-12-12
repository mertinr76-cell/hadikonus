import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Oda zemini üstü: vignette + soft bokeh + hafif grain (FPS dostu).
class RoomAtmosphereOverlay extends StatefulWidget {
  const RoomAtmosphereOverlay({super.key});

  @override
  State<RoomAtmosphereOverlay> createState() => _RoomAtmosphereOverlayState();
}

class _RoomAtmosphereOverlayState extends State<RoomAtmosphereOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          return CustomPaint(
            painter: _AtmospherePainter(t: _ctrl.value),
            size: Size.infinite,
          );
        },
      ),
    );
  }
}

class _AtmospherePainter extends CustomPainter {
  _AtmospherePainter({required this.t});

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    // Soft bokeh orbs
    final orbs = <(Offset, double, Color)>[
      (
        Offset(size.width * 0.18, size.height * (0.22 + 0.02 * math.sin(t * math.pi * 2))),
        size.width * 0.28,
        const Color(0xFFFFC94A),
      ),
      (
        Offset(size.width * 0.82, size.height * (0.18 + 0.015 * math.cos(t * math.pi * 2))),
        size.width * 0.22,
        const Color(0xFFFF2D95),
      ),
      (
        Offset(size.width * 0.55, size.height * (0.08 + 0.01 * math.sin(t * math.pi * 2 + 1))),
        size.width * 0.2,
        const Color(0xFF7C4DFF),
      ),
    ];
    for (final (c, r, color) in orbs) {
      final paint = Paint()
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 48)
        ..color = color.withValues(alpha: 0.08);
      canvas.drawCircle(c, r, paint);
    }

    // Top/bottom vignette
    final vignette = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.black.withValues(alpha: 0.38),
          Colors.transparent,
          Colors.transparent,
          Colors.black.withValues(alpha: 0.55),
        ],
        stops: const [0, 0.22, 0.62, 1],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, vignette);

    // Subtle film grain (sparse dots, not every pixel)
    final rnd = math.Random(42);
    final grain = Paint()..color = Colors.white.withValues(alpha: 0.035);
    final count = (size.width * size.height / 2800).clamp(80, 220).toInt();
    for (var i = 0; i < count; i++) {
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * size.height;
      canvas.drawCircle(Offset(x, y), 0.6, grain);
    }
  }

  @override
  bool shouldRepaint(covariant _AtmospherePainter oldDelegate) =>
      oldDelegate.t != t;
}
