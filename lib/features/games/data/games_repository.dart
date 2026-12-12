import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:hadikonus/core/supabase/supabase_providers.dart';

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.userId,
    required this.displayName,
    required this.score,
  });

  final String userId;
  final String displayName;
  final int score;

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return LeaderboardEntry(
      userId: json['user_id'] as String,
      displayName: (json['display_name'] as String?) ?? 'Üye',
      score: (json['score'] as num?)?.toInt() ?? 0,
    );
  }
}

class GameRoundResult {
  const GameRoundResult({
    required this.game,
    required this.stake,
    required this.payout,
    this.roll,
    this.score,
    this.symbol,
    this.win,
    this.winner,
    this.target,
    this.mult,
  });

  final String game;
  final int stake;
  final int payout;
  final int? roll;
  final int? score;
  final String? symbol;
  final bool? win;
  final String? winner;
  final String? target;
  final int? mult;

  factory GameRoundResult.fromJson(Map<String, dynamic> json) {
    return GameRoundResult(
      game: (json['game'] as String?) ?? '',
      stake: (json['stake'] as num?)?.toInt() ?? 0,
      payout: (json['payout'] as num?)?.toInt() ?? 0,
      roll: (json['roll'] as num?)?.toInt(),
      score: (json['score'] as num?)?.toInt(),
      symbol: json['symbol'] as String?,
      win: json['win'] as bool?,
      winner: json['winner'] as String?,
      target: json['target'] as String?,
      mult: (json['mult'] as num?)?.toInt(),
    );
  }
}

class GamesRepository {
  GamesRepository(this._client);

  final SupabaseClient _client;

  Future<GameRoundResult> play({
    required String roomId,
    required String gameCode,
    required int stake,
    String? target,
  }) async {
    final result = await _client.rpc(
      'play_room_game',
      params: {
        'p_room_id': roomId,
        'p_game_code': gameCode,
        'p_stake': stake,
        'p_target': target,
      },
    );
    return GameRoundResult.fromJson(Map<String, dynamic>.from(result as Map));
  }

  Future<List<LeaderboardEntry>> wealth(int days) async {
    final rows = await _client.rpc(
      'leaderboard_wealth',
      params: {'p_days': days},
    );
    return (rows as List)
        .map((row) => LeaderboardEntry.fromJson(Map<String, dynamic>.from(row as Map)))
        .toList();
  }

  Future<List<LeaderboardEntry>> popularity(int days) async {
    final rows = await _client.rpc(
      'leaderboard_popularity',
      params: {'p_days': days},
    );
    return (rows as List)
        .map((row) => LeaderboardEntry.fromJson(Map<String, dynamic>.from(row as Map)))
        .toList();
  }
}

final gamesRepositoryProvider = Provider<GamesRepository?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) {
    return null;
  }
  return GamesRepository(client);
});

final wealthDailyProvider = FutureProvider<List<LeaderboardEntry>>((ref) async {
  return ref.watch(gamesRepositoryProvider)?.wealth(1) ?? const [];
});

final wealthWeeklyProvider = FutureProvider<List<LeaderboardEntry>>((ref) async {
  return ref.watch(gamesRepositoryProvider)?.wealth(7) ?? const [];
});

final popularityDailyProvider = FutureProvider<List<LeaderboardEntry>>((ref) async {
  return ref.watch(gamesRepositoryProvider)?.popularity(1) ?? const [];
});

final popularityWeeklyProvider = FutureProvider<List<LeaderboardEntry>>((ref) async {
  return ref.watch(gamesRepositoryProvider)?.popularity(7) ?? const [];
});
