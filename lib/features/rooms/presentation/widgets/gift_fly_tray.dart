import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/features/rooms/data/room_models.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/gift_art.dart';

/// Falla `FlyGiftLayout` benzeri sol şerit hediye tepsisi.
class GiftFlyTray extends StatefulWidget {
  const GiftFlyTray({super.key, this.gift});

  final GiftCatalogItem? gift;

  @override
  State<GiftFlyTray> createState() => _GiftFlyTrayState();
}

class _GiftFlyTrayState extends State<GiftFlyTray>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  GiftCatalogItem? _shown;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _sync(widget.gift);
  }

  @override
  void didUpdateWidget(covariant GiftFlyTray oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.gift?.id != oldWidget.gift?.id) {
      _sync(widget.gift);
    }
  }

  void _sync(GiftCatalogItem? gift) {
    if (gift == null) {
      _ctrl.reverse();
      return;
    }
    setState(() => _shown = gift);
    _ctrl.forward(from: 0);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gift = _shown;
    if (gift == null && _ctrl.isDismissed) {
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
              width: 188,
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
                  GiftArt(assetKey: gift?.assetKey, size: 40),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      gift?.nameTr ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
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
