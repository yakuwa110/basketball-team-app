import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../main.dart';
import '../team/team_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

class AdminTeamSummary {
  final String id;
  final String name;
  final int storageUsedBytes;
  final bool isSuspended;
  final DateTime createdAt;

  const AdminTeamSummary({
    required this.id,
    required this.name,
    required this.storageUsedBytes,
    required this.isSuspended,
    required this.createdAt,
  });

  double get storageUsedMb => storageUsedBytes / (1024 * 1024);
}

final adminAllTeamsProvider = FutureProvider<List<AdminTeamSummary>>((ref) async {
  final res = await Supabase.instance.client
      .from('teams')
      .select('id, name, storage_used_bytes, is_suspended, created_at')
      .order('created_at', ascending: false);

  return (res as List).map((row) {
    return AdminTeamSummary(
      id: row['id'] as String,
      name: row['name'] as String,
      storageUsedBytes: (row['storage_used_bytes'] as num?)?.toInt() ?? 0,
      isSuspended: (row['is_suspended'] as bool?) ?? false,
      createdAt: DateTime.parse(row['created_at'] as String),
    );
  }).toList();
});

/// SCR-13: 運営管理者コンソール（全チーム監視・利用停止切替）
class AdminConsoleScreen extends ConsumerWidget {
  const AdminConsoleScreen({super.key});

  Future<void> _toggleSuspend(BuildContext context, WidgetRef ref, AdminTeamSummary team) async {
    final nextState = !team.isSuspended;
    try {
      await Supabase.instance.client
          .from('teams')
          .update({'is_suspended': nextState})
          .eq('id', team.id);
      ref.invalidate(adminAllTeamsProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('「${team.name}」を${nextState ? "利用停止" : "利用再開"}に設定しました'),
            backgroundColor: nextState ? AppColors.danger : AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('更新に失敗しました: $e'), backgroundColor: AppColors.danger),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teamsAsync = ref.watch(adminAllTeamsProvider);
    final isNarrow = MediaQuery.of(context).size.width < 400;

    return Scaffold(
      appBar: AppBar(
        title: const Text('運営管理者コンソール'),
        actions: [
          IconButton(
            tooltip: '更新',
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(adminAllTeamsProvider),
          ),
          IconButton(
            tooltip: 'ログアウト',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await clearLocalDatabaseCache(ref.read(appDatabaseProvider));
              ref.read(selectedTeamIdProvider.notifier).state = null;
              await Supabase.instance.client.auth.signOut();
              if (context.mounted) context.go('/login');
            },
          ),
        ],
      ),
      body: SafeArea(
        child: teamsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Text('データ取得エラー: $e', textAlign: TextAlign.center),
            ),
          ),
          data: (teams) {
            final totalStorageMb = teams.fold<double>(0, (sum, t) => sum + t.storageUsedMb);
            final suspendedCount = teams.where((t) => t.isSuspended).length;

            return SingleChildScrollView(
              padding: EdgeInsets.all(isNarrow ? 12 : 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final cardWidth = constraints.maxWidth > 680
                              ? (constraints.maxWidth - 24) / 3
                              : (constraints.maxWidth > 440 ? (constraints.maxWidth - 12) / 2 : constraints.maxWidth);
                          return Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              _StatBox(width: cardWidth, label: '登録チーム総数', value: '${teams.length} チーム', color: AppColors.primaryNavy),
                              _StatBox(width: cardWidth, label: '総ストレージ使用量', value: '${totalStorageMb.toStringAsFixed(1)} MB', color: AppColors.secondaryBlue),
                              _StatBox(width: cardWidth, label: '停止中チーム数', value: '$suspendedCount チーム', color: AppColors.danger),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      Card(
                        child: Padding(
                          padding: EdgeInsets.all(isNarrow ? 12 : 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('全登録チーム管理一覧', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 12),
                              if (teams.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.all(24),
                                  child: Center(child: Text('登録されているチームはありません')),
                                )
                              else
                                ListView.separated(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: teams.length,
                                  separatorBuilder: (_, __) => const Divider(height: 1),
                                  itemBuilder: (context, index) {
                                    final t = teams[index];
                                    return ListTile(
                                      contentPadding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                                      leading: CircleAvatar(
                                        backgroundColor: t.isSuspended ? AppColors.danger : AppColors.success,
                                        child: Icon(t.isSuspended ? Icons.block : Icons.check, color: Colors.white),
                                      ),
                                      title: Text(
                                        t.name,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          decoration: t.isSuspended ? TextDecoration.lineThrough : null,
                                        ),
                                      ),
                                      subtitle: Text(
                                        'ストレージ: ${t.storageUsedMb.toStringAsFixed(1)} / 200.0 MB\nステータス: ${t.isSuspended ? "停止中" : "稼働中"}',
                                        style: AppTheme.tabularNumber(fontSize: 12, color: AppColors.textMuted),
                                      ),
                                      trailing: Switch(
                                        value: !t.isSuspended,
                                        activeThumbColor: AppColors.success,
                                        onChanged: (_) => _toggleSuspend(context, ref, t),
                                      ),
                                    );
                                  },
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final double width;
  final String label;
  final String value;
  final Color color;

  const _StatBox({required this.width, required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
              const SizedBox(height: 6),
              Text(value, style: AppTheme.tabularNumber(fontSize: 20, color: color)),
            ],
          ),
        ),
      ),
    );
  }
}
