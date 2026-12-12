import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/features/social/data/social_models.dart';

/// Falla tarzı küçük yüzen PK penceresi (küçültülebilir).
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

  @override
  Widget build(BuildContext context) {
    final awaiting = widget.match.awaitingOpponent;
    final canJoin = awaiting &&
        widget.myUserId != null &&
        widget.myUserId != widget.match.redUserId &&
        widget.myUserId != widget.match.starterId;

    if (_minimized) {
      return Align(
        alignment: Alignment.topRight,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 72, 12, 0),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => setState(() => _minimized = false),
              borderRadius: BorderRadius.circular(18),
              child: Ink(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: const LinearGradient(
                    colors: [Color(0xFFE53935), Color(0xFF1E88E5)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'PK',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _clock,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.open_in_full, color: Colors.white70, size: 14),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final red = widget.match.redScore;
    final blue = widget.match.blueScore;
    final total = (red + blue).clamp(1, 1 << 30);
    final redRatio = red / total;

    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 64, 28, 0),
        child: Material(
          color: Colors.transparent,
          elevation: 8,
          borderRadius: BorderRadius.circular(16),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              width: math.min(MediaQuery.sizeOf(context).width - 56, 340),
              child: Stack(
                children: [
                  // Kırmızı / mavi diyagonal zemin
                  CustomPaint(
                    painter: const _PkSplitPainter(),
                    child: const SizedBox(height: 148, width: double.infinity),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: IconButton(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 28,
                        minHeight: 28,
                      ),
                      tooltip: 'Küçült',
                      onPressed: () => setState(() => _minimized = true),
                      icon: const Icon(
                        Icons.remove,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 28, 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (awaiting)
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'PK ${widget.redName} başlattı, kim katılacak?',
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        Row(
                          children: [
                            _PkAvatar(
                              name: widget.redName,
                              color: const Color(0xFF2979FF),
                            ),
                            const Spacer(),
                            Column(
                              children: [
                                const Text(
                                  'PK',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 26,
                                    height: 1,
                                    letterSpacing: 1,
                                    shadows: [
                                      Shadow(
                                        color: Colors.black54,
                                        blurRadius: 4,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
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
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            _PkAvatar(
                              name: awaiting ? '?' : widget.blueName,
                              color: awaiting
                                  ? Colors.white24
                                  : const Color(0xFFE53935),
                              label: awaiting ? 'Bekleniyor' : widget.blueName,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: SizedBox(
                            height: 18,
                            child: Stack(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      flex: (redRatio * 1000).round().clamp(1, 1000),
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
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    child: Row(
                                      children: [
                                        Text(
                                          '$red',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 11,
                                          ),
                                        ),
                                        const Spacer(),
                                        Text(
                                          '$blue',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 11,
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
                          const SizedBox(height: 8),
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
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 6,
                                      ),
                                    ),
                                    child: const Text(
                                      'Katıl',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              if (canJoin && widget.canControl)
                                const SizedBox(width: 8),
                              if (widget.canControl)
                                TextButton(
                                  onPressed: widget.onFinish,
                                  child: const Text(
                                    'Bitir',
                                    style: TextStyle(color: Colors.white70),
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
      width: 72,
      child: Column(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: color,
            child: Text(
              letter,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            shown,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 11,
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
