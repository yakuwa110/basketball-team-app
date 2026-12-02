import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'package:drift/drift.dart' as drift;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../core/database/app_database.dart';
import '../../main.dart';
import '../team/team_provider.dart';

const List<String> kPracticeCategories = [
  'ウォーミングアップ',
  'シュート',
  'ドリブル・ハンドリング',
  '1on1・対人',
  'チーム戦術',
  'ディフェンス',
  'フィジカル・その他',
];

/// カンマ区切り保存されたカテゴリ文字列をリストへ変換（既存単一データとも完全互換）
List<String> parsePracticeCategories(String rawCategory) {
  final list = rawCategory
      .split(',')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();
  return list.isEmpty ? ['チーム戦術'] : list;
}

/// 複数カテゴリリストを保存用文字列へ変換
String encodePracticeCategories(Iterable<String> categories) {
  final cleaned = categories
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toSet()
      .toList();
  return cleaned.isEmpty ? 'チーム戦術' : cleaned.join(',');
}

class ScheduleMenuItem {
  final String itemId;
  final String? menuId;
  final String title;
  final List<String> categories;
  final int durationMin;
  final String? linkedTacticId;
  final String note;

  const ScheduleMenuItem({
    required this.itemId,
    this.menuId,
    required this.title,
    required this.categories,
    required this.durationMin,
    this.linkedTacticId,
    this.note = '',
  });

  String get categoryLabel => categories.join(' ・ ');

  Map<String, dynamic> toJson() => {
        'itemId': itemId,
        'menuId': menuId,
        'title': title,
        'categories': categories,
        'category': encodePracticeCategories(categories),
        'durationMin': durationMin,
        'linkedTacticId': linkedTacticId,
        'note': note,
      };

  factory ScheduleMenuItem.fromJson(Map<String, dynamic> json) {
    List<String> cats;
    if (json['categories'] is List) {
      cats = (json['categories'] as List).map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
    } else {
      cats = parsePracticeCategories((json['category'] as String?) ?? 'チーム戦術');
    }
    if (cats.isEmpty) cats = ['チーム戦術'];

    return ScheduleMenuItem(
      itemId: (json['itemId'] as String?) ?? const Uuid().v4(),
      menuId: json['menuId'] as String?,
      title: (json['title'] as String?) ?? '無題メニュー',
      categories: cats,
      durationMin: (json['durationMin'] as num?)?.toInt() ?? 15,
      linkedTacticId: json['linkedTacticId'] as String?,
      note: (json['note'] as String?) ?? '',
    );
  }

  static List<ScheduleMenuItem> decodeList(String jsonStr) {
    try {
      final raw = jsonDecode(jsonStr) as List;
      return raw.map((e) => ScheduleMenuItem.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  static String encodeList(List<ScheduleMenuItem> items) {
    return jsonEncode(items.map((e) => e.toJson()).toList());
  }
}

// ============================================================================
// Riverpod StreamProviders（ローカルDrift監視 + バックグラウンドSupabase同期）
// ============================================================================

bool _isSyncingPracticeMenus = false;
DateTime? _lastPracticeMenusSyncAt;
bool _isSyncingPracticeSchedules = false;
DateTime? _lastPracticeSchedulesSyncAt;

final teamPracticeMenusProvider = StreamProvider<List<LocalPracticeMenusData>>((ref) {
  final team = ref.watch(currentTeamProvider);
  if (team == null) return Stream.value([]);

  final db = ref.watch(appDatabaseProvider);
  syncPracticeMenusWithSupabase(db, team.teamId);

  final client = Supabase.instance.client;
  final channel = client
      .channel('public:practice_menus:team_${team.teamId}')
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'practice_menus',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'team_id',
          value: team.teamId,
        ),
        callback: (payload) {
          final currentUid = client.auth.currentUser?.id;
          final authorId = payload.newRecord['author_id'] as String?;
          if (authorId != null && authorId == currentUid) return;
          syncPracticeMenusWithSupabase(db, team.teamId);
        },
      )
      .subscribe();

  ref.onDispose(() {
    client.removeChannel(channel);
  });

  return (db.select(db.localPracticeMenus)
        ..where((t) => t.teamId.equals(team.teamId) & t.isDeleted.equals(false))
        ..orderBy([(t) => drift.OrderingTerm.desc(t.updatedAt)]))
      .watch();
});

final teamPracticeSchedulesProvider = StreamProvider<List<LocalPracticeSchedule>>((ref) {
  final team = ref.watch(currentTeamProvider);
  if (team == null) return Stream.value([]);

  final db = ref.watch(appDatabaseProvider);
  syncPracticeSchedulesWithSupabase(db, team.teamId);

  final client = Supabase.instance.client;
  final channel = client
      .channel('public:practice_schedules:team_${team.teamId}')
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'practice_schedules',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'team_id',
          value: team.teamId,
        ),
        callback: (payload) {
          final currentUid = client.auth.currentUser?.id;
          final authorId = payload.newRecord['author_id'] as String?;
          if (authorId != null && authorId == currentUid) return;
          syncPracticeSchedulesWithSupabase(db, team.teamId);
        },
      )
      .subscribe();

  ref.onDispose(() {
    client.removeChannel(channel);
  });

  return (db.select(db.localPracticeSchedules)
        ..where((t) => t.teamId.equals(team.teamId) & t.isDeleted.equals(false))
        ..orderBy([(t) => drift.OrderingTerm.desc(t.targetDate)]))
      .watch();
});

// ============================================================================
// 双方向 LWW（Last-Write-Wins）同期処理
// ============================================================================

Future<void> syncPracticeMenusWithSupabase(AppDatabase db, String teamId) async {
  final client = Supabase.instance.client;
  if (client.auth.currentUser == null) return;
  if (_isSyncingPracticeMenus) return;

  final nowCheck = DateTime.now();
  if (_lastPracticeMenusSyncAt != null && nowCheck.difference(_lastPracticeMenusSyncAt!).inMilliseconds < 800) {
    return;
  }

  _isSyncingPracticeMenus = true;
  _lastPracticeMenusSyncAt = nowCheck;

  try {
    final dirtyRows = await (db.select(db.localPracticeMenus)
          ..where((t) => t.teamId.equals(teamId) & t.isDirty.equals(true)))
        .get();

    for (final row in dirtyRows) {
      await client.from('practice_menus').upsert({
        'id': row.id,
        'team_id': row.teamId,
        'author_id': row.authorId,
        'author_role': row.authorRole,
        'title': row.title,
        'category': row.category,
        'required_players': row.requiredPlayers,
        'memo': row.memo,
        'duration_min': row.durationMin,
        'court_count': row.courtCount,
        'linked_tactic_id': row.linkedTacticId,
        'is_deleted': row.isDeleted,
        'updated_at': row.updatedAt.toUtc().toIso8601String(),
      });
      await (db.update(db.localPracticeMenus)..where((t) => t.id.equals(row.id)))
          .write(const LocalPracticeMenusCompanion(isDirty: drift.Value(false)));
    }

    final remoteList = await client
        .from('practice_menus')
        .select()
        .eq('team_id', teamId);

    for (final row in (remoteList as List)) {
      final id = row['id'] as String;
      final remoteUpdated = DateTime.parse(row['updated_at'] as String).toUtc();
      final isDeleted = (row['is_deleted'] as bool?) ?? false;
      final local = await (db.select(db.localPracticeMenus)..where((t) => t.id.equals(id)))
          .getSingleOrNull();

      if (local == null || (!local.isDirty && remoteUpdated.isAfter(local.updatedAt.toUtc()))) {
        await db.into(db.localPracticeMenus).insertOnConflictUpdate(
              LocalPracticeMenusCompanion.insert(
                id: id,
                teamId: teamId,
                authorId: row['author_id'] as String,
                authorRole: row['author_role'] as String,
                title: row['title'] as String,
                category: (row['category'] as String?) ?? 'チーム戦術',
                requiredPlayers: drift.Value((row['required_players'] as num?)?.toInt() ?? 1),
                memo: drift.Value((row['memo'] as String?) ?? ''),
                durationMin: drift.Value((row['duration_min'] as num?)?.toInt()),
                courtCount: drift.Value((row['court_count'] as num?)?.toInt()),
                linkedTacticId: drift.Value(row['linked_tactic_id'] as String?),
                isDeleted: drift.Value(isDeleted),
                updatedAt: remoteUpdated,
                isDirty: const drift.Value(false),
              ),
            );
      }
    }
  } catch (e) {
    debugPrint('syncPracticeMenusWithSupabase error: $e');
  } finally {
    _isSyncingPracticeMenus = false;
  }
}

Future<void> syncPracticeSchedulesWithSupabase(AppDatabase db, String teamId) async {
  final client = Supabase.instance.client;
  if (client.auth.currentUser == null) return;
  if (_isSyncingPracticeSchedules) return;

  final nowCheck = DateTime.now();
  if (_lastPracticeSchedulesSyncAt != null && nowCheck.difference(_lastPracticeSchedulesSyncAt!).inMilliseconds < 800) {
    return;
  }

  _isSyncingPracticeSchedules = true;
  _lastPracticeSchedulesSyncAt = nowCheck;

  try {
    final dirtyRows = await (db.select(db.localPracticeSchedules)
          ..where((t) => t.teamId.equals(teamId) & t.isDirty.equals(true)))
        .get();

    for (final row in dirtyRows) {
      final dateOnly = row.targetDate.toUtc().toIso8601String().split('T').first;
      await client.from('practice_schedules').upsert({
        'id': row.id,
        'team_id': row.teamId,
        'author_id': row.authorId,
        'author_role': row.authorRole,
        'target_date': dateOnly,
        'title': row.title,
        'items_json': jsonDecode(row.itemsJson),
        'is_deleted': row.isDeleted,
        'updated_at': row.updatedAt.toUtc().toIso8601String(),
      });
      await (db.update(db.localPracticeSchedules)..where((t) => t.id.equals(row.id)))
          .write(const LocalPracticeSchedulesCompanion(isDirty: drift.Value(false)));
    }

    final remoteList = await client
        .from('practice_schedules')
        .select()
        .eq('team_id', teamId);

    for (final row in (remoteList as List)) {
      final id = row['id'] as String;
      final remoteUpdated = DateTime.parse(row['updated_at'] as String).toUtc();
      final isDeleted = (row['is_deleted'] as bool?) ?? false;
      final local = await (db.select(db.localPracticeSchedules)..where((t) => t.id.equals(id)))
          .getSingleOrNull();

      if (local == null || (!local.isDirty && remoteUpdated.isAfter(local.updatedAt.toUtc()))) {
        await db.into(db.localPracticeSchedules).insertOnConflictUpdate(
              LocalPracticeSchedulesCompanion.insert(
                id: id,
                teamId: teamId,
                authorId: row['author_id'] as String,
                authorRole: row['author_role'] as String,
                targetDate: DateTime.parse(row['target_date'] as String).toUtc(),
                title: row['title'] as String,
                itemsJson: drift.Value(jsonEncode(row['items_json'] ?? row['items'] ?? [])),
                isDeleted: drift.Value(isDeleted),
                updatedAt: remoteUpdated,
                isDirty: const drift.Value(false),
              ),
            );
      }
    }
  } catch (e) {
    debugPrint('syncPracticeSchedulesWithSupabase error: $e');
  } finally {
    _isSyncingPracticeSchedules = false;
  }
}

// ============================================================================
// CRUD ヘルパー（練習メニュー）
// ============================================================================

Future<void> savePracticeMenu({
  required AppDatabase db,
  required TeamMembership team,
  String? existingId,
  required String title,
  required List<String> categories,
  required int requiredPlayers,
  required String memo,
  int? durationMin,
  int? courtCount,
  String? linkedTacticId,
}) async {
  final userId = Supabase.instance.client.auth.currentUser!.id;
  final id = existingId ?? const Uuid().v4();
  final now = DateTime.now().toUtc();
  final encodedCategory = encodePracticeCategories(categories);

  await db.into(db.localPracticeMenus).insertOnConflictUpdate(
        LocalPracticeMenusCompanion.insert(
          id: id,
          teamId: team.teamId,
          authorId: userId,
          authorRole: team.role,
          title: title,
          category: encodedCategory,
          requiredPlayers: drift.Value(requiredPlayers),
          memo: drift.Value(memo),
          durationMin: drift.Value(durationMin),
          courtCount: drift.Value(courtCount),
          linkedTacticId: drift.Value(linkedTacticId),
          isDeleted: const drift.Value(false),
          updatedAt: now,
          isDirty: const drift.Value(true),
        ),
      );

  try {
    await Supabase.instance.client.from('practice_menus').upsert({
      'id': id,
      'team_id': team.teamId,
      'author_id': userId,
      'author_role': team.role,
      'title': title,
      'category': encodedCategory,
      'required_players': requiredPlayers,
      'memo': memo,
      'duration_min': durationMin,
      'court_count': courtCount,
      'linked_tactic_id': linkedTacticId,
      'is_deleted': false,
      'updated_at': now.toIso8601String(),
    });
    await (db.update(db.localPracticeMenus)..where((t) => t.id.equals(id)))
        .write(const LocalPracticeMenusCompanion(isDirty: drift.Value(false)));
  } catch (_) {}
}

Future<void> deletePracticeMenu(AppDatabase db, String menuId) async {
  final now = DateTime.now().toUtc();
  await (db.update(db.localPracticeMenus)..where((t) => t.id.equals(menuId))).write(
    LocalPracticeMenusCompanion(
      isDeleted: const drift.Value(true),
      updatedAt: drift.Value(now),
      isDirty: const drift.Value(true),
    ),
  );
  try {
    await Supabase.instance.client
        .from('practice_menus')
        .update({'is_deleted': true, 'updated_at': now.toIso8601String()})
        .eq('id', menuId);
    await (db.update(db.localPracticeMenus)..where((t) => t.id.equals(menuId)))
        .write(const LocalPracticeMenusCompanion(isDirty: drift.Value(false)));
  } catch (_) {}
}

// ============================================================================
// CRUD ヘルパー（練習日程・タイムテーブル）
// ============================================================================

Future<void> savePracticeSchedule({
  required AppDatabase db,
  required TeamMembership team,
  String? existingId,
  required DateTime targetDate,
  required String title,
  required List<ScheduleMenuItem> items,
}) async {
  final userId = Supabase.instance.client.auth.currentUser!.id;
  final id = existingId ?? const Uuid().v4();
  final now = DateTime.now().toUtc();
  final encoded = ScheduleMenuItem.encodeList(items);

  await db.into(db.localPracticeSchedules).insertOnConflictUpdate(
        LocalPracticeSchedulesCompanion.insert(
          id: id,
          teamId: team.teamId,
          authorId: userId,
          authorRole: team.role,
          targetDate: targetDate.toUtc(),
          title: title,
          itemsJson: drift.Value(encoded),
          isDeleted: const drift.Value(false),
          updatedAt: now,
          isDirty: const drift.Value(true),
        ),
      );

  try {
    await Supabase.instance.client.from('practice_schedules').upsert({
      'id': id,
      'team_id': team.teamId,
      'author_id': userId,
      'author_role': team.role,
      'target_date': targetDate.toUtc().toIso8601String().split('T').first,
      'title': title,
      'items_json': items.map((e) => e.toJson()).toList(),
      'is_deleted': false,
      'updated_at': now.toIso8601String(),
    });
    await (db.update(db.localPracticeSchedules)..where((t) => t.id.equals(id)))
        .write(const LocalPracticeSchedulesCompanion(isDirty: drift.Value(false)));
  } catch (_) {}
}

Future<void> deletePracticeSchedule(AppDatabase db, String scheduleId) async {
  final now = DateTime.now().toUtc();
  await (db.update(db.localPracticeSchedules)..where((t) => t.id.equals(scheduleId))).write(
    LocalPracticeSchedulesCompanion(
      isDeleted: const drift.Value(true),
      updatedAt: drift.Value(now),
      isDirty: const drift.Value(true),
    ),
  );
  try {
    await Supabase.instance.client
        .from('practice_schedules')
        .update({'is_deleted': true, 'updated_at': now.toIso8601String()})
        .eq('id', scheduleId);
    await (db.update(db.localPracticeSchedules)..where((t) => t.id.equals(scheduleId)))
        .write(const LocalPracticeSchedulesCompanion(isDirty: drift.Value(false)));
  } catch (_) {}
}
