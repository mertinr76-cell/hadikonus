import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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
        appBar: AppBar(
          title: Text(l10n.leaderboardTitle),
          bottom: TabBar(
            isScrollable: true,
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
          return Center(child: Text(l10n.leaderboardEmpty));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final entry = items[index];
            return ListTile(
              leading: CircleAvatar(child: Text('${index + 1}')),
              title: Text(entry.displayName),
              trailing: Text(
                '${entry.score}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            );
          },
        );
      },
    );
  }
}
