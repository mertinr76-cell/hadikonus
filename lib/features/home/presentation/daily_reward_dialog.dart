import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/core/theme/app_surfaces.dart';
import 'package:hadikonus/features/auth/presentation/auth_controller.dart';
import 'package:hadikonus/features/mall/data/mall_repository.dart';

/// 7 günlük oturum ödülü popup’ı.
Future<void> maybeShowDailyRewardDialog(
  BuildContext context,
  WidgetRef ref,
) async {
  final user = ref.read(authUserProvider);
  final repo = ref.read(mallRepositoryProvider);
  if (user == null || repo == null || !context.mounted) {
    return;
  }
  try {
    final status = await repo.fetchDailyRewardStatus(user.id);
    if (status.claimedToday || !context.mounted) {
      return;
    }
    final schedule = await repo.fetchDailyRewardSchedule();
    if (!context.mounted) {
      return;
    }
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => _DailyRewardDialog(
        schedule: schedule,
        todayDay: status.streakDay,
        onClaim: () async {
          final coins = await repo.claimDailyReward();
          refreshEconomy(ref);
          if (ctx.mounted) {
            Navigator.pop(ctx);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('+$coins altın kazandın!')),
            );
          }
        },
      ),
    );
  } on Object {
    // Sessiz: ağ/RPC hatalarında ana ekranı engelleme.
  }
}

class _DailyRewardDialog extends StatefulWidget {
  const _DailyRewardDialog({
    required this.schedule,
    required this.todayDay,
    required this.onClaim,
  });

  final List<({int day, int coins})> schedule;
  final int todayDay;
  final Future<void> Function() onClaim;

  @override
  State<_DailyRewardDialog> createState() => _DailyRewardDialogState();
}

class _DailyRewardDialogState extends State<_DailyRewardDialog> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final days = List.generate(7, (i) {
      final n = i + 1;
      for (final s in widget.schedule) {
        if (s.day == n) {
          return s;
        }
      }
      return (day: n, coins: 20 + i * 10);
    });

    final s = AppSurfaces.of(context);
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 22),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: s.isDark
                ? const [Color(0xFF2A2210), Color(0xFF171B22)]
                : const [Color(0xFFFFF8E1), Color(0xFFFFFFFF)],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFF6F00).withValues(alpha: 0.25),
              blurRadius: 24,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Günlük ödül',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 20,
                color: s.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '7 gün üst üste giriş yap, artan altın kazan',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: s.muted,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 16),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 4,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 0.78,
              children: [
                for (final d in days)
                  _DayTile(
                    day: d.day,
                    coins: d.coins,
                    isToday: d.day == widget.todayDay,
                    isPast: d.day < widget.todayDay,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: _busy
                    ? null
                    : () async {
                        setState(() => _busy = true);
                        try {
                          await widget.onClaim();
                        } on Object catch (error) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(friendlyRpcError(error))),
                            );
                            setState(() => _busy = false);
                          }
                        }
                      },
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFFF8F00),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  _busy ? 'Alınıyor…' : 'Bugünkü ödülü al',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Sonra'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayTile extends StatelessWidget {
  const _DayTile({
    required this.day,
    required this.coins,
    required this.isToday,
    required this.isPast,
  });

  final int day;
  final int coins;
  final bool isToday;
  final bool isPast;

  @override
  Widget build(BuildContext context) {
    final bg = isToday
        ? const [Color(0xFFFFD54F), Color(0xFFFF8F00)]
        : isPast
            ? const [Color(0xFFE0E0E0), Color(0xFFBDBDBD)]
            : const [Color(0xFFFFF3E0), Color(0xFFFFE0B2)];
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: LinearGradient(colors: bg),
        border: isToday
            ? Border.all(color: const Color(0xFFE65100), width: 1.6)
            : null,
      ),
      padding: const EdgeInsets.all(6),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Gün $day',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: isToday ? Colors.white : AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Icon(
            Icons.monetization_on,
            color: isToday ? Colors.white : const Color(0xFFFF8F00),
            size: 22,
          ),
          Text(
            '+$coins',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 12,
              color: isToday ? Colors.white : AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}
