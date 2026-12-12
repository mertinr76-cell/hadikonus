import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/features/games/data/games_repository.dart';
import 'package:hadikonus/features/profile/data/profile_repository.dart';
import 'package:hadikonus/features/rooms/data/rooms_repository.dart';

/// Falla tarzı: oda üstte kalır, altta casino paneli.
class RoomCasinoPanel extends ConsumerStatefulWidget {
  const RoomCasinoPanel({
    super.key,
    required this.roomId,
    required this.onClose,
  });

  final String roomId;
  final VoidCallback onClose;

  @override
  ConsumerState<RoomCasinoPanel> createState() => _RoomCasinoPanelState();
}

class _CasinoTab {
  const _CasinoTab({
    required this.code,
    required this.label,
    required this.color,
  });
  final String code;
  final String label;
  final Color color;
}

const _tabs = <_CasinoTab>[
  _CasinoTab(code: 'plane', label: 'Uçak Oyunu', color: Color(0xFF29B6F6)),
  _CasinoTab(code: 'olympus', label: 'Olympus', color: Color(0xFFFFD54F)),
  _CasinoTab(code: 'sweet', label: 'Sweet', color: Color(0xFFFF4081)),
  _CasinoTab(code: 'fruit', label: 'Fruit Game', color: Color(0xFF7C4DFF)),
  _CasinoTab(code: 'jackpot', label: 'JACKPOT', color: Color(0xFFFF6D00)),
  _CasinoTab(code: 'sphinx', label: 'SPHINX', color: Color(0xFFFFC107)),
  _CasinoTab(code: 'greedy', label: 'Greedy Baby', color: Color(0xFFFF80AB)),
  _CasinoTab(code: 'lucky777', label: 'Lucky 777', color: Color(0xFF00C853)),
];

class _RoomCasinoPanelState extends ConsumerState<RoomCasinoPanel> {
  var _tab = 0;

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    return Material(
      color: Colors.transparent,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          height: height * 0.62,
          decoration: const BoxDecoration(
            color: Color(0xFF121018),
            borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
            boxShadow: [
              BoxShadow(
                color: Colors.black54,
                blurRadius: 24,
                offset: Offset(0, -4),
              ),
            ],
          ),
          child: Column(
            children: [
              const SizedBox(height: 8),
              SizedBox(
                height: 64,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  scrollDirection: Axis.horizontal,
                  itemCount: _tabs.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final t = _tabs[i];
                    final selected = _tab == i;
                    return GestureDetector(
                      onTap: () => setState(() => _tab = i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 78,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              t.color.withValues(alpha: selected ? 0.95 : 0.45),
                              Color.lerp(t.color, Colors.black, 0.55)!,
                            ],
                          ),
                          border: Border.all(
                            color: selected
                                ? const Color(0xFF69F0AE)
                                : Colors.white24,
                            width: selected ? 2.5 : 1,
                          ),
                        ),
                        padding: const EdgeInsets.all(6),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _iconFor(t.code),
                              color: Colors.white,
                              size: 22,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              t.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: selected
                                    ? FontWeight.w900
                                    : FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              Expanded(
                child: switch (_tabs[_tab].code) {
                  'plane' => _PlaneCrashGame(
                      roomId: widget.roomId,
                      onClose: widget.onClose,
                    ),
                  'olympus' => _ClusterSlotGame(
                      roomId: widget.roomId,
                      code: 'olympus',
                      title: 'GATES OF OLYMPUS',
                      accent: const Color(0xFFFFD54F),
                      pool: const [
                        '⚡',
                        '👑',
                        '💍',
                        '🏺',
                        '🟣',
                        '🔵',
                        '🟢',
                        '🔴',
                        '🟡',
                      ],
                      onClose: widget.onClose,
                    ),
                  'sweet' => _ClusterSlotGame(
                      roomId: widget.roomId,
                      code: 'sweet',
                      title: 'SWEET BONANZA',
                      accent: const Color(0xFFFF4081),
                      pool: const [
                        '🍬',
                        '🍭',
                        '🍉',
                        '🍇',
                        '🍎',
                        '🍌',
                        '🔔',
                        '💜',
                        '❤️',
                      ],
                      onClose: widget.onClose,
                    ),
                  'fruit' => _FruitBoardGame(
                      roomId: widget.roomId,
                      onClose: widget.onClose,
                    ),
                  'jackpot' => _SlotCabinetGame(
                      roomId: widget.roomId,
                      code: 'jackpot',
                      title: 'JACKPOT',
                      accent: const Color(0xFFFF6D00),
                      onClose: widget.onClose,
                    ),
                  'sphinx' => _SlotCabinetGame(
                      roomId: widget.roomId,
                      code: 'sphinx',
                      title: 'RIDDLE OF THE SPHINX',
                      accent: const Color(0xFFFFC107),
                      egyptian: true,
                      onClose: widget.onClose,
                    ),
                  'greedy' => _GreedyWheelGame(
                      roomId: widget.roomId,
                      onClose: widget.onClose,
                    ),
                  _ => _Lucky777Game(
                      roomId: widget.roomId,
                      onClose: widget.onClose,
                    ),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _iconFor(String code) => switch (code) {
        'plane' => Icons.flight_takeoff,
        'olympus' => Icons.bolt,
        'sweet' => Icons.icecream,
        'fruit' => Icons.spa,
        'jackpot' => Icons.emoji_events,
        'sphinx' => Icons.temple_buddhist,
        'greedy' => Icons.child_care,
        _ => Icons.casino,
      };
}

// ─── shared helpers ───────────────────────────────────────────────

String _fmt(int n) {
  if (n >= 1000000) {
    final v = n / 1000000;
    return v == v.roundToDouble() ? '${v.round()}M' : '${v.toStringAsFixed(1)}M';
  }
  if (n >= 1000) {
    final v = n / 1000;
    return v == v.roundToDouble() ? '${v.round()}K' : '${v.toStringAsFixed(1)}K';
  }
  return '$n';
}

Future<GameRoundResult?> _play(
  WidgetRef ref, {
  required String roomId,
  required String code,
  required int stake,
  String? target,
}) async {
  final repo = ref.read(gamesRepositoryProvider);
  if (repo == null) {
    return null;
  }
  final result = await repo.play(
    roomId: roomId,
    gameCode: code,
    stake: stake,
    target: target,
  );
  ref.invalidate(myWalletProvider);
  return result;
}

class _PanelChrome extends StatelessWidget {
  const _PanelChrome({
    required this.title,
    required this.accent,
    required this.onClose,
    required this.child,
    this.todayWon = 0,
  });

  final String title;
  final Color accent;
  final VoidCallback onClose;
  final Widget child;
  final int todayWon;

  @override
  Widget build(BuildContext context) {
    final coins = ProviderScope.containerOf(context)
        .read(myWalletProvider)
        .asData
        ?.value
        ?.coins;
    // Can't use ref here easily in Stateless without Consumer - wrap body
    return Consumer(
      builder: (context, ref, _) {
        final bal = ref.watch(myWalletProvider).asData?.value?.coins ?? coins;
        return Container(
          margin: const EdgeInsets.fromLTRB(8, 4, 8, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                accent.withValues(alpha: 0.35),
                const Color(0xFF1A1024),
                const Color(0xFF0E0A14),
              ],
            ),
            border: Border.all(color: accent.withValues(alpha: 0.7), width: 1.5),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 6, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          color: accent,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    _Pill(
                      icon: Icons.monetization_on,
                      text: bal == null ? '…' : _fmt(bal),
                      color: const Color(0xFFFFD54F),
                    ),
                    const SizedBox(width: 6),
                    _Pill(
                      text: 'Bugün ${_fmt(todayWon)}',
                      color: Colors.white70,
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: onClose,
                      icon: const Icon(Icons.close, color: Colors.white70, size: 20),
                    ),
                  ],
                ),
              ),
              Expanded(child: child),
            ],
          ),
        );
      },
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.color, this.icon});
  final String text;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black45,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 3),
          ],
          Text(
            text,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Fruit Game (bahis tahtası) ───────────────────────────────────

class _FruitItem {
  const _FruitItem(this.id, this.emoji, this.mult);
  final String id;
  final String emoji;
  final int mult;
}

const _fruits = <_FruitItem>[
  _FruitItem('lemon', '🍋', 5),
  _FruitItem('apple', '🍎', 5),
  _FruitItem('orange', '🍊', 5),
  _FruitItem('watermelon', '🍉', 40),
  _FruitItem('pear', '🍐', 5),
  _FruitItem('strawberry', '🍓', 25),
  _FruitItem('kiwi', '🥝', 15),
  _FruitItem('grapes', '🍇', 10),
];

const _fruitChips = <int>[100, 10000, 100000, 1000000, 2000000];

class _FruitBoardGame extends ConsumerStatefulWidget {
  const _FruitBoardGame({required this.roomId, required this.onClose});
  final String roomId;
  final VoidCallback onClose;

  @override
  ConsumerState<_FruitBoardGame> createState() => _FruitBoardGameState();
}

class _FruitBoardGameState extends ConsumerState<_FruitBoardGame> {
  var _chip = 100;
  var _busy = false;
  var _round = 1450;
  var _today = 0;
  String? _highlight;
  String? _status;
  final _history = <String>[];
  final _bets = <String, int>{};

  Future<void> _placeOn(String fruitId) async {
    if (_busy) {
      return;
    }
    final bal = ref.read(myWalletProvider).asData?.value?.coins ?? 0;
    if (bal < _chip) {
      setState(() => _status = 'Yetersiz altın');
      return;
    }
    setState(() {
      _busy = true;
      _status = 'Tur sonuçlanıyor…';
      _bets[fruitId] = (_bets[fruitId] ?? 0) + _chip;
      _highlight = fruitId;
    });
    try {
      final result = await _play(
        ref,
        roomId: widget.roomId,
        code: 'fruit',
        stake: _chip,
        target: fruitId,
      );
      if (!mounted || result == null) {
        return;
      }
      final winner = result.winner ?? fruitId;
      setState(() {
        _round += 1;
        _highlight = winner;
        _history.insert(0, winner);
        if (_history.length > 12) {
          _history.removeLast();
        }
        if (result.payout > 0) {
          _today += result.payout;
          _status = 'Kazandın +${_fmt(result.payout)}';
        } else {
          _status = 'Sonuç: ${_emoji(winner)} — kaybettin';
        }
        _bets.clear();
        _busy = false;
      });
    } on Object catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _busy = false;
        _status = friendlyRoomError(e);
      });
    }
  }

  String _emoji(String id) =>
      _fruits.firstWhere((f) => f.id == id, orElse: () => _fruits.first).emoji;

  @override
  Widget build(BuildContext context) {
    return _PanelChrome(
      title: 'Fruit Game',
      accent: const Color(0xFFE040FB),
      onClose: widget.onClose,
      todayWon: _today,
      child: Column(
        children: [
          Text(
            'Tur$_round${_status != null ? ' · $_status' : ''}',
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 4),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final cellH = (constraints.maxHeight - 12) / 3;
                  final cellW = (constraints.maxWidth - 12) / 3;
                  Widget cell(int i) {
                    if (i == 4) {
                      return Container(
                        width: cellW,
                        height: cellH,
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white24),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _busy ? '…' : '${_round % 100}'.padLeft(2, '0'),
                          style: const TextStyle(
                            color: Color(0xFFFF5252),
                            fontWeight: FontWeight.w900,
                            fontSize: 26,
                          ),
                        ),
                      );
                    }
                    final fi = i > 4 ? i - 1 : i;
                    final f = _fruits[fi];
                    final selected = _highlight == f.id;
                    final bet = _bets[f.id] ?? 0;
                    return SizedBox(
                      width: cellW,
                      height: cellH,
                      child: InkWell(
                        onTap: _busy ? null : () => unawaited(_placeOn(f.id)),
                        borderRadius: BorderRadius.circular(10),
                        child: Ink(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            gradient: const LinearGradient(
                              colors: [Color(0xFF3A1A5C), Color(0xFF1A0A2E)],
                            ),
                            border: Border.all(
                              color: selected
                                  ? const Color(0xFF69F0AE)
                                  : const Color(0xFFFFD54F)
                                      .withValues(alpha: 0.5),
                              width: selected ? 2.5 : 1,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(f.emoji, style: const TextStyle(fontSize: 22)),
                              Text(
                                '${f.mult} kat',
                                style: const TextStyle(
                                  color: Color(0xFFFFD54F),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 10,
                                ),
                              ),
                              if (bet > 0)
                                Text(
                                  _fmt(bet),
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 9,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }

                  return Column(
                    children: [
                      for (var row = 0; row < 3; row++) ...[
                        if (row > 0) const SizedBox(height: 6),
                        Expanded(
                          child: Row(
                            children: [
                              for (var col = 0; col < 3; col++) ...[
                                if (col > 0) const SizedBox(width: 6),
                                Expanded(child: cell(row * 3 + col)),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
          const Text(
            'Bahis miktarını seç → meyve seç',
            style: TextStyle(color: Colors.white54, fontSize: 11),
          ),
          const SizedBox(height: 4),
          _ChipRow(
            chips: _fruitChips,
            selected: _chip,
            onPick: (v) => setState(() => _chip = v),
            enabled: !_busy,
          ),
          _HistoryRow(
            label: 'Geçmiş',
            items: [for (final id in _history) _emoji(id)],
          ),
        ],
      ),
    );
  }
}

// ─── Greedy Baby wheel ────────────────────────────────────────────

class _FoodItem {
  const _FoodItem(this.id, this.emoji, this.mult);
  final String id;
  final String emoji;
  final int mult;
}

const _foods = <_FoodItem>[
  _FoodItem('chicken', '🍗', 45),
  _FoodItem('tomato', '🍅', 5),
  _FoodItem('fish', '🐟', 20),
  _FoodItem('pepper', '🫑', 5),
  _FoodItem('bone', '🦴', 15),
  _FoodItem('carrot', '🥕', 5),
  _FoodItem('shrimp', '🦐', 10),
  _FoodItem('corn', '🌽', 5),
];

const _greedyChips = <int>[100, 1000, 10000, 100000, 1000000];

class _GreedyWheelGame extends ConsumerStatefulWidget {
  const _GreedyWheelGame({required this.roomId, required this.onClose});
  final String roomId;
  final VoidCallback onClose;

  @override
  ConsumerState<_GreedyWheelGame> createState() => _GreedyWheelGameState();
}

class _GreedyWheelGameState extends ConsumerState<_GreedyWheelGame>
    with SingleTickerProviderStateMixin {
  var _chip = 100;
  var _busy = false;
  var _today = 0;
  var _seconds = 18;
  String? _winner;
  String? _status;
  final _history = <String>[];
  Timer? _tick;
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _busy) {
        return;
      }
      setState(() {
        _seconds = _seconds <= 1 ? 18 : _seconds - 1;
      });
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _spin.dispose();
    super.dispose();
  }

  Future<void> _bet(String foodId) async {
    if (_busy) {
      return;
    }
    setState(() {
      _busy = true;
      _status = 'Çark dönüyor…';
    });
    unawaited(_spin.forward(from: 0));
    try {
      final result = await _play(
        ref,
        roomId: widget.roomId,
        code: 'greedy',
        stake: _chip,
        target: foodId,
      );
      if (!mounted || result == null) {
        return;
      }
      final w = result.winner ?? foodId;
      setState(() {
        _winner = w;
        _history.insert(0, w);
        if (_history.length > 10) {
          _history.removeLast();
        }
        if (result.payout > 0) {
          _today += result.payout;
          _status = 'Kazandın +${_fmt(result.payout)}';
        } else {
          _status = 'Sonuç ${_foodEmoji(w)}';
        }
        _busy = false;
        _seconds = 18;
      });
    } on Object catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _busy = false;
        _status = friendlyRoomError(e);
      });
    }
  }

  String _foodEmoji(String id) =>
      _foods.firstWhere((f) => f.id == id, orElse: () => _foods.first).emoji;

  @override
  Widget build(BuildContext context) {
    return _PanelChrome(
      title: 'Greedy Baby',
      accent: const Color(0xFFFF80AB),
      onClose: widget.onClose,
      todayWon: _today,
      child: Column(
        children: [
          Text(
            _status ?? 'Bahis miktarını seç → Yemek seç',
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
          Expanded(
            child: AnimatedBuilder(
              animation: _spin,
              builder: (context, _) {
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    Transform.rotate(
                      angle: _spin.value * math.pi * 6,
                      child: SizedBox(
                        width: 220,
                        height: 220,
                        child: Stack(
                          children: [
                            for (var i = 0; i < _foods.length; i++)
                              _wheelFood(i),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFFFF3E0),
                        border: Border.all(
                          color: const Color(0xFFFF80AB),
                          width: 3,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('👶', style: TextStyle(fontSize: 28)),
                          Text(
                            '$_seconds S',
                            style: const TextStyle(
                              color: Color(0xFFE91E63),
                              fontWeight: FontWeight.w900,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          if (_winner != null)
            Text(
              'Kazanan: ${_foodEmoji(_winner!)}',
              style: const TextStyle(
                color: Color(0xFFFFD54F),
                fontWeight: FontWeight.w800,
              ),
            ),
          _ChipRow(
            chips: _greedyChips,
            selected: _chip,
            onPick: (v) => setState(() => _chip = v),
            enabled: !_busy,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                for (final f in _foods)
                  ActionChip(
                    avatar: Text(f.emoji),
                    label: Text('×${f.mult}'),
                    onPressed: _busy ? null : () => unawaited(_bet(f.id)),
                  ),
              ],
            ),
          ),
          _HistoryRow(
            label: 'Sonuç',
            items: [for (final id in _history) _foodEmoji(id)],
          ),
        ],
      ),
    );
  }

  Widget _wheelFood(int i) {
    final f = _foods[i];
    final ang = -math.pi / 2 + i * (math.pi * 2 / _foods.length);
    return Align(
      alignment: Alignment(math.cos(ang) * 0.78, math.sin(ang) * 0.78),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(f.emoji, style: const TextStyle(fontSize: 22)),
          Text(
            '×${f.mult}',
            style: const TextStyle(
              color: Color(0xFFFFD54F),
              fontSize: 9,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Slot cabinets (Jackpot / Sphinx) ─────────────────────────────

class _SlotCabinetGame extends ConsumerStatefulWidget {
  const _SlotCabinetGame({
    required this.roomId,
    required this.code,
    required this.title,
    required this.accent,
    required this.onClose,
    this.egyptian = false,
  });

  final String roomId;
  final String code;
  final String title;
  final Color accent;
  final VoidCallback onClose;
  final bool egyptian;

  @override
  ConsumerState<_SlotCabinetGame> createState() => _SlotCabinetGameState();
}

class _SlotCabinetGameState extends ConsumerState<_SlotCabinetGame> {
  var _cost = 50;
  var _lines = 9;
  var _busy = false;
  var _today = 0;
  var _lastWin = 0;
  List<String> _reels = const ['10', 'J', 'K', 'A', 'WILD'];
  static const _pool = ['10', 'J', 'Q', 'K', 'A', 'WILD', 'SCATTER', '7'];

  Future<void> _spin() async {
    if (_busy) {
      return;
    }
    final stake = _cost * (_lines ~/ 3).clamp(1, 9);
    setState(() => _busy = true);
    final tease = Timer.periodic(const Duration(milliseconds: 60), (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _reels = List.generate(
          5,
          (_) => _pool[math.Random().nextInt(_pool.length)],
        );
      });
    });
    try {
      final result = await _play(
        ref,
        roomId: widget.roomId,
        code: widget.code,
        stake: stake,
      );
      tease.cancel();
      if (!mounted) {
        return;
      }
      setState(() {
        _busy = false;
        _lastWin = result?.payout ?? 0;
        if (_lastWin > 0) {
          _today += _lastWin;
          _reels = List.filled(5, result?.symbol ?? 'WILD');
        } else {
          _reels = List.generate(
            5,
            (_) => _pool[math.Random().nextInt(_pool.length)],
          );
        }
      });
    } on Object catch (e) {
      tease.cancel();
      if (!mounted) {
        return;
      }
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyRoomError(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bg = widget.egyptian
        ? const [Color(0xFF5D4037), Color(0xFF3E2723), Color(0xFF1A1208)]
        : [const Color(0xFF3E1A00), const Color(0xFF1A0A00), const Color(0xFF0A0500)];
    return _PanelChrome(
      title: widget.title,
      accent: widget.accent,
      onClose: widget.onClose,
      todayWon: _today,
      child: Container(
        margin: const EdgeInsets.fromLTRB(8, 0, 8, 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: bg,
          ),
        ),
        child: Column(
          children: [
            const SizedBox(height: 6),
            Text(
              'JACKPOT',
              style: TextStyle(
                color: widget.accent,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: widget.accent, width: 2),
                  ),
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    children: [
                      for (var i = 0; i < 5; i++) ...[
                        if (i > 0) const SizedBox(width: 4),
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFF1A120C),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: Colors.white24),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              _reels[i],
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: widget.accent,
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (_lastWin > 0)
              Text(
                'KAZAN +${_fmt(_lastWin)}',
                style: TextStyle(
                  color: widget.accent,
                  fontWeight: FontWeight.w900,
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 2, 8, 8),
              child: Row(
                children: [
                  _MiniStat(label: 'COST', value: '$_cost'),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: _busy
                        ? null
                        : () => setState(
                              () => _cost = (_cost - 10).clamp(10, 500),
                            ),
                    icon: const Icon(
                      Icons.remove_circle,
                      color: Colors.white70,
                      size: 22,
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: _busy
                        ? null
                        : () => setState(
                              () => _cost = (_cost + 10).clamp(10, 500),
                            ),
                    icon: const Icon(
                      Icons.add_circle,
                      color: Colors.white70,
                      size: 22,
                    ),
                  ),
                  _MiniStat(label: 'LINES', value: '$_lines'),
                  const Spacer(),
                  FilledButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() {
                              _cost = 500;
                              _lines = 9;
                            }),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF7C4DFF),
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    child: const Text('MAX', style: TextStyle(fontSize: 12)),
                  ),
                  const SizedBox(width: 6),
                  FilledButton(
                    onPressed: _busy ? null : () => unawaited(_spin()),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF40C4FF),
                      foregroundColor: Colors.black,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                    ),
                    child: Text(
                      _busy ? '…' : 'SPIN',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 9)),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

// ─── Lucky 777 ────────────────────────────────────────────────────

class _Lucky777Game extends ConsumerStatefulWidget {
  const _Lucky777Game({required this.roomId, required this.onClose});
  final String roomId;
  final VoidCallback onClose;

  @override
  ConsumerState<_Lucky777Game> createState() => _Lucky777GameState();
}

class _Lucky777GameState extends ConsumerState<_Lucky777Game> {
  var _bet = 100;
  var _busy = false;
  var _today = 0;
  var _win = 0;
  List<List<String>> _grid = const [
    ['🔔', '🔔', '🔔'],
    ['7', '7', '7'],
    ['🍇', '🍇', '🍇'],
  ];
  static const _pool = ['7', '🔔', '🍇', '⭐', 'BAR', '💎'];

  Future<void> _spin() async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    final tease = Timer.periodic(const Duration(milliseconds: 55), (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _grid = List.generate(
          3,
          (_) => List.generate(
            3,
            (_) => _pool[math.Random().nextInt(_pool.length)],
          ),
        );
      });
    });
    try {
      final result = await _play(
        ref,
        roomId: widget.roomId,
        code: 'lucky777',
        stake: _bet,
      );
      tease.cancel();
      if (!mounted) {
        return;
      }
      setState(() {
        _busy = false;
        _win = result?.payout ?? 0;
        if (_win > 0) {
          _today += _win;
          _grid = const [
            ['7', '7', '7'],
            ['7', '7', '7'],
            ['7', '7', '7'],
          ];
        }
      });
    } on Object catch (e) {
      tease.cancel();
      if (!mounted) {
        return;
      }
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(friendlyRoomError(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return _PanelChrome(
      title: 'Lucky 777',
      accent: const Color(0xFFFFD600),
      onClose: widget.onClose,
      todayWon: _today,
      child: Column(
        children: [
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFF6F00), width: 3),
              ),
              child: Column(
                children: [
                  for (var r = 0; r < 3; r++) ...[
                    if (r > 0) const SizedBox(height: 6),
                    Expanded(
                      child: Row(
                        children: [
                          for (var c = 0; c < 3; c++) ...[
                            if (c > 0) const SizedBox(width: 6),
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFECB3),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: const Color(0xFFFF8F00),
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  _grid[r][c],
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFFD50000),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                _StatBox(label: 'Bahis', value: _fmt(_bet)),
                const SizedBox(width: 6),
                _StatBox(label: 'Bugün', value: _fmt(_today)),
                const SizedBox(width: 6),
                _StatBox(label: 'Kazan', value: _fmt(_win)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: Row(
              children: [
                _SquareBtn(
                  label: 'BET -',
                  onTap: _busy
                      ? null
                      : () => setState(
                            () => _bet = (_bet - 100).clamp(100, 100000),
                          ),
                ),
                const SizedBox(width: 6),
                _SquareBtn(
                  label: 'BET +',
                  onTap: _busy
                      ? null
                      : () => setState(
                            () => _bet = (_bet + 100).clamp(100, 100000),
                          ),
                ),
                const SizedBox(width: 6),
                _SquareBtn(label: 'AUTO', onTap: _busy ? null : () => unawaited(_spin())),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: _busy ? null : () => unawaited(_spin()),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFFF6D00),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(
                      _busy ? '…' : 'SPIN',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black87,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Column(
          children: [
            Text(
              label.toUpperCase(),
              style: const TextStyle(color: Colors.white54, fontSize: 9),
            ),
            Text(
              value,
              style: const TextStyle(
                color: Color(0xFFFFD54F),
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SquareBtn extends StatelessWidget {
  const _SquareBtn({required this.label, required this.onTap});
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF80D8FF),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.black87,
              fontWeight: FontWeight.w900,
              fontSize: 11,
            ),
          ),
        ),
      ),
    );
  }
}

class _ChipRow extends StatelessWidget {
  const _ChipRow({
    required this.chips,
    required this.selected,
    required this.onPick,
    required this.enabled,
  });

  final List<int> chips;
  final int selected;
  final ValueChanged<int> onPick;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
      child: Row(
        children: [
          for (final c in chips)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Material(
                  color: selected == c
                      ? const Color(0xFF2979FF)
                      : const Color(0xFF1E88E5).withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    onTap: enabled ? () => onPick(c) : null,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        _fmt(c),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.label, required this.items});
  final String label;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      margin: const EdgeInsets.fromLTRB(8, 2, 8, 6),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.black45,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white54,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final e in items)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Center(
                      child: Text(e, style: const TextStyle(fontSize: 16)),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Uçak Oyunu (Aviator crash) ───────────────────────────────────

const _planeChips = <int>[10, 100, 1000, 10000, 100000];

class _PlaneCrashGame extends ConsumerStatefulWidget {
  const _PlaneCrashGame({required this.roomId, required this.onClose});
  final String roomId;
  final VoidCallback onClose;

  @override
  ConsumerState<_PlaneCrashGame> createState() => _PlaneCrashGameState();
}

class _PlaneCrashGameState extends ConsumerState<_PlaneCrashGame>
    with SingleTickerProviderStateMixin {
  var _stake = 100;
  var _busy = false;
  var _flying = false;
  var _today = 0;
  var _mult = 1.0;
  var _growth = 0.55;
  String? _roundId;
  String? _status;
  String? _seedHash;
  final _history = <double>[];
  DateTime? _startedAt;
  Timer? _tick;
  Timer? _sync;
  late final AnimationController _bob;

  @override
  void initState() {
    super.initState();
    _bob = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    unawaited(_loadOdds());
  }

  @override
  void dispose() {
    _tick?.cancel();
    _sync?.cancel();
    _bob.dispose();
    super.dispose();
  }

  Future<void> _loadOdds() async {
    final repo = ref.read(gamesRepositoryProvider);
    final odds = await repo?.planeOdds();
    if (!mounted || odds == null) {
      return;
    }
    setState(() {
      _growth = odds.growthPerSec;
      if (_stake < odds.minStake) {
        _stake = odds.minStake;
      }
      if (_stake > odds.maxStake) {
        _stake = odds.maxStake;
      }
      if (!odds.enabled) {
        _status = 'Uçak oyunu kapalı';
      }
    });
  }

  void _stopTimers() {
    _tick?.cancel();
    _sync?.cancel();
    _tick = null;
    _sync = null;
  }

  Future<void> _takeOff() async {
    if (_busy || _flying) {
      return;
    }
    final bal = ref.read(myWalletProvider).asData?.value?.coins ?? 0;
    if (bal < _stake) {
      setState(() => _status = 'Yetersiz altın');
      return;
    }
    final repo = ref.read(gamesRepositoryProvider);
    if (repo == null) {
      return;
    }
    setState(() {
      _busy = true;
      _status = 'Kalkış…';
      _mult = 1.0;
    });
    try {
      final start = await repo.startPlane(roomId: widget.roomId, stake: _stake);
      ref.invalidate(myWalletProvider);
      if (!mounted) {
        return;
      }
      _roundId = start.roundId;
      _seedHash = start.seedHash;
      _growth = start.growthPerSec;
      _startedAt = start.startedAt;
      setState(() {
        _flying = true;
        _busy = false;
        _status = 'Uçuyor — çekilmeden önce kaç!';
      });
      _tick = Timer.periodic(const Duration(milliseconds: 50), (_) {
        if (!mounted || !_flying || _startedAt == null) {
          return;
        }
        final elapsed =
            DateTime.now().toUtc().difference(_startedAt!).inMilliseconds /
                1000.0;
        setState(() {
          _mult = 1 + elapsed * _growth;
        });
      });
      _sync = Timer.periodic(const Duration(milliseconds: 280), (_) {
        unawaited(_pollSync());
      });
    } on Object catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _busy = false;
        _flying = false;
        _status = friendlyRoomError(e);
      });
    }
  }

  Future<void> _pollSync() async {
    final id = _roundId;
    final repo = ref.read(gamesRepositoryProvider);
    if (id == null || repo == null || !_flying) {
      return;
    }
    try {
      final sync = await repo.syncPlane(id);
      if (!mounted) {
        return;
      }
      if (sync.status == 'crashed') {
        _finishCrash(sync);
      } else if (sync.status == 'cashed') {
        _finishCash(sync);
      } else if (sync.mult != null) {
        setState(() => _mult = sync.mult!);
      }
    } on Object {
      // senkron hatası — bir sonraki tick dener
    }
  }

  void _finishCrash(PlaneRoundSync sync) {
    _stopTimers();
    final crash = sync.crashPoint ?? sync.mult ?? _mult;
    setState(() {
      _flying = false;
      _busy = false;
      _roundId = null;
      _mult = crash;
      _status = 'DÜŞTÜ x${crash.toStringAsFixed(2)} — ${_fmt(_stake)} kayıp';
      _history.insert(0, crash);
      if (_history.length > 14) {
        _history.removeLast();
      }
    });
    ref.invalidate(myWalletProvider);
  }

  void _finishCash(PlaneRoundSync sync) {
    _stopTimers();
    final mult = sync.cashoutMult ?? sync.mult ?? _mult;
    final payout = sync.payout ?? 0;
    setState(() {
      _flying = false;
      _busy = false;
      _roundId = null;
      _mult = mult;
      _today += payout;
      _status = 'ÇEKİLDİ x${mult.toStringAsFixed(2)} → +${_fmt(payout)}';
      _history.insert(0, mult);
      if (_history.length > 14) {
        _history.removeLast();
      }
    });
    ref.invalidate(myWalletProvider);
  }

  Future<void> _cashOut() async {
    final id = _roundId;
    final repo = ref.read(gamesRepositoryProvider);
    if (!_flying || id == null || repo == null || _busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      final claim = ( _mult * 100).floor() / 100;
      final sync = await repo.cashoutPlane(roundId: id, cashoutMult: claim);
      if (!mounted) {
        return;
      }
      if (sync.status == 'crashed') {
        _finishCrash(sync);
      } else {
        _finishCash(sync);
      }
    } on Object catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _busy = false;
        _status = friendlyRoomError(e);
      });
      unawaited(_pollSync());
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = const Color(0xFF29B6F6);
    final flyingColor = _flying
        ? Color.lerp(const Color(0xFF69F0AE), const Color(0xFFFF5252),
            ((_mult - 1) / 12).clamp(0.0, 1.0))!
        : accent;
    return _PanelChrome(
      title: 'UÇAK OYUNU',
      accent: accent,
      onClose: widget.onClose,
      todayWon: _today,
      child: Column(
        children: [
          SizedBox(
            height: 34,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: [
                for (final h in _history)
                  Container(
                    margin: const EdgeInsets.only(right: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: BoxDecoration(
                      color: h >= 2 ? const Color(0xFF1B5E20) : const Color(0xFF4A148C),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'x${h.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Container(
              margin: const EdgeInsets.fromLTRB(10, 4, 10, 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: const LinearGradient(
                  begin: Alignment.bottomLeft,
                  end: Alignment.topRight,
                  colors: [
                    Color(0xFF0A1628),
                    Color(0xFF12324A),
                    Color(0xFF1A4A6B),
                  ],
                ),
                border: Border.all(color: accent.withValues(alpha: 0.55)),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _PlaneSkyPainter(progress: _flying ? _mult : 1),
                    ),
                  ),
                  Align(
                    alignment: Alignment(
                      -0.55 + ((_mult - 1) / 20).clamp(0.0, 1.1),
                      0.55 - ((_mult - 1) / 14).clamp(0.0, 1.2),
                    ),
                    child: AnimatedBuilder(
                      animation: _bob,
                      builder: (context, child) {
                        final lift = _flying ? (_bob.value - 0.5) * 10 : 0.0;
                        return Transform.translate(
                          offset: Offset(0, lift),
                          child: child,
                        );
                      },
                      child: Icon(
                        _flying ? Icons.flight : Icons.flight_takeoff,
                        color: flyingColor,
                        size: 44,
                      ),
                    ),
                  ),
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'x${_mult.toStringAsFixed(2)}',
                          style: TextStyle(
                            color: flyingColor,
                            fontWeight: FontWeight.w900,
                            fontSize: 42,
                            letterSpacing: 1,
                            shadows: const [
                              Shadow(color: Colors.black54, blurRadius: 8),
                            ],
                          ),
                        ),
                        if (_status != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              _status!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        if (_seedHash != null && _seedHash!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              'hash ${_seedHash!.substring(0, 10)}…',
                              style: const TextStyle(
                                color: Colors.white38,
                                fontSize: 9,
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
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 4),
            child: Row(
              children: [
                for (final c in _planeChips)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: ChoiceChip(
                        label: Text(
                          _fmt(c),
                          style: const TextStyle(fontSize: 10),
                        ),
                        selected: _stake == c,
                        onSelected: _flying || _busy
                            ? null
                            : (_) => setState(() => _stake = c),
                        visualDensity: VisualDensity.compact,
                        selectedColor: accent,
                        labelStyle: TextStyle(
                          color: _stake == c ? Colors.black : Colors.white70,
                          fontWeight: FontWeight.w800,
                        ),
                        backgroundColor: Colors.black45,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: _flying || _busy ? null : () => unawaited(_takeOff()),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF00C853),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(
                      _busy && !_flying ? '…' : 'BAHİS ${_fmt(_stake)}',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: _flying && !_busy ? () => unawaited(_cashOut()) : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFFFD600),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(
                      _flying
                          ? 'ÇEK x${_mult.toStringAsFixed(2)}'
                          : 'ÇEKİL',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaneSkyPainter extends CustomPainter {
  _PlaneSkyPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = const Color(0x3329B6F6)
      ..strokeWidth = 1;
    for (var i = 0; i < 8; i++) {
      final y = size.height * (0.2 + i * 0.1);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final trail = Paint()
      ..color = const Color(0x66FF5252)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final path = Path();
    path.moveTo(size.width * 0.08, size.height * 0.78);
    final t = ((progress - 1) / 16).clamp(0.0, 1.0);
    path.quadraticBezierTo(
      size.width * (0.2 + t * 0.35),
      size.height * (0.7 - t * 0.55),
      size.width * (0.25 + t * 0.55),
      size.height * (0.65 - t * 0.7),
    );
    canvas.drawPath(path, trail);
  }

  @override
  bool shouldRepaint(covariant _PlaneSkyPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

// ─── Olympus / Sweet 6×5 cluster slot ─────────────────────────────

class _ClusterSlotGame extends ConsumerStatefulWidget {
  const _ClusterSlotGame({
    required this.roomId,
    required this.code,
    required this.title,
    required this.accent,
    required this.pool,
    required this.onClose,
  });

  final String roomId;
  final String code;
  final String title;
  final Color accent;
  final List<String> pool;
  final VoidCallback onClose;

  @override
  ConsumerState<_ClusterSlotGame> createState() => _ClusterSlotGameState();
}

class _ClusterSlotGameState extends ConsumerState<_ClusterSlotGame> {
  static const _rows = 5;
  static const _cols = 6;
  var _bet = 100;
  var _busy = false;
  var _today = 0;
  var _win = 0;
  var _mult = 0;
  String? _status;
  late List<List<String>> _grid;

  @override
  void initState() {
    super.initState();
    _grid = _randomGrid();
  }

  List<List<String>> _randomGrid() {
    final rnd = math.Random();
    return List.generate(
      _rows,
      (_) => List.generate(
        _cols,
        (_) => widget.pool[rnd.nextInt(widget.pool.length)],
      ),
    );
  }

  Future<void> _spin() async {
    if (_busy) {
      return;
    }
    final bal = ref.read(myWalletProvider).asData?.value?.coins ?? 0;
    if (bal < _bet) {
      setState(() => _status = 'Yetersiz altın');
      return;
    }
    setState(() {
      _busy = true;
      _status = 'Dönüyor…';
      _win = 0;
      _mult = 0;
    });
    final tease = Timer.periodic(const Duration(milliseconds: 70), (_) {
      if (!mounted) {
        return;
      }
      setState(() => _grid = _randomGrid());
    });
    try {
      final result = await _play(
        ref,
        roomId: widget.roomId,
        code: widget.code,
        stake: _bet,
      );
      tease.cancel();
      if (!mounted) {
        return;
      }
      setState(() {
        _busy = false;
        if (result?.grid != null && result!.grid!.isNotEmpty) {
          _grid = result.grid!;
        } else {
          _grid = _randomGrid();
        }
        _win = result?.payout ?? 0;
        _mult = result?.mult ?? 0;
        if (_win > 0) {
          _today += _win;
          _status =
              '${result?.symbol ?? 'KAZAN'} x$_mult → +${_fmt(_win)}';
        } else {
          _status = 'Kaçırdın — ${_fmt(_bet)} kayıp';
        }
      });
    } on Object catch (e) {
      tease.cancel();
      if (!mounted) {
        return;
      }
      setState(() {
        _busy = false;
        _status = friendlyRoomError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOlympus = widget.code == 'olympus';
    final bg = isOlympus
        ? const [Color(0xFF1A1030), Color(0xFF3D2A00), Color(0xFF0D1B2A)]
        : const [Color(0xFF3A0A28), Color(0xFF5C1040), Color(0xFF1A0510)];
    return _PanelChrome(
      title: widget.title,
      accent: widget.accent,
      onClose: widget.onClose,
      todayWon: _today,
      child: Column(
        children: [
          Expanded(
            child: Container(
              margin: const EdgeInsets.fromLTRB(8, 0, 8, 4),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: bg,
                ),
                border: Border.all(color: widget.accent, width: 2),
              ),
              child: Column(
                children: [
                  Text(
                    isOlympus ? '⚡ ZEUS MULTIPLIER ⚡' : '🍬 TUMBLE PAYS 🍬',
                    style: TextStyle(
                      color: widget.accent,
                      fontWeight: FontWeight.w900,
                      fontSize: 11,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Expanded(
                    child: Column(
                      children: [
                        for (var r = 0; r < _rows; r++) ...[
                          if (r > 0) const SizedBox(height: 3),
                          Expanded(
                            child: Row(
                              children: [
                                for (var c = 0; c < _cols; c++) ...[
                                  if (c > 0) const SizedBox(width: 3),
                                  Expanded(
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 90),
                                      decoration: BoxDecoration(
                                        color: Colors.black54,
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: widget.accent
                                              .withValues(alpha: 0.35),
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        _grid[r][c],
                                        style: const TextStyle(fontSize: 16),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (_status != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        _status!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _win > 0 ? widget.accent : Colors.white70,
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: Row(
              children: [
                _MiniStat(label: 'BAHIS', value: _fmt(_bet)),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: _busy
                      ? null
                      : () => setState(
                            () => _bet = (_bet - 20).clamp(20, 500000),
                          ),
                  icon: const Icon(Icons.remove_circle, color: Colors.white70),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: _busy
                      ? null
                      : () => setState(
                            () => _bet = (_bet + 20).clamp(20, 500000),
                          ),
                  icon: const Icon(Icons.add_circle, color: Colors.white70),
                ),
                _MiniStat(label: 'KAT', value: 'x$_mult'),
                const Spacer(),
                FilledButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() => _bet = 500),
                  style: FilledButton.styleFrom(
                    backgroundColor: widget.accent.withValues(alpha: 0.85),
                    foregroundColor: Colors.black,
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text('MAX', style: TextStyle(fontSize: 11)),
                ),
                const SizedBox(width: 6),
                FilledButton(
                  onPressed: _busy ? null : () => unawaited(_spin()),
                  style: FilledButton.styleFrom(
                    backgroundColor: isOlympus
                        ? const Color(0xFFFF6D00)
                        : const Color(0xFFE91E63),
                    foregroundColor: Colors.white,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  child: Text(
                    _busy ? '…' : 'SPIN',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
