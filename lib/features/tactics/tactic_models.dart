import 'dart:convert';
import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../core/database/app_database.dart';
import '../../main.dart';
import '../team/team_provider.dart';

/// コート上の駒（オフェンス1〜5、ディフェンスX1〜X5、ボール）
class BoardToken {
  final String id; // 'O1'..'O5', 'D1'..'D5', 'BALL'
  final String label;
  final String type; // 'offense' | 'defense' | 'ball'
  final double x; // 0.0 〜 1.0 の正規化座標
  final double y; // 0.0 〜 1.0 の正規化座標

  const BoardToken({
    required this.id,
    required this.label,
    required this.type,
    required this.x,
    required this.y,
  });

  BoardToken copyWith({double? x, double? y}) {
    return BoardToken(
      id: id,
      label: label,
      type: type,
      x: (x ?? this.x).clamp(0.02, 0.98),
      y: (y ?? this.y).clamp(0.03, 0.97),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'type': type,
        'x': x,
        'y': y,
      };

  factory BoardToken.fromJson(Map<String, dynamic> json) {
    return BoardToken(
      id: json['id'] as String,
      label: (json['label'] as String?) ?? (json['id'] as String),
      type: (json['type'] as String?) ?? 'offense',
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
    );
  }
}

/// 手書きライン（パス矢印・ドリブル波線・スクリーン線）
class BoardStroke {
  final String lineType; // 'pass' | 'dribble' | 'screen'
  final List<Offset> points; // 正規化座標のリスト

  const BoardStroke({required this.lineType, required this.points});

  Map<String, dynamic> toJson() => {
        'lineType': lineType,
        'points': points.map((p) => {'x': p.dx, 'y': p.dy}).toList(),
      };

  factory BoardStroke.fromJson(Map<String, dynamic> json) {
    final pts = (json['points'] as List? ?? []).map((p) {
      return Offset((p['x'] as num).toDouble(), (p['y'] as num).toDouble());
    }).toList();
    return BoardStroke(
      lineType: (json['lineType'] as String?) ?? 'pass',
      points: pts,
    );
  }
}

/// 1コマ（キーフレーム）のデータ
class TacticKeyframe {
  final int stepIndex;
  final String note;
  final List<BoardToken> tokens;
  final List<BoardStroke> strokes;

  const TacticKeyframe({
    required this.stepIndex,
    this.note = '',
    required this.tokens,
    this.strokes = const [],
  });

  TacticKeyframe copyWith({
    int? stepIndex,
    String? note,
    List<BoardToken>? tokens,
    List<BoardStroke>? strokes,
  }) {
    return TacticKeyframe(
      stepIndex: stepIndex ?? this.stepIndex,
      note: note ?? this.note,
      tokens: tokens ?? this.tokens,
      strokes: strokes ?? this.strokes,
    );
  }

  Map<String, dynamic> toJson() => {
        'stepIndex': stepIndex,
        'note': note,
        'tokens': tokens.map((t) => t.toJson()).toList(),
        'strokes': strokes.map((s) => s.toJson()).toList(),
      };

  factory TacticKeyframe.fromJson(Map<String, dynamic> json) {
    return TacticKeyframe(
      stepIndex: (json['stepIndex'] as num?)?.toInt() ?? 0,
      note: (json['note'] as String?) ?? '',
      tokens: (json['tokens'] as List? ?? [])
          .map((t) => BoardToken.fromJson(t as Map<String, dynamic>))
          .toList(),
      strokes: (json['strokes'] as List? ?? [])
          .map((s) => BoardStroke.fromJson(s as Map<String, dynamic>))
          .toList(),
    );
  }

  /// 初期配置（5on5＋ボール）を生成（ハーフ：上エンドライン攻め / オール：右エンドライン攻め）
  static TacticKeyframe initial({String courtType = 'half'}) {
    if (courtType == 'full') {
      return const TacticKeyframe(
        stepIndex: 0,
        note: '初期配置',
        tokens: [
          BoardToken(id: 'O1', label: '1', type: 'offense', x: 0.62, y: 0.50),
          BoardToken(id: 'O2', label: '2', type: 'offense', x: 0.71, y: 0.16),
          BoardToken(id: 'O3', label: '3', type: 'offense', x: 0.71, y: 0.84),
          BoardToken(id: 'O4', label: '4', type: 'offense', x: 0.84, y: 0.28),
          BoardToken(id: 'O5', label: '5', type: 'offense', x: 0.84, y: 0.72),
          BoardToken(id: 'D1', label: 'X1', type: 'defense', x: 0.67, y: 0.50),
          BoardToken(id: 'D2', label: 'X2', type: 'defense', x: 0.75, y: 0.21),
          BoardToken(id: 'D3', label: 'X3', type: 'defense', x: 0.75, y: 0.79),
          BoardToken(id: 'D4', label: 'X4', type: 'defense', x: 0.87, y: 0.33),
          BoardToken(id: 'D5', label: 'X5', type: 'defense', x: 0.87, y: 0.67),
          BoardToken(id: 'BALL', label: '●', type: 'ball', x: 0.64, y: 0.53),
        ],
      );
    }
    return const TacticKeyframe(
      stepIndex: 0,
      note: '初期配置',
      tokens: [
        BoardToken(id: 'O1', label: '1', type: 'offense', x: 0.50, y: 0.72),
        BoardToken(id: 'O2', label: '2', type: 'offense', x: 0.16, y: 0.54),
        BoardToken(id: 'O3', label: '3', type: 'offense', x: 0.84, y: 0.54),
        BoardToken(id: 'O4', label: '4', type: 'offense', x: 0.28, y: 0.28),
        BoardToken(id: 'O5', label: '5', type: 'offense', x: 0.72, y: 0.28),
        BoardToken(id: 'D1', label: 'X1', type: 'defense', x: 0.50, y: 0.62),
        BoardToken(id: 'D2', label: 'X2', type: 'defense', x: 0.22, y: 0.48),
        BoardToken(id: 'D3', label: 'X3', type: 'defense', x: 0.78, y: 0.48),
        BoardToken(id: 'D4', label: 'X4', type: 'defense', x: 0.33, y: 0.24),
        BoardToken(id: 'D5', label: 'X5', type: 'defense', x: 0.67, y: 0.24),
        BoardToken(id: 'BALL', label: '●', type: 'ball', x: 0.53, y: 0.69),
      ],
    );
  }
}

/// 選択中チームの作戦一覧プロバイダ（ローカルDB監視＋クラウド同期）
final teamTacticsProvider = StreamProvider<List<LocalTactic>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final team = ref.watch(currentTeamProvider);
  if (team == null) return Stream.value([]);

  // バックグラウンドでSupabaseから最新を取得してローカルDBにマージ
  _pullRemoteTactics(db, team.teamId);

  return (db.select(db.localTactics)
        ..where((t) => t.teamId.equals(team.teamId) & t.isDeleted.equals(false))
        ..orderBy([(t) => drift.OrderingTerm.desc(t.updatedAt)]))
      .watch();
});

Future<void> _pullRemoteTactics(AppDatabase db, String teamId) async {
  try {
    final res = await Supabase.instance.client
        .from('tactics')
        .select()
        .eq('team_id', teamId)
        .eq('is_deleted', false);

    for (final row in (res as List)) {
      final id = row['id'] as String;
      final remoteUpdated = DateTime.parse(row['updated_at'] as String);
      final local = await (db.select(db.localTactics)..where((t) => t.id.equals(id))).getSingleOrNull();

      // LWW（Last-Write-Wins）：ローカル未同期変更がなく、リモートの方が新しい場合のみ上書き
      if (local == null || (!local.isDirty && remoteUpdated.isAfter(local.updatedAt))) {
        await db.into(db.localTactics).insertOnConflictUpdate(
              LocalTacticsCompanion.insert(
                id: id,
                teamId: teamId,
                authorId: row['author_id'] as String,
                authorRole: row['author_role'] as String,
                title: row['title'] as String,
                courtType: (row['court_type'] as String?) ?? 'half',
                keyframesJson: drift.Value(jsonEncode(row['keyframes'] ?? [])),
                description: drift.Value((row['description'] as String?) ?? ''),
                aiProvider: drift.Value((row['ai_provider'] as String?) ?? 'manual'),
                isDeleted: const drift.Value(false),
                updatedAt: remoteUpdated,
                isDirty: const drift.Value(false),
              ),
            );
      }
    }
  } catch (_) {
    // オフライン時はローカルDBのみで動作継続
  }
}

/// 作戦の保存（ローカル即時保存 → オンライン同期）
Future<void> saveTactic({
  required AppDatabase db,
  required TeamMembership team,
  String? existingId,
  required String title,
  required String courtType,
  required String description,
  required List<TacticKeyframe> keyframes,
  String aiProvider = 'manual',
}) async {
  final userId = Supabase.instance.client.auth.currentUser!.id;
  final id = existingId ?? const Uuid().v4();
  final now = DateTime.now().toUtc();
  final encodedFrames = jsonEncode(keyframes.map((k) => k.toJson()).toList());

  // 1. ローカルSQLiteへ即座に保存
  await db.into(db.localTactics).insertOnConflictUpdate(
        LocalTacticsCompanion.insert(
          id: id,
          teamId: team.teamId,
          authorId: userId,
          authorRole: team.role,
          title: title,
          courtType: courtType,
          keyframesJson: drift.Value(encodedFrames),
          description: drift.Value(description),
          aiProvider: drift.Value(aiProvider),
          isDeleted: const drift.Value(false),
          updatedAt: now,
          isDirty: const drift.Value(true),
        ),
      );

  // 2. Supabase へ同期試行
  try {
    await Supabase.instance.client.from('tactics').upsert({
      'id': id,
      'team_id': team.teamId,
      'author_id': userId,
      'author_role': team.role,
      'title': title,
      'court_type': courtType,
      'keyframes': keyframes.map((k) => k.toJson()).toList(),
      'description': description,
      'ai_provider': aiProvider,
      'is_deleted': false,
      'updated_at': now.toIso8601String(),
    });

    await (db.update(db.localTactics)..where((t) => t.id.equals(id)))
        .write(const LocalTacticsCompanion(isDirty: drift.Value(false)));
  } catch (_) {
    // オフライン時は isDirty = true のまま保持
  }
}

/// 作戦の論理削除
Future<void> deleteTactic(AppDatabase db, String tacticId) async {
  final now = DateTime.now().toUtc();
  await (db.update(db.localTactics)..where((t) => t.id.equals(tacticId))).write(
    LocalTacticsCompanion(
      isDeleted: const drift.Value(true),
      updatedAt: drift.Value(now),
      isDirty: const drift.Value(true),
    ),
  );

  try {
    await Supabase.instance.client
        .from('tactics')
        .update({'is_deleted': true, 'updated_at': now.toIso8601String()})
        .eq('id', tacticId);
    await (db.update(db.localTactics)..where((t) => t.id.equals(tacticId)))
        .write(const LocalTacticsCompanion(isDirty: drift.Value(false)));
  } catch (_) {}
}
