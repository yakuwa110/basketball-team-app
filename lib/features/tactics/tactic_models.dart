import 'dart:convert';
import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../core/database/app_database.dart';
import '../../main.dart';
import '../team/team_provider.dart';

/// コート上の駒（オフェンス1〜5、ディフェンスX1〜X5）
class BoardToken {
  final String id; // 'O1'..'O5', 'D1'..'D5'
  final String label;
  final String type; // 'offense' | 'defense'
  final double x; // 0.0 〜 1.0 の正規化座標
  final double y; // 0.0 〜 1.0 の正規化座標
  final bool visible;

  const BoardToken({
    required this.id,
    required this.label,
    required this.type,
    required this.x,
    required this.y,
    this.visible = true,
  });

  BoardToken copyWith({String? label, double? x, double? y, bool? visible}) {
    return BoardToken(
      id: id,
      label: label ?? this.label,
      type: type,
      x: (x ?? this.x).clamp(0.03, 0.97),
      y: (y ?? this.y).clamp(0.03, 0.97),
      visible: visible ?? this.visible,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'type': type,
        'x': x,
        'y': y,
        'visible': visible,
      };

  factory BoardToken.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String;
    final rawType = (json['type'] as String?) ?? 'offense';
    return BoardToken(
      id: id,
      label: (json['label'] as String?) ?? id,
      type: rawType,
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
      visible: (json['visible'] as bool?) ?? true,
    );
  }
}

/// 描画ライン（パス・ドリブル・カッティング・スクリーン・フリーハンド + 曲線制御点対応）
class BoardStroke {
  final String id;
  final String lineType; // 'pass' | 'dribble' | 'cut' | 'screen' | 'freehand'
  final String colorHex; // 'default' | 'red' | 'blue'
  final List<Offset> points;
  final Offset? controlPoint; // 2点間ベジェ曲線の制御点（ラウンドカット・フレア用）
  final String? linkedTokenId; // 自動生成矢印と紐づくコマID（アニメーション曲線補間用）

  const BoardStroke({
    required this.id,
    required this.lineType,
    this.colorHex = 'default',
    required this.points,
    this.controlPoint,
    this.linkedTokenId,
  });

  BoardStroke copyWith({Offset? controlPoint, List<Offset>? points}) {
    return BoardStroke(
      id: id,
      lineType: lineType,
      colorHex: colorHex,
      points: points ?? this.points,
      controlPoint: controlPoint ?? this.controlPoint,
      linkedTokenId: linkedTokenId,
    );
  }

  /// ベジェ曲線の頂点（t=0.5上の曲線ピーク位置：カーブ調整ハンドルの表示座標）
  Offset? resolveHandlePosition() {
    if (controlPoint == null || points.length < 2) return null;
    return evaluateQuadraticBezier(points.first, controlPoint!, points.last, 0.5);
  }

  /// ハンドル座標（t=0.5地点）を直接ドラッグした位置から、逆算したベジェ制御点を求める
  static Offset controlPointFromPeak(Offset p0, Offset peak, Offset p2) {
    return Offset(
      (2 * peak.dx - 0.5 * (p0.dx + p2.dx)).clamp(0.01, 0.99),
      (2 * peak.dy - 0.5 * (p0.dy + p2.dy)).clamp(0.01, 0.99),
    );
  }

  static Offset evaluateQuadraticBezier(Offset p0, Offset p1, Offset p2, double t) {
    final u = 1.0 - t;
    return Offset(
      u * u * p0.dx + 2 * u * t * p1.dx + t * t * p2.dx,
      u * u * p0.dy + 2 * u * t * p1.dy + t * t * p2.dy,
    );
  }

  /// 曲線を含めた表示用ポリライン点をサンプリング生成
  List<Offset> sampleCurvePoints({int segments = 24}) {
    if (controlPoint != null && points.length >= 2) {
      final p0 = points.first;
      final p2 = points.last;
      return List.generate(segments + 1, (i) => evaluateQuadraticBezier(p0, controlPoint!, p2, i / segments));
    }
    return points;
  }

  Color resolveColor() {
    if (colorHex == 'red') return const Color(0xFFDC2626);
    if (colorHex == 'blue') return const Color(0xFF2563EB);
    switch (lineType) {
      case 'pass':
        return const Color(0xFF1E3A8A);
      case 'dribble':
        return const Color(0xFFEA580C);
      case 'cut':
        return const Color(0xFF111827);
      case 'screen':
        return const Color(0xFF0F766E);
      case 'freehand':
      default:
        return const Color(0xFFDC2626);
    }
  }

  bool isNear(Offset target, {double threshold = 0.035}) {
    final sampled = sampleCurvePoints(segments: 16);
    if (sampled.isEmpty) return false;
    for (int i = 0; i < sampled.length; i++) {
      if ((sampled[i] - target).distance <= threshold) return true;
      if (i < sampled.length - 1) {
        final d = distToSegment(target, sampled[i], sampled[i + 1]);
        if (d <= threshold) return true;
      }
    }
    return false;
  }

  static double distToSegment(Offset p, Offset v, Offset w) {
    final l2 = (v - w).distanceSquared;
    if (l2 == 0) return (p - v).distance;
    final t = (((p.dx - v.dx) * (w.dx - v.dx) + (p.dy - v.dy) * (w.dy - v.dy)) / l2).clamp(0.0, 1.0);
    final proj = Offset(v.dx + t * (w.dx - v.dx), v.dy + t * (w.dy - v.dy));
    return (p - proj).distance;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'lineType': lineType,
        'colorHex': colorHex,
        'points': points.map((p) => {'x': p.dx, 'y': p.dy}).toList(),
        if (controlPoint != null) 'controlPoint': {'x': controlPoint!.dx, 'y': controlPoint!.dy},
        if (linkedTokenId != null) 'linkedTokenId': linkedTokenId,
      };

  factory BoardStroke.fromJson(Map<String, dynamic> json) {
    final pts = (json['points'] as List? ?? []).map((p) {
      return Offset((p['x'] as num).toDouble(), (p['y'] as num).toDouble());
    }).toList();
    Offset? cp;
    if (json['controlPoint'] is Map) {
      final c = json['controlPoint'] as Map<String, dynamic>;
      cp = Offset((c['x'] as num).toDouble(), (c['y'] as num).toDouble());
    }
    return BoardStroke(
      id: (json['id'] as String?) ?? const Uuid().v4(),
      lineType: (json['lineType'] as String?) ?? 'cut',
      colorHex: (json['colorHex'] as String?) ?? 'default',
      points: pts,
      controlPoint: cp,
      linkedTokenId: json['linkedTokenId'] as String?,
    );
  }
}

/// 1コマ（キーフレーム）のデータ
class TacticKeyframe {
  final int stepIndex;
  final String note;
  final String? ballHolderId;
  final Offset? freeBallPos;
  final Map<String, String> defenseAssignments; // {'D1': 'O1', 'D2': 'O2', ...}
  final List<BoardToken> tokens;
  final List<BoardStroke> strokes;

  const TacticKeyframe({
    required this.stepIndex,
    this.note = '',
    this.ballHolderId = 'O1',
    this.freeBallPos,
    this.defenseAssignments = const {
      'D1': 'O1',
      'D2': 'O2',
      'D3': 'O3',
      'D4': 'O4',
      'D5': 'O5',
    },
    required this.tokens,
    this.strokes = const [],
  });

  Offset resolveBallPosition() {
    if (ballHolderId != null) {
      final holder = tokens.where((t) => t.id == ballHolderId && t.visible).firstOrNull;
      if (holder != null) {
        return Offset((holder.x + 0.024).clamp(0.03, 0.97), (holder.y + 0.024).clamp(0.03, 0.97));
      }
    }
    if (freeBallPos != null) return freeBallPos!;
    final firstVisible = tokens.where((t) => t.type == 'offense' && t.visible).firstOrNull;
    if (firstVisible != null) {
      return Offset((firstVisible.x + 0.024).clamp(0.03, 0.97), (firstVisible.y + 0.024).clamp(0.03, 0.97));
    }
    return const Offset(0.5, 0.5);
  }

  TacticKeyframe copyWith({
    int? stepIndex,
    String? note,
    String? ballHolderId,
    bool clearBallHolder = false,
    Offset? freeBallPos,
    Map<String, String>? defenseAssignments,
    List<BoardToken>? tokens,
    List<BoardStroke>? strokes,
  }) {
    return TacticKeyframe(
      stepIndex: stepIndex ?? this.stepIndex,
      note: note ?? this.note,
      ballHolderId: clearBallHolder ? null : (ballHolderId ?? this.ballHolderId),
      freeBallPos: freeBallPos ?? this.freeBallPos,
      defenseAssignments: defenseAssignments ?? this.defenseAssignments,
      tokens: tokens ?? this.tokens,
      strokes: strokes ?? this.strokes,
    );
  }

  Map<String, dynamic> toJson() => {
        'stepIndex': stepIndex,
        'note': note,
        'ballHolderId': ballHolderId,
        if (freeBallPos != null) 'freeBallPos': {'x': freeBallPos!.dx, 'y': freeBallPos!.dy},
        'defenseAssignments': defenseAssignments,
        'tokens': tokens.map((t) => t.toJson()).toList(),
        'strokes': strokes.map((s) => s.toJson()).toList(),
      };

  factory TacticKeyframe.fromJson(Map<String, dynamic> json) {
    final rawTokens = (json['tokens'] as List? ?? [])
        .map((t) => BoardToken.fromJson(t as Map<String, dynamic>))
        .toList();

    final legacyBall = rawTokens.where((t) => t.id == 'BALL').firstOrNull;
    final playerTokens = rawTokens.where((t) => t.id != 'BALL').toList();

    String? holderId = json['ballHolderId'] as String?;
    Offset? freePos;
    if (json['freeBallPos'] is Map) {
      final fb = json['freeBallPos'] as Map<String, dynamic>;
      freePos = Offset((fb['x'] as num).toDouble(), (fb['y'] as num).toDouble());
    } else if (holderId == null && legacyBall != null) {
      freePos = Offset(legacyBall.x, legacyBall.y);
      double bestDist = 0.08;
      for (final p in playerTokens.where((t) => t.type == 'offense')) {
        final d = Offset(p.x - legacyBall.x, p.y - legacyBall.y).distance;
        if (d < bestDist) {
          bestDist = d;
          holderId = p.id;
        }
      }
    }

    final rawAssign = json['defenseAssignments'];
    final assignments = rawAssign is Map
        ? rawAssign.map((k, v) => MapEntry(k.toString(), v.toString()))
        : const {'D1': 'O1', 'D2': 'O2', 'D3': 'O3', 'D4': 'O4', 'D5': 'O5'};

    return TacticKeyframe(
      stepIndex: (json['stepIndex'] as num?)?.toInt() ?? 0,
      note: (json['note'] as String?) ?? '',
      ballHolderId: holderId,
      freeBallPos: freePos,
      defenseAssignments: assignments,
      tokens: playerTokens,
      strokes: (json['strokes'] as List? ?? [])
          .map((s) => BoardStroke.fromJson(s as Map<String, dynamic>))
          .toList(),
    );
  }

  /// 初期配置（5on5・ハーフ：上エンドライン攻め / オール：右エンドライン攻め）
  static TacticKeyframe initial({String courtType = 'half'}) {
    if (courtType == 'full') {
      return const TacticKeyframe(
        stepIndex: 0,
        note: '初期配置',
        ballHolderId: 'O1',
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
        ],
      );
    }
    return const TacticKeyframe(
      stepIndex: 0,
      note: '初期配置',
      ballHolderId: 'O1',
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
      ],
    );
  }
}

final teamTacticsProvider = StreamProvider<List<LocalTactic>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final team = ref.watch(currentTeamProvider);
  if (team == null) return Stream.value([]);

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

      if (local == null || (!local.isDirty && remoteUpdated.isAfter(local.updatedAt))) {
        await db.into(db.localTactics).insertOnConflictUpdate(
              LocalTacticsCompanion.insert(
                id: id,
                teamId: teamId,
                authorId: row['author_id'] as String,
                authorRole: row['author_role'] as String,
                title: row['title'] as String,
                courtType: (row['court_type'] as String?) ?? 'half',
                keyframesJson: drift.Value(jsonEncode(row['keyframes_json'] ?? row['keyframes'] ?? [])),
                description: drift.Value((row['description'] as String?) ?? ''),
                aiProvider: drift.Value((row['ai_provider'] as String?) ?? 'manual'),
                isDeleted: const drift.Value(false),
                updatedAt: remoteUpdated,
                isDirty: const drift.Value(false),
              ),
            );
      }
    }
  } catch (_) {}
}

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

  try {
    await Supabase.instance.client.from('tactics').upsert({
      'id': id,
      'team_id': team.teamId,
      'author_id': userId,
      'author_role': team.role,
      'title': title,
      'court_type': courtType,
      'keyframes_json': keyframes.map((k) => k.toJson()).toList(),
      'description': description,
      'ai_provider': aiProvider,
      'is_deleted': false,
      'updated_at': now.toIso8601String(),
    });

    await (db.update(db.localTactics)..where((t) => t.id.equals(id)))
        .write(const LocalTacticsCompanion(isDirty: drift.Value(false)));
  } catch (_) {}
}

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
