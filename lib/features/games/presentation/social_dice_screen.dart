import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/routing/routes.dart';
import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/core/theme/app_surfaces.dart';
import 'package:hadikonus/features/rooms/data/rooms_repository.dart';

/// Kumar değil — oda arkadaşlarıyla zar atma (yerel RNG).
class SocialDiceScreen extends ConsumerStatefulWidget {
  const SocialDiceScreen({super.key});

  @override
  ConsumerState<SocialDiceScreen> createState() => _SocialDiceScreenState();
}

class _SocialDiceScreenState extends ConsumerState<SocialDiceScreen>
    with SingleTickerProviderStateMixin {
  final _rng = math.Random();
  int? _face;
  int? _face2;
  var _rolling = false;
  late final AnimationController _spin;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  Future<void> _roll() async {
    if (_rolling) {
      return;
    }
    setState(() => _rolling = true);
    unawaited(HapticFeedback.lightImpact());
    await _spin.forward(from: 0);
    setState(() {
      _face = 1 + _rng.nextInt(6);
      _face2 = 1 + _rng.nextInt(6);
      _rolling = false;
    });
    unawaited(HapticFeedback.mediumImpact());
  }

  Future<void> _announceInRoom() async {
    final rooms = ref.read(activeRoomsProvider).value ?? const [];
    if (rooms.isEmpty || _face == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Önce bir odaya gir veya zar at.')),
      );
      return;
    }
    final room = rooms.first;
    await context.push(AppRoutes.roomPath(room.id));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppSurfaces.of(context);
    final sum = (_face ?? 0) + (_face2 ?? 0);
    return Scaffold(
      backgroundColor: s.page,
      appBar: AppBar(
        title: const Text('Sosyal Zar'),
        backgroundColor: s.card,
        foregroundColor: s.ink,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              'Bahis yok — sadece eğlence. İki zar at, sonucu paylaş.',
              textAlign: TextAlign.center,
              style: TextStyle(color: s.muted),
            ),
            const Spacer(),
            RotationTransition(
              turns: Tween(begin: 0.0, end: 1.0).animate(
                CurvedAnimation(parent: _spin, curve: Curves.easeOut),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _Die(face: _rolling ? null : _face),
                  const SizedBox(width: 16),
                  _Die(face: _rolling ? null : _face2),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              _face == null
                  ? 'Zar at'
                  : 'Toplam $sum',
              style: TextStyle(
                color: s.ink,
                fontWeight: FontWeight.w900,
                fontSize: 22,
              ),
            ),
            const Spacer(),
            FilledButton(
              onPressed: _rolling ? null : _roll,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.coral,
                minimumSize: const Size.fromHeight(48),
              ),
              child: Text(_rolling ? 'Atılıyor…' : 'Zar at'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: _face == null ? null : _announceInRoom,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
              ),
              child: const Text('Canlı odaya git'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _Die extends StatelessWidget {
  const _Die({this.face});

  final int? face;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      height: 72,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFFC94A), width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 10,
          ),
        ],
      ),
      child: Text(
        face == null ? '?' : '$face',
        style: const TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.w900,
          color: Color(0xFF1A1A1A),
        ),
      ),
    );
  }
}
