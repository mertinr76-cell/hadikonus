import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/features/rooms/data/room_models.dart';

/// Tam ekran hediye patlaması — SVGA gelene kadar premium placeholder.
class GiftBurstOverlay extends StatefulWidget {
  const GiftBurstOverlay({
    super.key,
    required this.gift,
    required this.onDone,
  });

  final GiftCatalogItem gift;
  final VoidCallback onDone;

  @override
  State<GiftBurstOverlay> createState() => _GiftBurstOverlayState();
}

class _GiftBurstOverlayState extends State<GiftBurstOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(
      milliseconds: widget.gift.isFullscreen ? 2200 : 1400,
    ),
  );
  late final Animation<double> _scale = CurvedAnimation(
    parent: _controller,
    curve: Curves.elasticOut,
  );
  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.72, 1, curve: Curves.easeOut),
  );
  late final List<_Spark> _sparks = List.generate(18, (i) {
    final t = i / 18;
    return _Spark(
      angle: t * math.pi * 2,
      distance: 40 + (i % 5) * 18,
      size: 4 + (i % 3) * 2,
    );
  });

  @override
  void initState() {
    super.initState();
    _controller.forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final progress = _controller.value;
            return Opacity(
              opacity: 1 - _fade.value,
              child: ColoredBox(
                color: Colors.black.withValues(
                  alpha: (widget.gift.isFullscreen ? 0.55 : 0.35) *
                      (1 - _fade.value),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    for (var i = 0; i < _sparks.length; i++)
                      Transform.translate(
                        offset: Offset(
                          math.cos(_sparks[i].angle) *
                              _sparks[i].distance *
                              progress *
                              2.2,
                          math.sin(_sparks[i].angle) *
                              _sparks[i].distance *
                              progress *
                              2.2,
                        ),
                        child: Opacity(
                          opacity: (1 - progress).clamp(0.0, 1.0),
                          child: Container(
                            width: _sparks[i].size,
                            height: _sparks[i].size,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: i.isEven
                                  ? AppColors.nightGold
                                  : AppColors.coral,
                            ),
                          ),
                        ),
                      ),
                    Transform.scale(
                      scale: 0.55 + (_scale.value * 0.7),
                      child: child,
                    ),
                  ],
                ),
              ),
            );
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.all(widget.gift.isFullscreen ? 34 : 24),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const SweepGradient(
                    colors: [
                      AppColors.nightGold,
                      AppColors.coral,
                      Color(0xFFFF6B9D),
                      AppColors.nightGold,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.coral.withValues(alpha: 0.55),
                      blurRadius: 36,
                      spreadRadius: 6,
                    ),
                  ],
                ),
                child: Icon(
                  widget.gift.isFullscreen
                      ? Icons.auto_awesome
                      : Icons.card_giftcard_rounded,
                  size: widget.gift.isFullscreen ? 84 : 64,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                widget.gift.nameTr,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  shadows: const [
                    Shadow(color: Colors.black54, blurRadius: 8),
                  ],
                ),
              ),
              if (widget.gift.isFullscreen) ...[
                const SizedBox(height: 6),
                Text(
                  '${widget.gift.coinPrice}',
                  style: const TextStyle(
                    color: AppColors.nightGold,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Spark {
  const _Spark({
    required this.angle,
    required this.distance,
    required this.size,
  });

  final double angle;
  final double distance;
  final double size;
}
