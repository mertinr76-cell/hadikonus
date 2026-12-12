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
    barrierColor: Colors.black87,
    transitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (context, anim, secondary) {
      return FadeTransition(
        opacity: anim,
        child: ChanceGameScreen(
          roomId: roomId,
          gameCode: gameCode,
          initialStake: initialStake,
        ),
      );
    },
  );
}

class ChanceGameMeta {
  const ChanceGameMeta({
    required this.code,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.accent2,
    this.asset,
    required this.icon,
  });

  final String code;
  final String title;
  final String subtitle;
  final Color accent;
  final Color accent2;
  final String? asset;
  final IconData icon;

  static const all = <ChanceGameMeta>[
    ChanceGameMeta(
      code: 'dice',
      title: 'Zar',
      subtitle: 'Zar at — yüksek gelirse kazan',
      accent: Color(0xFFFF8A65),
      accent2: Color(0xFFFFD54F),
      icon: Icons.casino,
    ),
    ChanceGameMeta(
      code: 'luck',
      title: 'Şans',
      subtitle: 'Şans çemberi — %20 kazanma',
      accent: Color(0xFF7C4DFF),
      accent2: Color(0xFFFF4081),
      asset: FallaAssets.gameSans,
      icon: Icons.auto_awesome,
    ),
    ChanceGameMeta(
      code: 'slot777',
      title: 'Slot 777',
      subtitle: 'Üç makara — jackpot 777',
      accent: Color(0xFFFFC107),
      accent2: Color(0xFFE53935),
      asset: FallaAssets.gameOkey,
      icon: Icons.view_week_rounded,
    ),
    ChanceGameMeta(
      code: 'wheel',
      title: 'Çark',
      subtitle: 'Çarkı çevir — altına denk gel',
      accent: Color(0xFF26C6DA),
      accent2: Color(0xFFFFCA28),
      asset: FallaAssets.gameLudo,
      icon: Icons.donut_large,
    ),
    ChanceGameMeta(
      code: 'fruit',
      title: 'Meyve',
      subtitle: 'Üç meyve hizala',
      accent: Color(0xFF66BB6A),
      accent2: Color(0xFFFFEE58),
      asset: FallaAssets.gameUno,
      icon: Icons.spa,
    ),
  ];

  static ChanceGameMeta of(String code) {
    return all.firstWhere(
      (g) => g.code == code,
      orElse: () => all.first,
    );
  }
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
  late int _stake = widget.initialStake;
  var _busy = false;
  GameRoundResult? _result;
  String? _error;

  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  // Visual state during / after spin
  int _diceFace = 1;
  double _wheelTurns = 0;
  List<String> _slotFaces = const ['7', '7', '7'];
  List<String> _fruitFaces = const ['🍒', '🍋', '🍉'];
  double _luckMeter = 0;

  ChanceGameMeta get _meta => ChanceGameMeta.of(widget.gameCode);

  @override
  void dispose() {
    _spin.dispose();
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _play() async {
    final repo = ref.read(gamesRepositoryProvider);
    if (repo == null || _busy) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _result = null;
    });
    _spin
      ..reset()
      ..forward();

    // Local tease animation while waiting for RPC
    final tease = Timer.periodic(const Duration(milliseconds: 80), (_) {
      if (!mounted || !_busy) {
        return;
      }
      setState(() {
        switch (widget.gameCode) {
          case 'dice':
            _diceFace = 1 + math.Random().nextInt(6);
          case 'luck':
            _luckMeter = math.Random().nextDouble();
          case 'slot777':
            _slotFaces = List.generate(
              3,
              (_) => const ['7', 'X', 'A', '9', 'B'][math.Random().nextInt(5)],
            );
          case 'wheel':
            _wheelTurns += 0.17;
          case 'fruit':
            const pool = ['🍒', '🍋', '🍉', '🍇', '🍊'];
            _fruitFaces = List.generate(
              3,
              (_) => pool[math.Random().nextInt(pool.length)],
            );
        }
      });
    });

    try {
      final result = await repo.play(
        roomId: widget.roomId,
        gameCode: widget.gameCode,
        stake: _stake,
      );
      ref.invalidate(myWalletProvider);
      tease.cancel();
      if (!mounted) {
        return;
      }
      await _spin.forward(from: _spin.value);
      _applyResult(result);
      setState(() {
        _result = result;
        _busy = false;
      });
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

  void _applyResult(GameRoundResult result) {
    switch (widget.gameCode) {
      case 'dice':
        _diceFace = (result.roll ?? 1).clamp(1, 6);
      case 'luck':
        _luckMeter = ((result.score ?? 0) / 100).clamp(0.0, 1.0);
      case 'slot777':
        final s = (result.symbol ?? 'XXX').padRight(3, 'X');
        if (s == '777') {
          _slotFaces = const ['7', '7', '7'];
        } else {
          _slotFaces = [
            s.substring(0, 1),
            s.length > 1 ? s.substring(1, 2) : 'X',
            s.length > 2 ? s.substring(2, 3) : 'X',
          ];
        }
      case 'wheel':
        _wheelTurns = (result.win == true ? 6.12 : 5.37);
      case 'fruit':
        final sym = result.symbol ?? '';
        if (result.win == true) {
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

  @override
  Widget build(BuildContext context) {
    final meta = _meta;
    final win = _result?.win == true || (_result?.payout ?? 0) > 0;

    return Material(
      color: Colors.transparent,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420, maxHeight: 720),
            child: Container(
              margin: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    const Color(0xFF14121C),
                    meta.accent.withValues(alpha: 0.35),
                    const Color(0xFF0B0A10),
                  ],
                ),
                border: Border.all(
                  color: meta.accent.withValues(alpha: 0.55),
                  width: 1.4,
                ),
                boxShadow: [
                  BoxShadow(
                    color: meta.accent.withValues(alpha: 0.35),
                    blurRadius: 28,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close, color: Colors.white70),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                meta.title,
                                style: TextStyle(
                                  color: meta.accent2,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 20,
                                  letterSpacing: 0.4,
                                ),
                              ),
                              Text(
                                meta.subtitle,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white60,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                      child: AnimatedBuilder(
                        animation: Listenable.merge([_spin, _pulse]),
                        builder: (context, _) {
                          return _GameStage(
                            code: widget.gameCode,
                            meta: meta,
                            spin: _spin.value,
                            pulse: _pulse.value,
                            diceFace: _diceFace,
                            wheelTurns: _wheelTurns,
                            slotFaces: _slotFaces,
                            fruitFaces: _fruitFaces,
                            luckMeter: _luckMeter,
                            celebrating: win && !_busy,
                          );
                        },
                      ),
                    ),
                  ),
                  if (_result != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: _ResultBanner(result: _result!, accent: meta.accent),
                    ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Color(0xFFFF8A80)),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Bahis',
                              style: TextStyle(
                                color: Colors.white70,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Expanded(
                              child: Slider(
                                value: _stake.toDouble(),
                                min: 1,
                                max: 100,
                                divisions: 99,
                                activeColor: meta.accent,
                                label: '$_stake',
                                onChanged: _busy
                                    ? null
                                    : (v) => setState(() => _stake = v.round()),
                              ),
                            ),
                            Text(
                              '$_stake',
                              style: TextStyle(
                                color: meta.accent2,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        FilledButton(
                          onPressed: _busy ? null : () => unawaited(_play()),
                          style: FilledButton.styleFrom(
                            backgroundColor: meta.accent,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Text(
                            _busy ? 'Oynanıyor…' : 'Oyna',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                            ),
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

class _ResultBanner extends StatelessWidget {
  const _ResultBanner({required this.result, required this.accent});

  final GameRoundResult result;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final win = result.payout > 0;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: win
            ? accent.withValues(alpha: 0.22)
            : Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: win ? accent : Colors.white24,
        ),
      ),
      child: Text(
        win
            ? 'Kazandın! +${result.payout} altın'
            : 'Bu tur kaybettin — tekrar dene',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: win ? accent : Colors.white70,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _GameStage extends StatelessWidget {
  const _GameStage({
    required this.code,
    required this.meta,
    required this.spin,
    required this.pulse,
    required this.diceFace,
    required this.wheelTurns,
    required this.slotFaces,
    required this.fruitFaces,
    required this.luckMeter,
    required this.celebrating,
  });

  final String code;
  final ChanceGameMeta meta;
  final double spin;
  final double pulse;
  final int diceFace;
  final double wheelTurns;
  final List<String> slotFaces;
  final List<String> fruitFaces;
  final double luckMeter;
  final bool celebrating;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: Colors.black.withValues(alpha: 0.35),
        border: Border.all(color: Colors.white12),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (meta.asset != null)
            Opacity(
              opacity: code == 'wheel' || code == 'slot777' ? 0.14 : 0.22,
              child: Image.asset(
                meta.asset!,
                fit: BoxFit.cover,
                alignment: Alignment.center,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          Center(
            child: switch (code) {
              'dice' => _DiceStage(
                  face: diceFace,
                  spin: spin,
                  pulse: pulse,
                  accent: meta.accent,
                ),
              'luck' => _LuckStage(
                  meter: luckMeter,
                  pulse: pulse,
                  accent: meta.accent,
                  accent2: meta.accent2,
                ),
              'slot777' => _SlotStage(
                  faces: slotFaces,
                  spin: spin,
                  accent: meta.accent,
                ),
              'wheel' => _WheelStage(
                  turns: wheelTurns + spin * 4,
                  accent: meta.accent,
                  accent2: meta.accent2,
                  celebrating: celebrating,
                ),
              'fruit' => _FruitStage(
                  faces: fruitFaces,
                  spin: spin,
                  accent: meta.accent,
                ),
              _ => Icon(meta.icon, size: 72, color: meta.accent),
            },
          ),
          if (celebrating)
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      meta.accent2.withValues(alpha: 0.28 * pulse),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DiceStage extends StatelessWidget {
  const _DiceStage({
    required this.face,
    required this.spin,
    required this.pulse,
    required this.accent,
  });

  final int face;
  final double spin;
  final double pulse;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final angle = spin < 1 ? spin * math.pi * 6 : 0.0;
    final scale = 1 + (spin < 1 ? math.sin(spin * math.pi) * 0.18 : 0.04 * pulse);
    return Transform.rotate(
      angle: angle,
      child: Transform.scale(
        scale: scale,
        child: Container(
          width: 132,
          height: 132,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              colors: [Colors.white, accent.withValues(alpha: 0.85)],
            ),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.45),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            '$face',
            style: const TextStyle(
              fontSize: 64,
              fontWeight: FontWeight.w900,
              color: Color(0xFF1A1A22),
            ),
          ),
        ),
      ),
    );
  }
}

class _LuckStage extends StatelessWidget {
  const _LuckStage({
    required this.meter,
    required this.pulse,
    required this.accent,
    required this.accent2,
  });

  final double meter;
  final double pulse;
  final Color accent;
  final Color accent2;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 180,
      height: 180,
      child: CustomPaint(
        painter: _LuckRingPainter(
          progress: meter,
          accent: accent,
          accent2: accent2,
          glow: pulse,
        ),
        child: Center(
          child: Text(
            '${(meter * 100).round()}',
            style: TextStyle(
              color: accent2,
              fontSize: 42,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }
}

class _LuckRingPainter extends CustomPainter {
  _LuckRingPainter({
    required this.progress,
    required this.accent,
    required this.accent2,
    required this.glow,
  });

  final double progress;
  final Color accent;
  final Color accent2;
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 10;
    final bg = Paint()
      ..color = Colors.white12
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14;
    canvas.drawCircle(c, r, bg);
    final fg = Paint()
      ..shader = SweepGradient(
        colors: [accent, accent2, accent],
      ).createShader(Rect.fromCircle(center: c, radius: r))
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 14;
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      progress * math.pi * 2,
      false,
      fg,
    );
    final glowPaint = Paint()
      ..color = accent2.withValues(alpha: 0.15 + 0.2 * glow)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16);
    canvas.drawCircle(c, r * progress.clamp(0.2, 1.0), glowPaint);
  }

  @override
  bool shouldRepaint(covariant _LuckRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.glow != glow;
}

class _SlotStage extends StatelessWidget {
  const _SlotStage({
    required this.faces,
    required this.spin,
    required this.accent,
  });

  final List<String> faces;
  final double spin;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Transform.translate(
            offset: Offset(0, math.sin((spin * 18) + i) * (spin < 1 ? 10 : 0)),
            child: Container(
              width: 72,
              height: 96,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF2A2A35), Color(0xFF121218)],
                ),
                border: Border.all(color: accent, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.35),
                    blurRadius: 12,
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(
                faces[i],
                style: TextStyle(
                  color: accent,
                  fontSize: 40,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _WheelStage extends StatelessWidget {
  const _WheelStage({
    required this.turns,
    required this.accent,
    required this.accent2,
    required this.celebrating,
  });

  final double turns;
  final Color accent;
  final Color accent2;
  final bool celebrating;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 210,
      height: 210,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.rotate(
            angle: turns * math.pi * 2,
            child: CustomPaint(
              size: const Size(210, 210),
              painter: _WheelPainter(accent: accent, accent2: accent2),
            ),
          ),
          const Icon(Icons.arrow_drop_down, color: Colors.white, size: 42),
          if (celebrating)
            Text(
              'ALTIN',
              style: TextStyle(
                color: accent2,
                fontWeight: FontWeight.w900,
                fontSize: 18,
                shadows: const [Shadow(color: Colors.black54, blurRadius: 6)],
              ),
            ),
        ],
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  _WheelPainter({required this.accent, required this.accent2});

  final Color accent;
  final Color accent2;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    const n = 8;
    for (var i = 0; i < n; i++) {
      final paint = Paint()
        ..color = i.isEven ? accent : accent2.withValues(alpha: 0.85);
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        i * math.pi * 2 / n,
        math.pi * 2 / n,
        true,
        paint,
      );
    }
    canvas.drawCircle(c, r * 0.22, Paint()..color = const Color(0xFF1A1A22));
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = Colors.white24
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(covariant _WheelPainter oldDelegate) => false;
}

class _FruitStage extends StatelessWidget {
  const _FruitStage({
    required this.faces,
    required this.spin,
    required this.accent,
  });

  final List<String> faces;
  final double spin;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < faces.length; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          Transform.scale(
            scale: 1 + (spin < 1 ? math.sin(spin * math.pi * 4 + i) * 0.12 : 0),
            child: Container(
              width: 78,
              height: 78,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF1E2A1E),
                border: Border.all(color: accent, width: 2.5),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.35),
                    blurRadius: 14,
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(faces[i], style: const TextStyle(fontSize: 36)),
            ),
          ),
        ],
      ],
    );
  }
}
