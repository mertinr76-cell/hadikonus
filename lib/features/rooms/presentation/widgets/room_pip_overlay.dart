import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/routing/app_router.dart';
import 'package:hadikonus/core/routing/routes.dart';
import 'package:hadikonus/features/rooms/presentation/room_controller.dart';
import 'package:hadikonus/features/rooms/presentation/room_hold.dart';

/// Küçültülmüş oda balonu — odadan çıkmadan gezmek için.
class RoomPipOverlay extends ConsumerStatefulWidget {
  const RoomPipOverlay({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<RoomPipOverlay> createState() => _RoomPipOverlayState();
}

class _RoomPipOverlayState extends ConsumerState<RoomPipOverlay> {
  Offset _pos = const Offset(16, 120);
  bool _placed = false;
  GoRouter? _boundRouter;
  String? _lastPath;

  @override
  void dispose() {
    _boundRouter?.routerDelegate.removeListener(_onRoute);
    super.dispose();
  }

  void _onRoute() {
    if (!mounted || _boundRouter == null) {
      return;
    }
    // Router ilk kurulumda build sırasında notify eder; path değişince yenile.
    final path = _pathOf(_boundRouter!);
    if (path == _lastPath) {
      return;
    }
    _lastPath = path;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  void _bindRouter(GoRouter router) {
    if (identical(router, _boundRouter)) {
      return;
    }
    _boundRouter?.routerDelegate.removeListener(_onRoute);
    _boundRouter = router;
    _boundRouter!.routerDelegate.addListener(_onRoute);
  }

  String _pathOf(GoRouter router) {
    final matches = router.routerDelegate.currentConfiguration.matches;
    if (matches.isEmpty) {
      return router.routerDelegate.currentConfiguration.uri.path;
    }
    return matches.last.matchedLocation;
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    _bindRouter(router);

    final held = ref.watch(heldRoomProvider);
    final path = _pathOf(router);
    final onRoom =
        held != null && path.startsWith('/room/${held.roomId}');
    final showPip = held != null && !onRoom;
    final size = MediaQuery.sizeOf(context);
    if (!_placed) {
      _pos = Offset(size.width - 132, size.height - 220);
      _placed = true;
    }

    return Stack(
      children: [
        widget.child,
        if (showPip)
          Positioned(
            left: _pos.dx.clamp(8.0, size.width - 120),
            top: _pos.dy.clamp(40.0, size.height - 100),
            child: GestureDetector(
              onPanUpdate: (d) => setState(() => _pos += d.delta),
              child: Material(
                color: Colors.transparent,
                elevation: 10,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  onTap: () => router.go(AppRoutes.roomPath(held.roomId)),
                  borderRadius: BorderRadius.circular(18),
                  child: Ink(
                    width: 112,
                    padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1A1A22), Color(0xFF2A2A38)],
                      ),
                      border: Border.all(color: Colors.white24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.4),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.graphic_eq_rounded,
                          color: Color(0xFFFFC94A),
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            held.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () async {
                            final id = held.roomId;
                            await ref
                                .read(roomSessionProvider(id).notifier)
                                .leave();
                            ref.read(heldRoomProvider.notifier).clear();
                          },
                          child: const Padding(
                            padding: EdgeInsets.only(left: 4),
                            child: Icon(
                              Icons.close,
                              color: Colors.white54,
                              size: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
