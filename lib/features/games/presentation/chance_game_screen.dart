import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/features/games/data/games_repository.dart';
import 'package:hadikonus/features/profile/data/profile_repository.dart';
import 'package:hadikonus/features/rooms/data/rooms_repository.dart';
import 'package:hadikonus/features/rooms/falla_imported_assets.dart';

Future<void> showChanceGameScreen(
  BuildContext context,
  WidgetRef ref, {
  required String roomId,
  required String gameCode,
  int initialStake = 10,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Kapat',
    barrierColor: const Color(0xEE050505),
    transitionDuration: const Duration(milliseconds: 320),
    pageBuilder: (context, anim, secondary) {
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
        child: FadeTransition(
          opacity: anim,
          child: ChanceGameScreen(
            roomId: roomId,
            gameCode: gameCode,
            initialStake: initialStake,
          ),
        ),
      );
    },
  );
}

class ChanceGameMeta {
  const ChanceGameMeta({
    required this.code,
    required this.title,
    required this.tagline,
    required this.payHint,
    required this.felt,
    required this.rail,
    required this.neon,
    required this.icon,
    this.asset,
  });

  final String code;
  final String title;
  final String tagline;
  final String payHint;
  final Color felt;
  final Color rail;
  final Color neon;
  final IconData icon;
  final String? asset;

  static const chips = <int>[10, 50, 100, 500, 1000];

  static const all = <ChanceGameMeta>[
    ChanceGameMeta(
      code: 'dice',
      title: 'ZAR MASASI',
      tagline: 'Yüksek zar = büyük ödeme',
      payHint: '6 → ×4 · 5 → ×2',
      felt: Color(0xFF0F3D2E),
      rail: Color(0xFF5D4037),
      neon: Color(0xFFFFD54F),
      icon: Icons.casino,
    ),
    ChanceGameMeta(
      code: 'luck',
      title: 'ŞANS ÇEMBERİ',
      tagline: 'İğne %20 bölgede dursun',
      payHint: 'Kazanırsan ×2–×4',
      felt: Color(0xFF1A1030),
      rail: Color(0xFF3E2723),
      neon: Color(0xFFFF4081),
      asset: FallaAssets.gameSans,
      icon: Icons.auto_awesome,
    ),
    ChanceGameMeta(
      code: 'slot777',
      title: 'SLOT 777',
      tagline: 'Klasik üç makara',
      payHint: '777 → ×5 jackpot',
      felt: Color(0xFF1B0A0A),
      rail: Color(0xFFB8860B),
      neon: Color(0xFFFFC107),
      asset: FallaAssets.gameOkey,
      icon: Icons.view_week_rounded,
    ),
    ChanceGameMeta(
      code: 'wheel',
      title: 'ALTIN ÇARK',
      tagline: 'Çevir — altına denk getir',
      payHint: 'Altın dilim → ×3–×5',
      felt: Color(0xFF062A33),
      rail: Color(0xFF4E342E),
      neon: Color(0xFF26C6DA),
      asset: FallaAssets.gameLudo,
      icon: Icons.donut_large,
    ),
    ChanceGameMeta(
      code: 'fruit',
      title: 'MEYVE SLOT',
      tagline: 'Üç aynı meyve hizala',
      payHint: 'Üçlü → ×4',
      felt: Color(0xFF12301A),
      rail: Color(0xFF5D4037),
      neon: Color(0xFF69F0AE),
      asset: FallaAssets.gameUno,
      icon: Icons.spa,
    ),
  ];

  static ChanceGameMeta of(String code) =>
      all.firstWhere((g) => g.code == code, orElse: () => all.first);
}

class ChanceGameScreen extends ConsumerStatefulWidget {
  const ChanceGameScreen({
    super.key,
    required this.roomId,
    required this.gameCode,
    this.initialStake = 10,
  });

  final String roomId;
  final String gameCode;
  final int initialStake;

  @override
  ConsumerState<ChanceGameScreen> createState() => _ChanceGameScreenState();
}

class _ChanceGameScreenState extends ConsumerState<ChanceGameScreen>
    with TickerProviderStateMixin {
  late int _stake;
  var _busy = false;
  GameRoundResult? _result;
  String? _error;
  var _sessionWon = 0;
  var _sessionLost = 0;
  var _sessionNet = 0;
  final _history = <_Hist>[];

  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  );
  late final AnimationController _winBurst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat(reverse: true);

  int _diceFace = 1;
  double _wheelTurns = 0;
  List<String> _slotFaces = const ['7', 'BAR', '7'];
  List<String> _fruitFaces = const ['🍒', '🍋', '🍉'];
  double _luckAngle = 0;
  final _rng = math.Random();

  ChanceGameMeta get _meta => ChanceGameMeta.of(widget.gameCode);

  @override
  void initState() {
    super.initState();
    _stake = widget.initialStake.clamp(1, 1000);
  }

  @override
  void dispose() {
    _spin.dispose();
    _winBurst.dispose();
    _ambient.dispose();
    super.dispose();
  }

  Future<void> _play() async {
    final repo = ref.read(gamesRepositoryProvider);
    final wallet = ref.read(myWalletProvider).asData?.value;
    if (repo == null || _busy) {
      return;
    }
    if (wallet != null && wallet.coins < _stake) {
      setState(() => _error = 'Yetersiz altın — cüzdanını kontrol et.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
      _result = null;
    });
    _winBurst.reset();
    unawaited(_spin.forward(from: 0));

    final tease = Timer.periodic(const Duration(milliseconds: 55), (_) {
      if (!mounted || !_busy) {
        return;
      }
      setState(() => _teaseVisuals());
    });

    try {
      final result = await repo.play(
        roomId: widget.roomId,
        gameCode: widget.gameCode,
        stake: _stake,
      );
      ref.invalidate(myWalletProvider);
      // Dramatik duruş: spin en az ~1.8s
      final left = const Duration(milliseconds: 1800) -
          Duration(milliseconds: (_spin.value * 2800).round());
      if (left > Duration.zero) {
        await Future<void>.delayed(left);
      }
      tease.cancel();
      if (!mounted) {
        return;
      }
      _applyResult(result);
      setState(() {
        _result = result;
        _busy = false;
        if (result.payout > 0) {
          _sessionWon += 1;
          _sessionNet += result.payout - _stake;
          unawaited(_winBurst.forward(from: 0));
        } else {
          _sessionLost += 1;
          _sessionNet -= _stake;
        }
        _history.insert(
          0,
          _Hist(win: result.payout > 0, payout: result.payout, stake: _stake),
        );
        if (_history.length > 8) {
          _history.removeLast();
        }
      });
      if (_spin.status != AnimationStatus.completed) {
        await _spin.forward();
      }
    } on Object catch (error) {
      tease.cancel();
      if (!mounted) {
        return;
      }
      _spin.stop();
      setState(() {
        _busy = false;
        _error = friendlyRoomError(error);
      });
    }
  }

  void _teaseVisuals() {
    switch (widget.gameCode) {
      case 'dice':
        _diceFace = 1 + _rng.nextInt(6);
      case 'luck':
        _luckAngle += 0.35;
      case 'slot777':
        const pool = ['7', 'BAR', '★', 'A', '9', 'K'];
        _slotFaces = List.generate(3, (_) => pool[_rng.nextInt(pool.length)]);
      case 'wheel':
        _wheelTurns += 0.09;
      case 'fruit':
        const pool = ['🍒', '🍋', '🍉', '🍇', '🍊', '⭐'];
        _fruitFaces = List.generate(3, (_) => pool[_rng.nextInt(pool.length)]);
    }
  }

  void _applyResult(GameRoundResult result) {
    switch (widget.gameCode) {
      case 'dice':
        _diceFace = (result.roll ?? 1).clamp(1, 6);
      case 'luck':
        // Win lands near "hot" zone (~ top); lose elsewhere.
        _luckAngle = result.win == true || result.payout > 0
            ? -math.pi / 2 + (_rng.nextDouble() * 0.35 - 0.17)
            : math.pi * (0.4 + _rng.nextDouble() * 1.4);
      case 'slot777':
        final s = (result.symbol ?? 'XXX');
        if (s == '777' || result.payout > 0 && s.contains('777')) {
          _slotFaces = const ['7', '7', '7'];
        } else {
          final padded = s.padRight(3, 'X');
          _slotFaces = [
            padded[0],
            padded.length > 1 ? padded[1] : 'X',
            padded.length > 2 ? padded[2] : 'X',
          ];
        }
      case 'wheel':
        // Land pointer on gold vs empty
        _wheelTurns = result.payout > 0 ? 8.125 : 7.62;
      case 'fruit':
        final sym = result.symbol ?? '';
        if (result.payout > 0) {
          if (sym.contains('🍋')) {
            _fruitFaces = const ['🍋', '🍋', '🍋'];
          } else if (sym.contains('🍉')) {
            _fruitFaces = const ['🍉', '🍉', '🍉'];
          } else {
            _fruitFaces = const ['🍒', '🍒', '🍒'];
          }
        } else if (sym.contains('🍉🍒🍋')) {
          _fruitFaces = const ['🍉', '🍒', '🍋'];
        } else if (sym.contains('🍋🍉🍒')) {
          _fruitFaces = const ['🍋', '🍉', '🍒'];
        } else {
          _fruitFaces = const ['🍒', '🍋', '🍉'];
        }
    }
  }

  void _pickChip(int value) {
    if (_busy) {
      return;
    }
    setState(() => _stake = value);
  }

  @override
  Widget build(BuildContext context) {
    final meta = _meta;
    final wallet = ref.watch(myWalletProvider).asData?.value;
    final coins = wallet?.coins;
    final win = (_result?.payout ?? 0) > 0;

    return Material(
      color: Colors.transparent,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440, maxHeight: 780),
            child: Container(
              margin: const EdgeInsets.fromLTRB(8, 6, 8, 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: meta.rail, width: 3),
                boxShadow: [
                  BoxShadow(
                    color: meta.neon.withValues(alpha: 0.22),
                    blurRadius: 28,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(23),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              meta.felt,
                              Color.lerp(meta.felt, Colors.black, 0.45)!,
                              const Color(0xFF090909),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Felt pattern
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _FeltDotsPainter(
                          color: Colors.white.withValues(alpha: 0.035),
                        ),
                      ),
                    ),
                    Column(
                      children: [
                        _CasinoHeader(
                          meta: meta,
                          coins: coins,
                          onClose: () => Navigator.pop(context),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: _PaytableStrip(meta: meta),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                            child: AnimatedBuilder(
                              animation: Listenable.merge([
                                _spin,
                                _ambient,
                                _winBurst,
                              ]),
                              builder: (context, _) {
                                return _MachineFrame(
                                  rail: meta.rail,
                                  neon: meta.neon,
                                  glow: _ambient.value,
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      _GameCanvas(
                                        code: widget.gameCode,
                                        meta: meta,
                                        spin: _spin.value,
                                        diceFace: _diceFace,
                                        wheelTurns: _wheelTurns,
                                        slotFaces: _slotFaces,
                                        fruitFaces: _fruitFaces,
                                        luckAngle: _luckAngle,
                                        busy: _busy,
                                      ),
                                      if (win && _winBurst.value > 0)
                                        _CoinRain(progress: _winBurst.value),
                                      if (_result != null && !_busy)
                                        Align(
                                          alignment: Alignment.topCenter,
                                          child: win
                                              ? _JackpotBanner(
                                                  payout: _result!.payout,
                                                  neon: meta.neon,
                                                  pulse: _ambient.value,
                                                )
                                              : _LoseBanner(pulse: _ambient.value),
                                        ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        _SessionStrip(
                          won: _sessionWon,
                          lost: _sessionLost,
                          net: _sessionNet,
                          history: _history,
                          neon: meta.neon,
                        ),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Color(0xFFFF8A80),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        _BetRail(
                          stake: _stake,
                          busy: _busy,
                          neon: meta.neon,
                          rail: meta.rail,
                          onChip: _pickChip,
                          onPlay: () => unawaited(_play()),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Hist {
  const _Hist({required this.win, required this.payout, required this.stake});
  final bool win;
  final int payout;
  final int stake;
}

class _CasinoHeader extends StatelessWidget {
  const _CasinoHeader({
    required this.meta,
    required this.coins,
    required this.onClose,
  });

  final ChanceGameMeta meta;
  final int? coins;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 4),
      child: Row(
        children: [
          IconButton(
            onPressed: onClose,
            icon: const Icon(Icons.close, color: Colors.white70),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  meta.title,
                  style: TextStyle(
                    color: meta.neon,
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                    letterSpacing: 1.2,
                  ),
                ),
                Text(
                  meta.tagline,
                  style: const TextStyle(color: Colors.white60, fontSize: 11),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: meta.neon.withValues(alpha: 0.55)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.monetization_on, color: meta.neon, size: 16),
                const SizedBox(width: 4),
                Text(
                  coins == null ? '…' : _fmt(coins!),
                  style: TextStyle(
                    color: meta.neon,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
    );
  }
}

String _fmt(int n) {
  final s = '$n';
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final fromEnd = s.length - i;
    buf.write(s[i]);
    if (fromEnd > 1 && fromEnd % 3 == 1) {
      buf.write('.');
    }
  }
  return buf.toString();
}

class _PaytableStrip extends StatelessWidget {
  const _PaytableStrip({required this.meta});
  final ChanceGameMeta meta;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: meta.neon.withValues(alpha: 0.25)),
      ),
      child: Text(
        'ÖDEME TABLOSU · ${meta.payHint} · uygulama altını',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: meta.neon.withValues(alpha: 0.9),
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

class _MachineFrame extends StatelessWidget {
  const _MachineFrame({
    required this.rail,
    required this.neon,
    required this.glow,
    required this.child,
  });

  final Color rail;
  final Color neon;
  final double glow;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: rail, width: 4),
        boxShadow: [
          BoxShadow(
            color: neon.withValues(alpha: 0.12 + 0.18 * glow),
            blurRadius: 22,
          ),
        ],
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF1C1510),
            Color.lerp(rail, Colors.black, 0.7)!,
          ],
        ),
      ),
      padding: const EdgeInsets.all(8),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: const Color(0xFF0A0A0C),
          border: Border.all(color: neon.withValues(alpha: 0.35)),
        ),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }
}

class _GameCanvas extends StatelessWidget {
  const _GameCanvas({
    required this.code,
    required this.meta,
    required this.spin,
    required this.diceFace,
    required this.wheelTurns,
    required this.slotFaces,
    required this.fruitFaces,
    required this.luckAngle,
    required this.busy,
  });

  final String code;
  final ChanceGameMeta meta;
  final double spin;
  final int diceFace;
  final double wheelTurns;
  final List<String> slotFaces;
  final List<String> fruitFaces;
  final double luckAngle;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return switch (code) {
      'dice' => _DiceTable(face: diceFace, spin: spin, neon: meta.neon),
      'luck' => _LuckWheel(
          angle: luckAngle + (busy ? spin * 12 : 0),
          neon: meta.neon,
          busy: busy,
        ),
      'slot777' => _SlotMachine(
          faces: slotFaces,
          spin: spin,
          neon: meta.neon,
          busy: busy,
        ),
      'wheel' => _FortuneWheel(
          turns: wheelTurns,
          neon: meta.neon,
          busy: busy,
          spin: spin,
        ),
      'fruit' => _FruitMachine(
          faces: fruitFaces,
          spin: spin,
          neon: meta.neon,
          busy: busy,
        ),
      _ => Icon(meta.icon, color: meta.neon, size: 64),
    };
  }
}

class _DiceTable extends StatelessWidget {
  const _DiceTable({
    required this.face,
    required this.spin,
    required this.neon,
  });
  final int face;
  final double spin;
  final Color neon;

  @override
  Widget build(BuildContext context) {
    final rolling = spin > 0 && spin < 1;
    final angle = rolling ? spin * math.pi * 10 : 0.0;
    final bounce = rolling ? math.sin(spin * math.pi * 6) * 18 : 0.0;
    return Stack(
      alignment: Alignment.center,
      children: [
        CustomPaint(size: Size.infinite, painter: _CrapsFeltPainter()),
        Transform.translate(
          offset: Offset(0, -bounce),
          child: Transform.rotate(
            angle: angle,
            child: _DiceCube(face: face, neon: neon),
          ),
        ),
      ],
    );
  }
}

class _CrapsFeltPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = const Color(0xFF0B3D2C));
    final line = Paint()
      ..color = Colors.white24
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect.deflate(18),
        const Radius.circular(12),
      ),
      line,
    );
    final tp = TextPainter(
      text: const TextSpan(
        text: 'PASS  ·  HIGH  ·  LOW',
        style: TextStyle(
          color: Colors.white38,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 2,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset((size.width - tp.width) / 2, size.height - 28));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DiceCube extends StatelessWidget {
  const _DiceCube({required this.face, required this.neon});
  final int face;
  final Color neon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 118,
      height: 118,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF8E1), Color(0xFFFFECB3)],
        ),
        border: Border.all(color: neon, width: 2),
        boxShadow: [
          BoxShadow(color: neon.withValues(alpha: 0.4), blurRadius: 18),
          const BoxShadow(
            color: Colors.black54,
            blurRadius: 12,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: CustomPaint(painter: _DicePipsPainter(face: face)),
    );
  }
}

class _DicePipsPainter extends CustomPainter {
  _DicePipsPainter({required this.face});
  final int face;

  static const _map = <int, List<Offset>>{
    1: [Offset(0.5, 0.5)],
    2: [Offset(0.28, 0.28), Offset(0.72, 0.72)],
    3: [Offset(0.28, 0.28), Offset(0.5, 0.5), Offset(0.72, 0.72)],
    4: [
      Offset(0.28, 0.28),
      Offset(0.72, 0.28),
      Offset(0.28, 0.72),
      Offset(0.72, 0.72),
    ],
    5: [
      Offset(0.28, 0.28),
      Offset(0.72, 0.28),
      Offset(0.5, 0.5),
      Offset(0.28, 0.72),
      Offset(0.72, 0.72),
    ],
    6: [
      Offset(0.28, 0.25),
      Offset(0.72, 0.25),
      Offset(0.28, 0.5),
      Offset(0.72, 0.5),
      Offset(0.28, 0.75),
      Offset(0.72, 0.75),
    ],
  };

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF1A1A22);
    for (final p in _map[face] ?? _map[1]!) {
      canvas.drawCircle(
        Offset(p.dx * size.width, p.dy * size.height),
        size.shortestSide * 0.09,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DicePipsPainter oldDelegate) =>
      oldDelegate.face != face;
}

class _LuckWheel extends StatelessWidget {
  const _LuckWheel({
    required this.angle,
    required this.neon,
    required this.busy,
  });
  final double angle;
  final Color neon;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Transform.rotate(
          angle: angle,
          child: CustomPaint(
            size: const Size(210, 210),
            painter: _LuckSegmentsPainter(neon: neon),
          ),
        ),
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF121212),
            border: Border.all(color: neon, width: 2),
          ),
          alignment: Alignment.center,
          child: Text(
            busy ? '…' : 'GO',
            style: TextStyle(
              color: neon,
              fontWeight: FontWeight.w900,
              fontSize: 14,
            ),
          ),
        ),
        const Positioned(
          top: 8,
          child: Icon(Icons.arrow_drop_down, color: Colors.white, size: 36),
        ),
      ],
    );
  }
}

class _LuckSegmentsPainter extends CustomPainter {
  _LuckSegmentsPainter({required this.neon});
  final Color neon;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    const n = 10;
    for (var i = 0; i < n; i++) {
      final hot = i == 0 || i == 1; // ~20%
      final paint = Paint()
        ..color = hot ? neon.withValues(alpha: 0.9) : const Color(0xFF2A2A35);
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        -math.pi / 2 + i * math.pi * 2 / n,
        math.pi * 2 / n,
        true,
        paint,
      );
    }
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.white24,
    );
  }

  @override
  bool shouldRepaint(covariant _LuckSegmentsPainter oldDelegate) => false;
}

class _SlotMachine extends StatelessWidget {
  const _SlotMachine({
    required this.faces,
    required this.spin,
    required this.neon,
    required this.busy,
  });
  final List<String> faces;
  final double spin;
  final Color neon;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'JACKPOT 777',
          style: TextStyle(
            color: neon,
            fontWeight: FontWeight.w900,
            letterSpacing: 3,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF140C08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: neon, width: 2),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0)
                  Container(
                    width: 2,
                    height: 88,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    color: neon.withValues(alpha: 0.35),
                  ),
                _Reel(
                  face: faces[i],
                  offset: busy ? math.sin((spin * 40) + i * 2) * 12 : 0,
                  neon: neon,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          busy ? 'ÇEVİRİLİYOR…' : 'BAHIS HAZIR',
          style: TextStyle(
            color: neon.withValues(alpha: 0.8),
            fontWeight: FontWeight.w800,
            fontSize: 11,
            letterSpacing: 1.4,
          ),
        ),
      ],
    );
  }
}

class _Reel extends StatelessWidget {
  const _Reel({required this.face, required this.offset, required this.neon});
  final String face;
  final double offset;
  final Color neon;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: Offset(0, offset),
      child: Container(
        width: 70,
        height: 92,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2B2118), Color(0xFF0E0A07)],
          ),
          border: Border.all(color: Colors.white24),
        ),
        alignment: Alignment.center,
        child: Text(
          face,
          style: TextStyle(
            color: neon,
            fontWeight: FontWeight.w900,
            fontSize: face.length > 1 ? 22 : 36,
          ),
        ),
      ),
    );
  }
}

class _FortuneWheel extends StatelessWidget {
  const _FortuneWheel({
    required this.turns,
    required this.neon,
    required this.busy,
    required this.spin,
  });
  final double turns;
  final Color neon;
  final bool busy;
  final double spin;

  @override
  Widget build(BuildContext context) {
    final angle = (busy ? turns + spin * 5 : turns) * math.pi * 2;
    return Stack(
      alignment: Alignment.center,
      children: [
        Transform.rotate(
          angle: angle,
          child: CustomPaint(
            size: const Size(220, 220),
            painter: _CasinoWheelPainter(neon: neon),
          ),
        ),
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF1A1208),
            border: Border.all(color: neon, width: 2),
          ),
          alignment: Alignment.center,
          child: Icon(Icons.diamond, color: neon, size: 20),
        ),
        const Positioned(
          top: 4,
          child: Icon(Icons.arrow_drop_down, color: Colors.white, size: 40),
        ),
      ],
    );
  }
}

class _CasinoWheelPainter extends CustomPainter {
  _CasinoWheelPainter({required this.neon});
  final Color neon;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    const labels = ['ALTIN', 'BOŞ', '×2', 'BOŞ', 'ALTIN', 'BOŞ', '×3', 'BOŞ'];
    for (var i = 0; i < 8; i++) {
      final gold = labels[i] == 'ALTIN' || labels[i].startsWith('×');
      final paint = Paint()
        ..color = gold
            ? (i.isEven ? neon : const Color(0xFFFFD54F))
            : (i.isEven ? const Color(0xFF1E2A30) : const Color(0xFF263238));
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        i * math.pi / 4,
        math.pi / 4,
        true,
        paint,
      );
    }
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = const Color(0xFFB8860B),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FruitMachine extends StatelessWidget {
  const _FruitMachine({
    required this.faces,
    required this.spin,
    required this.neon,
    required this.busy,
  });
  final List<String> faces;
  final double spin;
  final Color neon;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'FRUIT LINES',
          style: TextStyle(
            color: neon,
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < faces.length; i++) ...[
              if (i > 0) const SizedBox(width: 12),
              Transform.translate(
                offset: Offset(
                  0,
                  busy ? math.sin(spin * 30 + i * 1.7) * 14 : 0,
                ),
                child: Container(
                  width: 82,
                  height: 82,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1B3A24), Color(0xFF0A160E)],
                    ),
                    border: Border.all(color: neon, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: neon.withValues(alpha: 0.3),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(faces[i], style: const TextStyle(fontSize: 38)),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 14),
        Container(
          height: 3,
          width: 220,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.transparent, neon, Colors.transparent],
            ),
          ),
        ),
      ],
    );
  }
}

class _JackpotBanner extends StatelessWidget {
  const _JackpotBanner({
    required this.payout,
    required this.neon,
    required this.pulse,
  });
  final int payout;
  final Color neon;
  final double pulse;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Transform.scale(
        scale: 1 + pulse * 0.05,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: neon, width: 2),
            boxShadow: [
              BoxShadow(color: neon.withValues(alpha: 0.5), blurRadius: 16),
            ],
          ),
          child: Text(
            'KAZANDIN +$payout ALTIN',
            style: TextStyle(
              color: neon,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
        ),
      ),
    );
  }
}

class _LoseBanner extends StatelessWidget {
  const _LoseBanner({required this.pulse});
  final double pulse;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Opacity(
        opacity: 0.85 + pulse * 0.1,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: Colors.white38),
          ),
          child: const Text(
            'KAYBETTİN — TEKRAR DENE',
            style: TextStyle(
              color: Colors.white70,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
        ),
      ),
    );
  }
}

class _CoinRain extends StatelessWidget {
  const _CoinRain({required this.progress});
  final double progress;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _CoinRainPainter(progress: progress),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _CoinRainPainter extends CustomPainter {
  _CoinRainPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFFFFD54F);
    final rng = math.Random(7);
    for (var i = 0; i < 28; i++) {
      final x = rng.nextDouble() * size.width;
      final y = (rng.nextDouble() * size.height * 0.6) +
          progress * size.height * (0.4 + rng.nextDouble() * 0.6);
      final r = 3.0 + rng.nextDouble() * 5;
      canvas.drawCircle(Offset(x, y % (size.height + 20)), r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CoinRainPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _SessionStrip extends StatelessWidget {
  const _SessionStrip({
    required this.won,
    required this.lost,
    required this.net,
    required this.history,
    required this.neon,
  });

  final int won;
  final int lost;
  final int net;
  final List<_Hist> history;
  final Color neon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 2, 14, 4),
      child: Row(
        children: [
          Text(
            'W $won  L $lost',
            style: const TextStyle(
              color: Colors.white70,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'Net ${net >= 0 ? '+' : ''}$net',
            style: TextStyle(
              color: net >= 0 ? neon : const Color(0xFFFF8A80),
              fontWeight: FontWeight.w900,
              fontSize: 11,
            ),
          ),
          const Spacer(),
          for (final h in history.take(6))
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(left: 4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: h.win ? neon : Colors.white24,
              ),
            ),
        ],
      ),
    );
  }
}

class _BetRail extends StatelessWidget {
  const _BetRail({
    required this.stake,
    required this.busy,
    required this.neon,
    required this.rail,
    required this.onChip,
    required this.onPlay,
  });

  final int stake;
  final bool busy;
  final Color neon;
  final Color rail;
  final ValueChanged<int> onChip;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        border: Border(top: BorderSide(color: rail.withValues(alpha: 0.7))),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Text(
                'BAHIS',
                style: TextStyle(
                  color: Colors.white54,
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final c in ChanceGameMeta.chips)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: _Chip(
                            value: c,
                            selected: stake == c,
                            neon: neon,
                            onTap: busy ? null : () => onChip(c),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  colors: busy
                      ? [Colors.white24, Colors.white12]
                      : [neon, Color.lerp(neon, Colors.white, 0.25)!],
                ),
                boxShadow: busy
                    ? null
                    : [
                        BoxShadow(
                          color: neon.withValues(alpha: 0.45),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: busy ? null : onPlay,
                  borderRadius: BorderRadius.circular(16),
                  child: Center(
                    child: Text(
                      busy ? 'OYNANIYOR…' : 'SPIN · $stake ALTIN',
                      style: const TextStyle(
                        color: Color(0xFF111111),
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Gerçek para değil — yalnızca uygulama içi altın',
            style: TextStyle(color: Colors.white38, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.value,
    required this.selected,
    required this.neon,
    required this.onTap,
  });

  final int value;
  final bool selected;
  final Color neon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Ink(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: selected
                  ? [neon, Color.lerp(neon, Colors.black, 0.35)!]
                  : [const Color(0xFF3A2A18), const Color(0xFF1A1208)],
            ),
            border: Border.all(
              color: selected ? Colors.white : neon.withValues(alpha: 0.5),
              width: selected ? 2.5 : 1.5,
            ),
          ),
          child: Center(
            child: Text(
              '$value',
              style: TextStyle(
                color: selected ? const Color(0xFF111111) : neon,
                fontWeight: FontWeight.w900,
                fontSize: value >= 1000 ? 9 : 11,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeltDotsPainter extends CustomPainter {
  _FeltDotsPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const step = 14.0;
    for (var y = 0.0; y < size.height; y += step) {
      for (var x = 0.0; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 1.1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
