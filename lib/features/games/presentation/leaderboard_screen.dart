import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/features/games/data/games_repository.dart';
import 'package:hadikonus/l10n/generated/app_localizations.dart';

class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        backgroundColor: AppColors.night,
        appBar: AppBar(
          backgroundColor: AppColors.night,
          title: Text(l10n.leaderboardTitle),
          bottom: TabBar(
            isScrollable: true,
            indicatorColor: AppColors.gold,
            labelColor: AppColors.nightGold,
            unselectedLabelColor: Colors.white54,
            tabs: [
              Tab(text: l10n.wealthDaily),
              Tab(text: l10n.wealthWeekly),
              Tab(text: l10n.popularityDaily),
              Tab(text: l10n.popularityWeekly),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _BoardList(async: ref.watch(wealthDailyProvider)),
            _BoardList(async: ref.watch(wealthWeeklyProvider)),
            _BoardList(async: ref.watch(popularityDailyProvider)),
            _BoardList(async: ref.watch(popularityWeeklyProvider)),
          ],
        ),
      ),
    );
  }
}

class _BoardList extends StatelessWidget {
  const _BoardList({required this.async});

  final AsyncValue<List<LeaderboardEntry>> async;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(child: Text('$error')),
      data: (items) {
        if (items.isEmpty) {
          return Center(
            child: Text(
              l10n.leaderboardEmpty,
              style: const TextStyle(color: Colors.white70),
            ),
          );
        }
        final top = items.take(3).toList();
        final rest = items.skip(3).toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            if (top.isNotEmpty) _Podium(entries: top),
            const SizedBox(height: 16),
            for (var i = 0; i < rest.length; i++)
              _RankRow(rank: i + 4, entry: rest[i]),
          ],
        );
      },
    );
  }
}

class _Podium extends StatelessWidget {
  const _Podium({required this.entries});

  final List<LeaderboardEntry> entries;

  @override
  Widget build(BuildContext context) {
    LeaderboardEntry? first;
    LeaderboardEntry? second;
    LeaderboardEntry? third;
    if (entries.isNotEmpty) {
      first = entries[0];
    }
    if (entries.length > 1) {
      second = entries[1];
    }
    if (entries.length > 2) {
      third = entries[2];
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF3D1A05), AppColors.nightPanel],
        ),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: _PodiumSlot(
              entry: second,
              rank: 2,
              height: 110,
              color: const Color(0xFFC0C0C0),
            ),
          ),
          Expanded(
            child: _PodiumSlot(
              entry: first,
              rank: 1,
              height: 140,
              color: AppColors.gold,
            ),
          ),
          Expanded(
            child: _PodiumSlot(
              entry: third,
              rank: 3,
              height: 90,
              color: const Color(0xFFCD7F32),
            ),
          ),
        ],
      ),
    );
  }
}

class _PodiumSlot extends StatelessWidget {
  const _PodiumSlot({
    required this.entry,
    required this.rank,
    required this.height,
    required this.color,
  });

  final LeaderboardEntry? entry;
  final int rank;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (entry == null) {
      return const SizedBox.shrink();
    }
    return Column(
      children: [
        CircleAvatar(
          radius: rank == 1 ? 30 : 24,
          backgroundColor: color.withValues(alpha: 0.25),
          child: Text(
            entry!.displayName.isEmpty
                ? '?'
                : entry!.displayName.substring(0, 1).toUpperCase(),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: rank == 1 ? 22 : 16,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          entry!.displayName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
        Text(
          '${entry!.score}',
          style: TextStyle(color: color, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Container(
          height: height,
          margin: const EdgeInsets.symmetric(horizontal: 6),
          alignment: Alignment.topCenter,
          padding: const EdgeInsets.only(top: 8),
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [color.withValues(alpha: 0.85), color.withValues(alpha: 0.25)],
            ),
          ),
          child: Text(
            '$rank',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 22,
            ),
          ),
        ),
      ],
    );
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow({required this.rank, required this.entry});

  final int rank;
  final LeaderboardEntry entry;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.nightPanel,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              '$rank',
              style: const TextStyle(
                color: AppColors.nightGold,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.nightChip,
            child: Text(
              entry.displayName.isEmpty
                  ? '?'
                  : entry.displayName.substring(0, 1).toUpperCase(),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              entry.displayName,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            '${entry.score}',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
