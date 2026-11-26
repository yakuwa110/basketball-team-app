import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TeamMembership {
  final String teamId;
  final String teamName;
  final String role;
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

  bool get isCoach => role == 'coach';
  bool get hasCreatePermission => role == 'coach' || canCreateContent;
  double get storageUsedMb => storageUsedBytes / (1024 * 1024);
}

final isOfflineProvider = StreamProvider<bool>((ref) {
  return Connectivity().onConnectivityChanged.map((results) {
    return results.every((r) => r == ConnectivityResult.none);
  });
});

final userTeamsProvider = FutureProvider<List<TeamMembership>>((ref) async {
  final client = Supabase.instance.client;
  final user = client.auth.currentUser;
  if (user == null) return [];

  final response = await client
      .from('team_members')
      .select('team_id, role, can_create_content, uniform_number, teams!inner(id, name, storage_used_bytes, is_suspended)')
      .eq('user_id', user.id)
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
  if (list.isNotEmpty && (currentId == null || !list.any((t) => t.teamId == currentId))) {
    Future.microtask(() {
      ref.read(selectedTeamIdProvider.notifier).state = list.first.teamId;
    });
  }
  return list;
});

final selectedTeamIdProvider = StateProvider<String?>((ref) => null);

final currentTeamProvider = Provider<TeamMembership?>((ref) {
  final teamsAsync = ref.watch(userTeamsProvider);
  final selectedId = ref.watch(selectedTeamIdProvider);

  return teamsAsync.maybeWhen(
    data: (teams) {
      if (teams.isEmpty) return null;
      if (selectedId == null) return teams.first;
      return teams.firstWhere((t) => t.teamId == selectedId, orElse: () => teams.first);
    },
    orElse: () => null,
  );
});
