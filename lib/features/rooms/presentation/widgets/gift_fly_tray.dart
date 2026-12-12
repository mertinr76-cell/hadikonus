import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/features/rooms/data/room_models.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/gift_art.dart';

/// Falla `FlyGiftLayout` benzeri sol şerit hediye tepsisi + combo.
class GiftFlyTray extends StatefulWidget {
  const GiftFlyTray({super.key, this.event});

  final GiftBurstEvent? event;

  @override
  State<GiftFlyTray> createState() => _GiftFlyTrayState();
}

class _GiftFlyTrayState extends State<GiftFlyTray>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  GiftBurstEvent? _shown;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _sync(widget.event);
  }

  @override
  void didUpdateWidget(covariant GiftFlyTray oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.event;
    final prev = oldWidget.event;
    if (next?.gift.id != prev?.gift.id ||
        next?.combo != prev?.combo ||
        next?.quantity != prev?.quantity) {
      _sync(next);
    }
  }

  void _sync(GiftBurstEvent? event) {
    if (event == null) {
      _ctrl.reverse();
      return;
    }
    setState(() => _shown = event);
    _ctrl.forward(from: 0);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final event = _shown;
    if (event == null && _ctrl.isDismissed) {
      return const SizedBox.shrink();
    }
    return Positioned(
      left: 12,
      top: 120,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(-1.1, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic)),
        child: FadeTransition(
          opacity: _ctrl,
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: 200,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: LinearGradient(
                  colors: [
                    Colors.black.withValues(alpha: 0.62),
                    AppColors.coral.withValues(alpha: 0.5),
                  ],
                ),
                border: Border.all(
                  color: AppColors.gold.withValues(alpha: 0.55),
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.gold.withValues(alpha: 0.2),
                    blurRadius: 12,
                  ),
                ],
              ),
              child: Row(
                children: [
                  GiftArt(assetKey: event?.gift.assetKey, size: 40),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          event?.trayLabel ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                        if ((event?.combo ?? 0) > 1)
                          Text(
                            'COMBO x${event!.combo}',
                            style: const TextStyle(
                              color: Color(0xFFFFC94A),
                              fontWeight: FontWeight.w900,
                              fontSize: 11,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
