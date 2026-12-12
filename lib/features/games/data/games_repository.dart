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
    this.grid,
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
  final List<List<String>>? grid;

  factory GameRoundResult.fromJson(Map<String, dynamic> json) {
    List<List<String>>? grid;
    final rawGrid = json['grid'];
    if (rawGrid is List) {
      grid = rawGrid
          .map(
            (row) => (row as List)
                .map((cell) => '$cell')
                .toList(growable: false),
          )
          .toList(growable: false);
    }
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
      grid: grid,
    );
  }
}

class PlaneStartResult {
  const PlaneStartResult({
    required this.roundId,
    required this.stake,
    required this.seedHash,
    required this.growthPerSec,
    required this.startedAt,
  });

  final String roundId;
  final int stake;
  final String seedHash;
  final double growthPerSec;
  final DateTime startedAt;

  factory PlaneStartResult.fromJson(Map<String, dynamic> json) {
    return PlaneStartResult(
      roundId: json['round_id'] as String,
      stake: (json['stake'] as num?)?.toInt() ?? 0,
      seedHash: (json['seed_hash'] as String?) ?? '',
      growthPerSec: (json['growth_per_sec'] as num?)?.toDouble() ?? 0.55,
      startedAt: DateTime.tryParse('${json['started_at']}')?.toUtc() ??
          DateTime.now().toUtc(),
    );
  }
}

class PlaneRoundSync {
  const PlaneRoundSync({
    required this.status,
    this.mult,
    this.crashPoint,
    this.cashoutMult,
    this.payout,
    this.seed,
    this.seedHash,
  });

  final String status;
  final double? mult;
  final double? crashPoint;
  final double? cashoutMult;
  final int? payout;
  final String? seed;
  final String? seedHash;

  factory PlaneRoundSync.fromJson(Map<String, dynamic> json) {
    return PlaneRoundSync(
      status: (json['status'] as String?) ?? 'live',
      mult: (json['mult'] as num?)?.toDouble(),
      crashPoint: (json['crash_point'] as num?)?.toDouble(),
      cashoutMult: (json['cashout_mult'] as num?)?.toDouble(),
      payout: (json['payout'] as num?)?.toInt(),
      seed: json['seed'] as String?,
      seedHash: json['seed_hash'] as String?,
    );
  }
}

class PlaneOdds {
  const PlaneOdds({
    required this.houseEdgePct,
    required this.instantCrashRate,
    required this.growthPerSec,
    required this.minStake,
    required this.maxStake,
    required this.enabled,
  });

  final double houseEdgePct;
  final double instantCrashRate;
  final double growthPerSec;
  final int minStake;
  final int maxStake;
  final bool enabled;

  factory PlaneOdds.fromJson(Map<String, dynamic> json) {
    return PlaneOdds(
      houseEdgePct: (json['house_edge_pct'] as num?)?.toDouble() ?? 3,
      instantCrashRate: (json['instant_crash_rate'] as num?)?.toDouble() ?? 0.01,
      growthPerSec: (json['growth_per_sec'] as num?)?.toDouble() ?? 0.55,
      minStake: (json['min_stake'] as num?)?.toInt() ?? 10,
      maxStake: (json['max_stake'] as num?)?.toInt() ?? 1000000,
      enabled: json['enabled'] as bool? ?? true,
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

  Future<PlaneStartResult> startPlane({
    required String roomId,
    required int stake,
  }) async {
    final result = await _client.rpc(
      'start_plane_game',
      params: {
        'p_room_id': roomId,
        'p_stake': stake,
      },
    );
    return PlaneStartResult.fromJson(Map<String, dynamic>.from(result as Map));
  }

  Future<PlaneRoundSync> syncPlane(String roundId) async {
    final result = await _client.rpc(
      'sync_plane_game',
      params: {'p_round_id': roundId},
    );
    return PlaneRoundSync.fromJson(Map<String, dynamic>.from(result as Map));
  }

  Future<PlaneRoundSync> cashoutPlane({
    required String roundId,
    required double cashoutMult,
  }) async {
    final result = await _client.rpc(
      'cashout_plane_game',
      params: {
        'p_round_id': roundId,
        'p_cashout_mult': cashoutMult,
      },
    );
    return PlaneRoundSync.fromJson(Map<String, dynamic>.from(result as Map));
  }

  Future<PlaneOdds?> planeOdds() async {
    final result = await _client.rpc('get_plane_odds');
    if (result == null) {
      return null;
    }
    if (result is List) {
      if (result.isEmpty) {
        return null;
      }
      return PlaneOdds.fromJson(Map<String, dynamic>.from(result.first as Map));
    }
    return PlaneOdds.fromJson(Map<String, dynamic>.from(result as Map));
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
