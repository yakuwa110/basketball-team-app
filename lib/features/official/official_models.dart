import 'dart:convert';
import 'package:drift/drift.dart' as drift;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../core/database/app_database.dart';
import '../../main.dart';
import '../team/team_provider.dart';

class GameRuleConfig {
  final String ruleType; // 'fiba' | 'mini' | '3x3' | 'custom'
  final String ruleLabel;
  final int quarterCount;
  final int quarterDurationSec;
  final int shotClockSec;
  final int offensiveReboundShotClockSec;
  final int foulOutLimit;
  final int teamFoulBonusLimit;
  final int? targetScore; // 3x3用 21点ノックアウト

  const GameRuleConfig({
    required this.ruleType,
    required this.ruleLabel,
    required this.quarterCount,
    required this.quarterDurationSec,
    required this.shotClockSec,
    required this.offensiveReboundShotClockSec,
    required this.foulOutLimit,
    required this.teamFoulBonusLimit,
    this.targetScore,
  });

  factory GameRuleConfig.preset(String type) {
    switch (type) {
      case 'mini':
        return const GameRuleConfig(
          ruleType: 'mini',
          ruleLabel: 'ミニバス（6分×4Q）',
          quarterCount: 4,
          quarterDurationSec: 360,
          shotClockSec: 24,
          offensiveReboundShotClockSec: 14,
          foulOutLimit: 5,
          teamFoulBonusLimit: 4,
        );
      case '3x3':
        return const GameRuleConfig(
          ruleType: '3x3',
          ruleLabel: '3x3（10分 / 21点先取）',
          quarterCount: 1,
          quarterDurationSec: 600,
          shotClockSec: 12,
          offensiveReboundShotClockSec: 12,
          foulOutLimit: 99,
          teamFoulBonusLimit: 6,
          targetScore: 21,
        );
      case 'fiba':
      default:
        return const GameRuleConfig(
          ruleType: 'fiba',
          ruleLabel: 'FIBA一般・中高大（10分×4Q）',
          quarterCount: 4,
          quarterDurationSec: 600,
          shotClockSec: 24,
          offensiveReboundShotClockSec: 14,
          foulOutLimit: 5,
          teamFoulBonusLimit: 4,
        );
    }
  }

  Map<String, dynamic> toJson() => {
        'ruleType': ruleType,
        'ruleLabel': ruleLabel,
        'quarterCount': quarterCount,
        'quarterDurationSec': quarterDurationSec,
        'shotClockSec': shotClockSec,
        'offensiveReboundShotClockSec': offensiveReboundShotClockSec,
        'foulOutLimit': foulOutLimit,
        'teamFoulBonusLimit': teamFoulBonusLimit,
        'targetScore': targetScore,
      };

  factory GameRuleConfig.fromJson(Map<String, dynamic> json) {
    return GameRuleConfig(
      ruleType: (json['ruleType'] as String?) ?? 'fiba',
      ruleLabel: (json['ruleLabel'] as String?) ?? 'FIBA一般・中高大（10分×4Q）',
      quarterCount: (json['quarterCount'] as num?)?.toInt() ?? 4,
      quarterDurationSec: (json['quarterDurationSec'] as num?)?.toInt() ?? 600,
      shotClockSec: (json['shotClockSec'] as num?)?.toInt() ?? 24,
      offensiveReboundShotClockSec: (json['offensiveReboundShotClockSec'] as num?)?.toInt() ?? 14,
      foulOutLimit: (json['foulOutLimit'] as num?)?.toInt() ?? 5,
      teamFoulBonusLimit: (json['teamFoulBonusLimit'] as num?)?.toInt() ?? 4,
      targetScore: (json['targetScore'] as num?)?.toInt(),
    );
  }
}

class PlayerGameStats {
  final String userId;
  final int uniformNumber;
  final String playerName;
  final bool isStarter;
  final int fg2Made;
  final int fg2Attempted;
  final int fg3Made;
  final int fg3Attempted;
  final int ftMade;
  final int ftAttempted;
  final int oreb;
  final int dreb;
  final int stl;
  final int to;
  final int pf;

  const PlayerGameStats({
    required this.userId,
    required this.uniformNumber,
    required this.playerName,
    this.isStarter = false,
    this.fg2Made = 0,
    this.fg2Attempted = 0,
    this.fg3Made = 0,
    this.fg3Attempted = 0,
    this.ftMade = 0,
    this.ftAttempted = 0,
    this.oreb = 0,
    this.dreb = 0,
    this.stl = 0,
    this.to = 0,
    this.pf = 0,
  });

  int get points => (fg2Made * 2) + (fg3Made * 3) + ftMade;
  int get fgMade => fg2Made + fg3Made;
  int get fgAttempted => fg2Attempted + fg3Attempted;
  int get totalRebounds => oreb + dreb;

  double get fgPct => fgAttempted == 0 ? 0.0 : (fgMade / fgAttempted) * 100.0;
  double get fg2Pct => fg2Attempted == 0 ? 0.0 : (fg2Made / fg2Attempted) * 100.0;
  double get fg3Pct => fg3Attempted == 0 ? 0.0 : (fg3Made / fg3Attempted) * 100.0;
  double get ftPct => ftAttempted == 0 ? 0.0 : (ftMade / ftAttempted) * 100.0;

  PlayerGameStats copyWith({
    bool? isStarter,
    int? fg2Made,
    int? fg2Attempted,
    int? fg3Made,
    int? fg3Attempted,
    int? ftMade,
    int? ftAttempted,
    int? oreb,
    int? dreb,
    int? stl,
    int? to,
    int? pf,
  }) {
    return PlayerGameStats(
      userId: userId,
      uniformNumber: uniformNumber,
      playerName: playerName,
      isStarter: isStarter ?? this.isStarter,
      fg2Made: fg2Made ?? this.fg2Made,
      fg2Attempted: fg2Attempted ?? this.fg2Attempted,
      fg3Made: fg3Made ?? this.fg3Made,
      fg3Attempted: fg3Attempted ?? this.fg3Attempted,
      ftMade: ftMade ?? this.ftMade,
      ftAttempted: ftAttempted ?? this.ftAttempted,
      oreb: oreb ?? this.oreb,
      dreb: dreb ?? this.dreb,
      stl: stl ?? this.stl,
      to: to ?? this.to,
      pf: pf ?? this.pf,
    );
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'uniformNumber': uniformNumber,
        'playerName': playerName,
        'isStarter': isStarter,
        'fg2Made': fg2Made,
        'fg2Attempted': fg2Attempted,
        'fg3Made': fg3Made,
        'fg3Attempted': fg3Attempted,
        'ftMade': ftMade,
        'ftAttempted': ftAttempted,
        'oreb': oreb,
        'dreb': dreb,
        'stl': stl,
        'to': to,
        'pf': pf,
      };

  factory PlayerGameStats.fromJson(Map<String, dynamic> json) {
    return PlayerGameStats(
      userId: (json['userId'] as String?) ?? '',
      uniformNumber: (json['uniformNumber'] as num?)?.toInt() ?? 0,
      playerName: (json['playerName'] as String?) ?? '選手',
      isStarter: (json['isStarter'] as bool?) ?? false,
      fg2Made: (json['fg2Made'] as num?)?.toInt() ?? 0,
      fg2Attempted: (json['fg2Attempted'] as num?)?.toInt() ?? 0,
      fg3Made: (json['fg3Made'] as num?)?.toInt() ?? 0,
      fg3Attempted: (json['fg3Attempted'] as num?)?.toInt() ?? 0,
      ftMade: (json['ftMade'] as num?)?.toInt() ?? 0,
      ftAttempted: (json['ftAttempted'] as num?)?.toInt() ?? 0,
      oreb: (json['oreb'] as num?)?.toInt() ?? 0,
      dreb: (json['dreb'] as num?)?.toInt() ?? 0,
      stl: (json['stl'] as num?)?.toInt() ?? 0,
      to: (json['to'] as num?)?.toInt() ?? 0,
      pf: (json['pf'] as num?)?.toInt() ?? 0,
    );
  }
}

class PlayByPlayEvent {
  final String id;
  final int quarter;
  final int gameClockSec;
  final String team; // 'home' | 'away'
  final String? userId;
  final int? uniformNumber;
  final String playerName;
  final String action; // '2PM','2PA','3PM','3PA','FTM','FTA','OREB','DREB','STL','TO','PF','AWAY_PTS','AWAY_PF'
  final int points;
  final int homeScoreAfter;
  final int awayScoreAfter;

  const PlayByPlayEvent({
    required this.id,
    required this.quarter,
    required this.gameClockSec,
    required this.team,
    this.userId,
    this.uniformNumber,
    required this.playerName,
    required this.action,
    required this.points,
    required this.homeScoreAfter,
    required this.awayScoreAfter,
  });

  String get actionLabel {
    switch (action) {
      case '2PM':
        return '2P成功 (+2)';
      case '2PA':
        return '2P失敗';
      case '3PM':
        return '3P成功 (+3)';
      case '3PA':
        return '3P失敗';
      case 'FTM':
        return 'FT成功 (+1)';
      case 'FTA':
        return 'FT失敗';
      case 'OREB':
        return 'オフェンスREB';
      case 'DREB':
        return 'ディフェンスREB';
      case 'STL':
        return 'スティール';
      case 'TO':
        return 'ターンオーバー';
      case 'PF':
        return 'パーソナルファウル';
      case 'AWAY_PTS':
        return '相手得点 (+$points)';
      case 'AWAY_PF':
        return '相手チームファウル';
      default:
        return action;
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'quarter': quarter,
        'gameClockSec': gameClockSec,
        'team': team,
        'userId': userId,
        'uniformNumber': uniformNumber,
        'playerName': playerName,
        'action': action,
        'points': points,
        'homeScoreAfter': homeScoreAfter,
        'awayScoreAfter': awayScoreAfter,
      };

  factory PlayByPlayEvent.fromJson(Map<String, dynamic> json) {
    return PlayByPlayEvent(
      id: (json['id'] as String?) ?? const Uuid().v4(),
      quarter: (json['quarter'] as num?)?.toInt() ?? 1,
      gameClockSec: (json['gameClockSec'] as num?)?.toInt() ?? 0,
      team: (json['team'] as String?) ?? 'home',
      userId: json['userId'] as String?,
      uniformNumber: (json['uniformNumber'] as num?)?.toInt(),
      playerName: (json['playerName'] as String?) ?? '',
      action: (json['action'] as String?) ?? '',
      points: (json['points'] as num?)?.toInt() ?? 0,
      homeScoreAfter: (json['homeScoreAfter'] as num?)?.toInt() ?? 0,
      awayScoreAfter: (json['awayScoreAfter'] as num?)?.toInt() ?? 0,
    );
  }
}

class LiveGameInitArgs {
  final String opponentName;
  final GameRuleConfig ruleConfig;
  final List<PlayerGameStats> roster;

  const LiveGameInitArgs({
    required this.opponentName,
    required this.ruleConfig,
    required this.roster,
  });
}

class ParsedGameLog {
  final List<int> homeQuarterScores;
  final List<int> awayQuarterScores;
  final List<int> homeTeamFouls;
  final List<int> awayTeamFouls;
  final int homeTimeoutsUsed;
  final int awayTimeoutsUsed;
  final List<PlayerGameStats> playerStats;
  final List<PlayByPlayEvent> playByPlay;

  const ParsedGameLog({
    required this.homeQuarterScores,
    required this.awayQuarterScores,
    required this.homeTeamFouls,
    required this.awayTeamFouls,
    required this.homeTimeoutsUsed,
    required this.awayTimeoutsUsed,
    required this.playerStats,
    required this.playByPlay,
  });

  factory ParsedGameLog.fromJsonString(String jsonStr) {
    try {
      final map = jsonDecode(jsonStr) as Map<String, dynamic>;
      final qScores = (map['quarterScores'] as Map<String, dynamic>?) ?? {};
      final tFouls = (map['teamFouls'] as Map<String, dynamic>?) ?? {};
      final toUsed = (map['timeoutsUsed'] as Map<String, dynamic>?) ?? {};
      final statsRaw = (map['playerStats'] as List?) ?? [];
      final pbpRaw = (map['playByPlay'] as List?) ?? [];

      return ParsedGameLog(
        homeQuarterScores: ((qScores['home'] as List?) ?? [0, 0, 0, 0]).map((e) => (e as num).toInt()).toList(),
        awayQuarterScores: ((qScores['away'] as List?) ?? [0, 0, 0, 0]).map((e) => (e as num).toInt()).toList(),
        homeTeamFouls: ((tFouls['home'] as List?) ?? [0, 0, 0, 0]).map((e) => (e as num).toInt()).toList(),
        awayTeamFouls: ((tFouls['away'] as List?) ?? [0, 0, 0, 0]).map((e) => (e as num).toInt()).toList(),
        homeTimeoutsUsed: (toUsed['home'] as num?)?.toInt() ?? 0,
        awayTimeoutsUsed: (toUsed['away'] as num?)?.toInt() ?? 0,
        playerStats: statsRaw.map((e) => PlayerGameStats.fromJson(e as Map<String, dynamic>)).toList(),
        playByPlay: pbpRaw.map((e) => PlayByPlayEvent.fromJson(e as Map<String, dynamic>)).toList(),
      );
    } catch (_) {
      return const ParsedGameLog(
        homeQuarterScores: [0, 0, 0, 0],
        awayQuarterScores: [0, 0, 0, 0],
        homeTeamFouls: [0, 0, 0, 0],
        awayTeamFouls: [0, 0, 0, 0],
        homeTimeoutsUsed: 0,
        awayTimeoutsUsed: 0,
        playerStats: [],
        playByPlay: [],
      );
    }
  }
}

// ============================================================================
// Riverpod StreamProvider & LWW 双方向同期
// ============================================================================

final teamGamesProvider = StreamProvider<List<LocalGame>>((ref) {
  final team = ref.watch(currentTeamProvider);
  if (team == null) return Stream.value([]);

  final db = ref.watch(appDatabaseProvider);
  syncGamesWithSupabase(db, team.teamId);

  return (db.select(db.localGames)
        ..where((t) => t.teamId.equals(team.teamId) & t.isDeleted.equals(false))
        ..orderBy([(t) => drift.OrderingTerm.desc(t.playedAt)]))
      .watch();
});

Future<void> syncGamesWithSupabase(AppDatabase db, String teamId) async {
  final client = Supabase.instance.client;
  if (client.auth.currentUser == null) return;

  try {
    final dirtyRows = await (db.select(db.localGames)
          ..where((t) => t.teamId.equals(teamId) & t.isDirty.equals(true)))
        .get();

    for (final row in dirtyRows) {
      await client.from('games').upsert({
        'id': row.id,
        'team_id': row.teamId,
        'rule_type': row.ruleType,
        'rule_config': jsonDecode(row.ruleConfigJson),
        'opponent_name': row.opponentName,
        'home_score': row.homeScore,
        'away_score': row.awayScore,
        'game_log': jsonDecode(row.gameLogJson),
        'played_at': row.playedAt.toUtc().toIso8601String(),
        'is_deleted': row.isDeleted,
        'updated_at': row.updatedAt.toUtc().toIso8601String(),
      });
      await (db.update(db.localGames)..where((t) => t.id.equals(row.id)))
          .write(const LocalGamesCompanion(isDirty: drift.Value(false)));
    }

    final remoteList = await client
        .from('games')
        .select()
        .eq('team_id', teamId)
        .eq('is_deleted', false);

    for (final row in (remoteList as List)) {
      final id = row['id'] as String;
      final remoteUpdated = DateTime.parse(row['updated_at'] as String).toUtc();
      final local = await (db.select(db.localGames)..where((t) => t.id.equals(id))).getSingleOrNull();

      if (local == null || remoteUpdated.isAfter(local.updatedAt.toUtc())) {
        await db.into(db.localGames).insertOnConflictUpdate(
              LocalGamesCompanion.insert(
                id: id,
                teamId: teamId,
                ruleType: (row['rule_type'] as String?) ?? 'fiba',
                ruleConfigJson: jsonEncode(row['rule_config'] ?? {}),
                opponentName: (row['opponent_name'] as String?) ?? '対戦相手',
                homeScore: drift.Value((row['home_score'] as num?)?.toInt() ?? 0),
                awayScore: drift.Value((row['away_score'] as num?)?.toInt() ?? 0),
                gameLogJson: drift.Value(jsonEncode(row['game_log'] ?? {})),
                playedAt: DateTime.parse(row['played_at'] as String).toUtc(),
                isDeleted: const drift.Value(false),
                updatedAt: remoteUpdated,
                isDirty: const drift.Value(false),
              ),
            );
      }
    }
  } catch (_) {}
}

Future<void> saveGameRecord({
  required AppDatabase db,
  required TeamMembership team,
  required GameRuleConfig ruleConfig,
  required String opponentName,
  required int homeScore,
  required int awayScore,
  required Map<String, dynamic> gameLogMap,
  required DateTime playedAt,
}) async {
  final id = const Uuid().v4();
  final now = DateTime.now().toUtc();
  final ruleConfigStr = jsonEncode(ruleConfig.toJson());
  final gameLogStr = jsonEncode(gameLogMap);

  await db.into(db.localGames).insertOnConflictUpdate(
        LocalGamesCompanion.insert(
          id: id,
          teamId: team.teamId,
          ruleType: ruleConfig.ruleType,
          ruleConfigJson: ruleConfigStr,
          opponentName: opponentName,
          homeScore: drift.Value(homeScore),
          awayScore: drift.Value(awayScore),
          gameLogJson: drift.Value(gameLogStr),
          playedAt: playedAt.toUtc(),
          isDeleted: const drift.Value(false),
          updatedAt: now,
          isDirty: const drift.Value(true),
        ),
      );

  try {
    await Supabase.instance.client.from('games').upsert({
      'id': id,
      'team_id': team.teamId,
      'rule_type': ruleConfig.ruleType,
      'rule_config': ruleConfig.toJson(),
      'opponent_name': opponentName,
      'home_score': homeScore,
      'away_score': awayScore,
      'game_log': gameLogMap,
      'played_at': playedAt.toUtc().toIso8601String(),
      'is_deleted': false,
      'updated_at': now.toIso8601String(),
    });
    await (db.update(db.localGames)..where((t) => t.id.equals(id)))
        .write(const LocalGamesCompanion(isDirty: drift.Value(false)));
  } catch (_) {}
}

Future<void> deleteGameRecord(AppDatabase db, String gameId) async {
  final now = DateTime.now().toUtc();
  await (db.update(db.localGames)..where((t) => t.id.equals(gameId))).write(
    LocalGamesCompanion(
      isDeleted: const drift.Value(true),
      updatedAt: drift.Value(now),
      isDirty: const drift.Value(true),
    ),
  );
  try {
    await Supabase.instance.client
        .from('games')
        .update({'is_deleted': true, 'updated_at': now.toIso8601String()})
        .eq('id', gameId);
    await (db.update(db.localGames)..where((t) => t.id.equals(gameId)))
        .write(const LocalGamesCompanion(isDirty: drift.Value(false)));
  } catch (_) {}
}
