import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/features/social/data/social_models.dart';

/// Falla tarzı küçük yüzen PK — küçültülünce / açıkken ekranda sürüklenir.
class PkOverlay extends StatefulWidget {
  const PkOverlay({
    super.key,
    required this.match,
    required this.redName,
    required this.blueName,
    required this.myUserId,
    required this.canControl,
    required this.onJoin,
    required this.onFinish,
    required this.onExpired,
  });

  final PkMatch match;
  final String redName;
  final String blueName;
  final String? myUserId;
  final bool canControl;
  final VoidCallback onJoin;
  final VoidCallback onFinish;
  final VoidCallback onExpired;

  @override
  State<PkOverlay> createState() => _PkOverlayState();
}

class _PkOverlayState extends State<PkOverlay> {
  Timer? _tick;
  int _left = 0;
  bool _expireFired = false;
  bool _minimized = false;
  bool _placed = false;
  Offset _pos = Offset.zero;
  Offset _dragStart = Offset.zero;
  Offset _posAtDragStart = Offset.zero;
  bool _didDrag = false;

  static const _expandedW = 260.0;
  static const _chipSize = Size(104, 34);

  @override
  void initState() {
    super.initState();
    _syncLeft();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => _syncLeft());
  }

  @override
  void didUpdateWidget(covariant PkOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.match.id != widget.match.id ||
        oldWidget.match.endsAt != widget.match.endsAt) {
      _expireFired = false;
      _minimized = false;
      _placed = false;
      _syncLeft();
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  void _syncLeft() {
    final left = widget.match.endsAt.difference(DateTime.now()).inSeconds;
    if (!mounted) {
      return;
    }
    setState(() => _left = left);
    if (left <= 0 && !_expireFired) {
      _expireFired = true;
      widget.onExpired();
    }
  }

  String get _clock {
    final secs = _left < 0 ? 0 : _left;
    final m = (secs ~/ 60).toString().padLeft(2, '0');
    final s = (secs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Size _boxSize({required bool awaiting, required bool canJoin}) {
    if (_minimized) {
      return _chipSize;
    }
    final h = (awaiting ? 18.0 : 0.0) +
        72.0 +
        ((canJoin || widget.canControl) ? 30.0 : 0.0);
    return Size(_expandedW, h.clamp(88.0, 130.0).toDouble());
  }

  void _ensureDefaultPos(Size screen, Size box) {
    if (_placed) {
      return;
    }
    _pos = Offset((screen.width - box.width) / 2, 56);
    _placed = true;
  }

  Offset _clamp(Offset raw, Size screen, Size box) {
    final maxX = math.max(0.0, screen.width - box.width);
    final maxY = math.max(0.0, screen.height - box.height - 8);
    return Offset(
      raw.dx.clamp(0.0, maxX),
      raw.dy.clamp(0.0, maxY),
    );
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final screen = Size(
      MediaQuery.sizeOf(context).width,
      MediaQuery.sizeOf(context).height - padding.top - padding.bottom,
    );

    final awaiting = widget.match.awaitingOpponent;
    final canJoin = awaiting &&
        widget.myUserId != null &&
        widget.myUserId != widget.match.redUserId &&
        widget.myUserId != widget.match.starterId;
    final box = _boxSize(awaiting: awaiting, canJoin: canJoin);
    _ensureDefaultPos(screen, box);
    final pos = _clamp(_pos, screen, box);

    return Positioned(
      left: pos.dx,
      top: pos.dy,
      child: GestureDetector(
        onPanStart: (details) {
          _dragStart = details.globalPosition;
          _posAtDragStart = _pos;
          _didDrag = false;
        },
        onPanUpdate: (details) {
          final delta = details.globalPosition - _dragStart;
          if (delta.distance > 5) {
            _didDrag = true;
          }
          setState(() {
            _pos = _clamp(_posAtDragStart + delta, screen, box);
          });
        },
        onPanEnd: (_) {
          if (_minimized && !_didDrag) {
            setState(() => _minimized = false);
          }
        },
        child: _minimized
            ? _buildChip()
            : _buildExpanded(awaiting: awaiting, canJoin: canJoin),
      ),
    );
  }

  Widget _buildChip() {
    return Material(
      color: Colors.transparent,
      elevation: 6,
      borderRadius: BorderRadius.circular(17),
      child: Container(
        width: _chipSize.width,
        height: _chipSize.height,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(17),
          gradient: const LinearGradient(
            colors: [Color(0xFFE53935), Color(0xFF1E88E5)],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            const Text(
              'PK',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 12,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                _clock,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                ),
              ),
            ),
            const Icon(Icons.open_in_full, color: Colors.white70, size: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildExpanded({required bool awaiting, required bool canJoin}) {
    final red = widget.match.redScore;
    final blue = widget.match.blueScore;
    final total = (red + blue).clamp(1, 1 << 30);
    final redRatio = red / total;

    return Material(
      color: Colors.transparent,
      elevation: 8,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: _expandedW,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(painter: const _PkSplitPainter()),
              ),
              Positioned(
                top: 0,
                right: 0,
                child: IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 24,
                    minHeight: 24,
                  ),
                  tooltip: 'Küçült',
                  onPressed: () => setState(() => _minimized = true),
                  icon: const Icon(Icons.remove, color: Colors.white, size: 15),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 22, 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (awaiting)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          '${widget.redName} · kim katılacak?',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 9,
                          ),
                        ),
                      ),
                    Row(
                      children: [
                        _PkAvatar(
                          name: widget.redName,
                          color: const Color(0xFF2979FF),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              const Text(
                                'PK',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 18,
                                  height: 1,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black54,
                                      blurRadius: 3,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 2),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.55),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  _clock,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 9,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        _PkAvatar(
                          name: awaiting ? '?' : widget.blueName,
                          color: awaiting
                              ? Colors.white24
                              : const Color(0xFFE53935),
                          label: awaiting ? 'Bekleniyor' : widget.blueName,
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: SizedBox(
                        height: 12,
                        child: Stack(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  flex:
                                      (redRatio * 1000).round().clamp(1, 1000),
                                  child: const ColoredBox(
                                    color: Color(0xFF2979FF),
                                  ),
                                ),
                                Expanded(
                                  flex: ((1 - redRatio) * 1000)
                                      .round()
                                      .clamp(1, 1000),
                                  child: const ColoredBox(
                                    color: Color(0xFFE53935),
                                  ),
                                ),
                              ],
                            ),
                            Positioned.fill(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 5),
                                child: Row(
                                  children: [
                                    Text(
                                      '$red',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 9,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      '$blue',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 9,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (canJoin || widget.canControl) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          if (canJoin)
                            Expanded(
                              child: FilledButton(
                                onPressed: widget.onJoin,
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF2ECC71),
                                  foregroundColor: Colors.white,
                                  visualDensity: VisualDensity.compact,
                                  minimumSize: const Size(0, 26),
                                  padding: EdgeInsets.zero,
                                ),
                                child: const Text(
                                  'Katıl',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ),
                          if (canJoin && widget.canControl)
                            const SizedBox(width: 6),
                          if (widget.canControl)
                            TextButton(
                              onPressed: widget.onFinish,
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                minimumSize: const Size(0, 26),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                              ),
                              child: const Text(
                                'Bitir',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PkAvatar extends StatelessWidget {
  const _PkAvatar({
    required this.name,
    required this.color,
    this.label,
  });

  final String name;
  final Color color;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final shown = label ?? name;
    final letter = name.isEmpty ? '?' : name.substring(0, 1);
    return SizedBox(
      width: 52,
      child: Column(
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: color,
            child: Text(
              letter,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 11,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            shown,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 8,
            ),
          ),
        ],
      ),
    );
  }
}

class _PkSplitPainter extends CustomPainter {
  const _PkSplitPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final red = Paint()..color = const Color(0xFFE53935);
    final blue = Paint()..color = const Color(0xFF1E88E5);
    final redPath = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.72, 0)
      ..lineTo(size.width * 0.58, size.height)
      ..lineTo(0, size.height)
      ..close();
    final bluePath = Path()
      ..moveTo(size.width * 0.72, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width * 0.58, size.height)
      ..close();
    canvas.drawPath(redPath, red);
    canvas.drawPath(bluePath, blue);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
