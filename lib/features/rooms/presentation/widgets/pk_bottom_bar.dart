import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/features/social/data/social_models.dart';

/// Canlı PK skoru — oda alt çubuğunun üstünde sabit bar.
class PkBottomBar extends StatefulWidget {
  const PkBottomBar({
    super.key,
    required this.match,
    required this.redName,
    required this.blueName,
    this.giftLabel,
    this.opponentRoomTitle,
    this.myUserId,
    this.canControl = false,
    this.onJoin,
    this.onFinish,
    this.onExpired,
  });

  final PkMatch match;
  final String redName;
  final String blueName;
  final String? giftLabel;
  final String? opponentRoomTitle;
  final String? myUserId;
  final bool canControl;
  final VoidCallback? onJoin;
  final VoidCallback? onFinish;
  final VoidCallback? onExpired;

  @override
  State<PkBottomBar> createState() => _PkBottomBarState();
}

class _PkBottomBarState extends State<PkBottomBar> {
  Timer? _tick;
  int _left = 0;
  var _expireFired = false;

  @override
  void initState() {
    super.initState();
    _sync();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => _sync());
  }

  @override
  void didUpdateWidget(covariant PkBottomBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.match.id != widget.match.id ||
        oldWidget.match.endsAt != widget.match.endsAt) {
      _expireFired = false;
      _sync();
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  void _sync() {
    final left = widget.match.endsAt.difference(DateTime.now()).inSeconds;
    if (!mounted) {
      return;
    }
    setState(() => _left = left);
    if (left <= 0 && !_expireFired) {
      _expireFired = true;
      widget.onExpired?.call();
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
    final red = widget.match.redScore;
    final blue = widget.match.blueScore;
    final total = (red + blue).clamp(1, 1 << 30);
    final redRatio = red / total;

    return Material(
      color: const Color(0xEE12121A),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Text(
                  'PK',
                  style: TextStyle(
                    color: Color(0xFFFFC94A),
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    awaiting
                        ? '${widget.redName} · rakip bekleniyor'
                        : '${widget.redName}  vs  ${widget.blueName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                Text(
                  _clock,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            if (widget.giftLabel != null || widget.opponentRoomTitle != null) ...[
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  [
                    if (widget.giftLabel != null) 'Skor hediyesi: ${widget.giftLabel}',
                    if (widget.opponentRoomTitle != null)
                      'Rakip oda: ${widget.opponentRoomTitle}',
                  ].join(' · '),
                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                ),
              ),
            ],
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: SizedBox(
                height: 14,
                child: Stack(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          flex: (redRatio * 1000).round().clamp(1, 1000),
                          child: const ColoredBox(color: Color(0xFF2979FF)),
                        ),
                        Expanded(
                          flex: ((1 - redRatio) * 1000).round().clamp(1, 1000),
                          child: const ColoredBox(color: Color(0xFFE53935)),
                        ),
                      ],
                    ),
                    Positioned.fill(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Row(
                          children: [
                            Text(
                              '$red',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 10,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '$blue',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 10,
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
              const SizedBox(height: 6),
              Row(
                children: [
                  if (canJoin)
                    Expanded(
                      child: FilledButton(
                        onPressed: widget.onJoin,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF2ECC71),
                          minimumSize: const Size(0, 32),
                        ),
                        child: const Text(
                          'Katıl',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  if (canJoin && widget.canControl) const SizedBox(width: 8),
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
    );
  }
}
