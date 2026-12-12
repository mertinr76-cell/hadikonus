import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/features/profile/data/gender.dart';

/// Falla tarzı konuşma dalgası — profil etrafında genişleyen halkalar.
class SpeakingVoiceRing extends StatefulWidget {
  const SpeakingVoiceRing({
    super.key,
    required this.size,
    required this.gender,
    required this.active,
    this.intensity = 0.7,
  });

  final double size;
  final String? gender;
  final bool active;

  /// 0–1; ses seviyesine göre halka gücü.
  final double intensity;

  @override
  State<SpeakingVoiceRing> createState() => _SpeakingVoiceRingState();
}

class _SpeakingVoiceRingState extends State<SpeakingVoiceRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (widget.active) {
      _ctrl.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant SpeakingVoiceRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!widget.active && _ctrl.isAnimating) {
      _ctrl
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) {
      return SizedBox(width: widget.size, height: widget.size);
    }
    final color = ProfileGender.voiceRingColor(widget.gender);
    final strength = widget.intensity.clamp(0.25, 1.0);
    final ringBox = widget.size * 1.55;

    return SizedBox(
      width: ringBox,
      height: ringBox,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          return CustomPaint(
            size: Size.square(ringBox),
            painter: _VoiceRipplePainter(
              progress: _ctrl.value,
              color: color,
              strength: strength,
              coreSize: widget.size,
            ),
          );
        },
      ),
    );
  }
}

class _VoiceRipplePainter extends CustomPainter {
  _VoiceRipplePainter({
    required this.progress,
    required this.color,
    required this.strength,
    required this.coreSize,
  });

  final double progress;
  final Color color;
  final double strength;
  final double coreSize;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final base = coreSize / 2;

    for (var i = 0; i < 3; i++) {
      final phase = (progress + i / 3) % 1.0;
      final radius = base + phase * (size.width / 2 - base) * 0.95;
      final opacity = ((1 - phase) * 0.62 * strength).clamp(0.0, 0.78);
      final stroke = (2.4 + (1 - phase) * 2.4) * strength;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = color.withValues(alpha: opacity);
      canvas.drawCircle(center, radius, paint);

      // Soft glow halo
      final glow = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke + 4
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5)
        ..color = color.withValues(alpha: opacity * 0.5);
      canvas.drawCircle(center, radius, glow);
    }

    // Inner accent ring hugging the avatar
    final inner = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = color.withValues(alpha: 0.85 * strength);
    canvas.drawCircle(center, base + 1.5, inner);
  }

  @override
  bool shouldRepaint(covariant _VoiceRipplePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.strength != strength ||
        oldDelegate.coreSize != coreSize;
  }
}
