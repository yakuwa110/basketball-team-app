import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/database/app_database.dart';

class TeamMembership {
  final String teamId;
  final String teamName;
  final String role; // 'coach' | 'assistant_coach' | 'manager' | 'player'
  final bool canCreateContent;
  final int? uniformNumber;
  final int storageUsedBytes;

  const TeamMembership({
    required this.teamId,
    required this.teamName,
    required this.role,
    required this.canCreateContent,
    this.uniformNumber,
    required this.storageUsedBytes,
  });

  /// 監督（チーム作成者・全管理権限）
  bool get isHeadCoach => role == 'coach';

  /// 既存コード互換用（チーム全体管理権限を持つ監督）
  bool get isCoach => role == 'coach';

  /// 監督またはコーチ（ロール設定・背番号設定の権限保持者）
  bool get canManageRoster => role == 'coach' || role == 'assistant_coach';

  /// スタッフ陣（監督・コーチ・マネージャー：背番号および個人スタッツ対象外）
  bool get isStaff =>
      role == 'coach' || role == 'assistant_coach' || role == 'manager';

  /// 選手（プレイヤー：背番号および個人スタッツ対象）
  bool get isPlayer => role == 'player';

  /// コンテンツ作成・編集権限（監督・コーチ・マネージャーは標準で有効）
  bool get hasCreatePermission => isStaff || canCreateContent;

  String get roleDisplayLabel {
    switch (role) {
      case 'coach':
        return '監督（全権限）';
      case 'assistant_coach':
        return 'コーチ';
      case 'manager':
        return 'マネージャー';
      case 'player':
      default:
        return canCreateContent ? 'プレイヤー（作成権限あり）' : 'プレイヤー（閲覧・動画投稿）';
    }
  }

  double get storageUsedMb => storageUsedBytes / (1024 * 1024);
}

final isOfflineProvider = StreamProvider<bool>((ref) {
  return Connectivity().onConnectivityChanged.map((results) {
    return results.every((r) => r == ConnectivityResult.none);
  });
});

/// 現在ログイン中のユーザーIDを監視（アカウント切替時に依存Providerを自動再構築）
final authUserIdProvider = StreamProvider<String?>((ref) async* {
  final auth = Supabase.instance.client.auth;
  yield auth.currentUser?.id;
  await for (final state in auth.onAuthStateChange) {
    yield state.session?.user.id;
  }
});

/// ローカルSQLiteの全キャッシュテーブルをクリア（ログアウト・別アカウント切替時に実行）
Future<void> clearLocalDatabaseCache(AppDatabase db) async {
  await db.delete(db.localTactics).go();
  await db.delete(db.localPracticeMenus).go();
  await db.delete(db.localPracticeSchedules).go();
  await db.delete(db.localVideos).go();
  await db.delete(db.localGames).go();
}

final userTeamsProvider = FutureProvider<List<TeamMembership>>((ref) async {
  final uid = ref.watch(authUserIdProvider).valueOrNull ??
      Supabase.instance.client.auth.currentUser?.id;
  if (uid == null) return [];

  final client = Supabase.instance.client;
  final response = await client
      .from('team_members')
      .select(
          'team_id, role, can_create_content, uniform_number, teams!inner(id, name, storage_used_bytes, is_suspended)')
      .eq('user_id', uid)
      .eq('teams.is_suspended', false)
      .order('joined_at', ascending: true);

  final list = (response as List).map((row) {
    final team = row['teams'] as Map<String, dynamic>;
    return TeamMembership(
      teamId: row['team_id'] as String,
      teamName: team['name'] as String,
      role: row['role'] as String,
      canCreateContent: (row['can_create_content'] as bool?) ?? false,
      uniformNumber: row['uniform_number'] as int?,
      storageUsedBytes: (team['storage_used_bytes'] as num?)?.toInt() ?? 0,
    );
  }).toList();

  final currentId = ref.read(selectedTeamIdProvider);
  if (list.isEmpty) {
    if (currentId != null) {
      Future.microtask(
          () => ref.read(selectedTeamIdProvider.notifier).state = null);
    }
  } else if (currentId == null || !list.any((t) => t.teamId == currentId)) {
    Future.microtask(() {
      ref.read(selectedTeamIdProvider.notifier).state = list.first.teamId;
    });
  }
  return list;
});

final selectedTeamIdProvider = StateProvider<String?>((ref) {
  ref.watch(authUserIdProvider);
  return null;
});

final currentTeamProvider = Provider<TeamMembership?>((ref) {
  final teamsAsync = ref.watch(userTeamsProvider);
  final selectedId = ref.watch(selectedTeamIdProvider);

  return teamsAsync.maybeWhen(
    data: (teams) {
      if (teams.isEmpty) return null;
      if (selectedId == null) return teams.first;
      return teams.firstWhere((t) => t.teamId == selectedId,
          orElse: () => teams.first);
    },
    orElse: () => null,
  );
});
