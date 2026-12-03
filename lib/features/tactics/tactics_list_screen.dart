import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_colors.dart';
import '../../main.dart';
import '../team/team_provider.dart';
import 'tactic_models.dart';

/// SCR-04: 作戦板一覧画面
class TacticsListScreen extends ConsumerWidget {
  const TacticsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tacticsAsync = ref.watch(teamTacticsProvider);
    final currentTeam = ref.watch(currentTeamProvider);
    final canEdit = currentTeam?.hasCreatePermission ?? false;
    final isNarrow = MediaQuery.of(context).size.width < 400;

    return Scaffold(
      appBar: AppBar(
        title: Text(isNarrow ? '作戦板' : '作戦板（Tactical Board）'),
        actions: [
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            onPressed: () => context.push('/tactics/editor?quick=1'),
            icon: const Icon(Icons.bolt, color: AppColors.accentOrange, size: 20),
            label: Text(isNarrow ? 'ボード' : 'ホワイトボード', style: const TextStyle(fontSize: 13)),
          ),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: canEdit
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.accentOrange,
              foregroundColor: Colors.white,
              onPressed: () => context.push('/tactics/editor'),
              icon: const Icon(Icons.add),
              label: const Text('新規作戦を作成'),
            )
          : null,
      body: SafeArea(
        child: tacticsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Text('作戦データの読み込みに失敗しました: $e', textAlign: TextAlign.center),
            ),
          ),
          data: (tactics) {
            if (tactics.isEmpty) {
              return Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 96),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.edit_location_alt_outlined, size: 64, color: AppColors.textMuted),
                      const SizedBox(height: 12),
                      const Text('まだ作戦が登録されていません', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Text(
                        canEdit
                            ? '右下の「新規作戦を作成」または右上の「ホワイトボード」からすぐに作戦を描けます。'
                            : '監督または権限を持つメンバーが作戦を作成するとここに表示されます。',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
              );
            }

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 840),
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                  itemCount: tactics.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = tactics[index];
                    final isAi = item.aiProvider != 'manual';
                    final dateStr = DateFormat('yyyy/MM/dd HH:mm').format(item.updatedAt.toLocal());

                    return Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        leading: CircleAvatar(
                          backgroundColor: isAi ? AppColors.accentOrange : AppColors.primaryNavy,
                          child: Icon(isAi ? Icons.auto_awesome : Icons.sports_basketball, color: Colors.white),
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(item.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15.5)),
                            ),
                            if (item.isDirty)
                              const Tooltip(
                                message: '未同期（オンライン復帰時に自動送信）',
                                child: Icon(Icons.cloud_upload_outlined, size: 18, color: AppColors.warning),
                              ),
                          ],
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text(
                              '${item.courtType == "full" ? "フルコート" : "ハーフコート"}  |  更新: $dateStr',
                              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                            ),
                            if (item.description.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(item.description, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                            ],
                          ],
                        ),
                        trailing: canEdit
                            ? IconButton(
                                tooltip: '削除',
                                icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                                onPressed: () async {
                                  final ok = await showDialog<bool>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: const Text('作戦の削除'),
                                      content: Text('「${item.title}」を削除しますか？'),
                                      actions: [
                                        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('キャンセル')),
                                        ElevatedButton(
                                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
                                          onPressed: () => Navigator.pop(ctx, true),
                                          child: const Text('削除'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (ok == true) {
                                    await deleteTactic(ref.read(appDatabaseProvider), item.id);
                                  }
                                },
                              )
                            : const Icon(Icons.chevron_right),
                        onTap: () => context.push('/tactics/editor', extra: item),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
