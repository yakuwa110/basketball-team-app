import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../main.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../team/team_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teamsAsync = ref.watch(userTeamsProvider);
    final currentTeam = ref.watch(currentTeamProvider);
    final isOffline = ref.watch(isOfflineProvider).valueOrNull ?? false;
    final isMobileWidth = MediaQuery.of(context).size.width < 600;
    final double teamMenuWidth = isMobileWidth ? 200 : 240;

    return teamsAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (err, _) => Scaffold(
        appBar: AppBar(title: const Text('ホーム')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('チーム情報の読み込みに失敗しました: $err'),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: () => ref.invalidate(userTeamsProvider), child: const Text('再読み込み')),
            ],
          ),
        ),
      ),
      data: (teams) {
        if (teams.isEmpty || currentTeam == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) context.go('/team-setup');
          });
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final storageRatio = (currentTeam.storageUsedMb / 200.0).clamp(0.0, 1.0);
        final storageColor = currentTeam.storageUsedMb >= 180
            ? AppColors.danger
            : (currentTeam.storageUsedMb >= 160 ? AppColors.warning : AppColors.primaryNavy);

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 12,
            title: Theme(
              data: Theme.of(context).copyWith(
                hoverColor: Colors.white.withValues(alpha: 0.14),
                highlightColor: Colors.white.withValues(alpha: 0.20),
                splashColor: AppColors.accentOrange.withValues(alpha: 0.20),
              ),
              child: PopupMenuButton<String>(
              initialValue: currentTeam.teamId,
              position: PopupMenuPosition.under,
              offset: const Offset(0, -1),
              menuPadding: EdgeInsets.zero,
              elevation: 4,
              color: AppColors.primaryNavy,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
              ),
              constraints: BoxConstraints(
                minWidth: teamMenuWidth,
                maxWidth: teamMenuWidth,
              ),
              onSelected: (val) {
                if (val == '__add_team__') {
                  context.push('/team-setup');
                } else {
                  ref.read(selectedTeamIdProvider.notifier).state = val;
                }
              },
              itemBuilder: (context) => [
                ...teams.map((t) {
                  final isSelected = t.teamId == currentTeam.teamId;
                  return PopupMenuItem<String>(
                    value: t.teamId,
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        const Icon(Icons.shield, size: 17, color: AppColors.accentOrange),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            t.teamName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14.5,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const PopupMenuDivider(height: 1),
                const PopupMenuItem<String>(
                  value: '__add_team__',
                  height: 44,
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      Icon(Icons.add_circle_outline, size: 17, color: Colors.white70),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'チーム追加 / 招待参加',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Colors.white, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              child: Container(
                width: teamMenuWidth,
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.shield, size: 17, color: AppColors.accentOrange),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        currentTeam.teamName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const Icon(Icons.arrow_drop_down, color: Colors.white),
                  ],
                ),
              ),
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'チーム設定・メンバー管理',
                icon: const Icon(Icons.settings),
                onPressed: () => context.push('/team/settings'),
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
          body: Column(
            children: [
              if (isOffline)
                Container(
                  width: double.infinity,
                  color: AppColors.offline,
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.cloud_off, color: Colors.white, size: 18),
                      SizedBox(width: 8),
                      Text(
                        'オフラインモード（端末内に保存し、オンライン復帰時に自動同期します）',
                        style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 900),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 16,
                                runSpacing: 14,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      CircleAvatar(
                                        backgroundColor: currentTeam.isCoach ? AppColors.accentOrange : AppColors.secondaryBlue,
                                        child: Icon(currentTeam.isCoach ? Icons.sports : Icons.person, color: Colors.white),
                                      ),
                                      const SizedBox(width: 12),
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(currentTeam.teamName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                          const SizedBox(height: 2),
                                          Text(
                                            currentTeam.isCoach
                                                ? '役割: 監督（全管理権限）'
                                                : (currentTeam.hasCreatePermission ? '役割: プレイヤー（作戦・練習作成権限あり）' : '役割: プレイヤー（閲覧・動画共有）'),
                                            style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  // 誤タップを防ぐためボタン風の枠をなくした容量ステータス表示
                                  SizedBox(
                                    width: isMobileWidth ? double.infinity : 220,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.cloud_queue, size: 15, color: AppColors.textMuted),
                                                SizedBox(width: 5),
                                                Text(
                                                  '動画共有枠',
                                                  style: TextStyle(fontSize: 12, color: AppColors.textMuted, fontWeight: FontWeight.w600),
                                                ),
                                              ],
                                            ),
                                            Text(
                                              '${currentTeam.storageUsedMb.toStringAsFixed(1)} / 200.0 MB',
                                              style: AppTheme.tabularNumber(
                                                fontSize: 12,
                                                color: storageColor,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(4),
                                          child: LinearProgressIndicator(
                                            value: storageRatio,
                                            minHeight: 6,
                                            backgroundColor: AppColors.border,
                                            color: storageColor == AppColors.primaryNavy ? AppColors.accentOrange : storageColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final crossAxisCount = constraints.maxWidth > 640 ? 2 : 1;
                              return GridView.count(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                crossAxisCount: crossAxisCount,
                                mainAxisSpacing: 14,
                                crossAxisSpacing: 14,
                                childAspectRatio: crossAxisCount == 2 ? 2.1 : 2.5,
                                children: [
                                  _FeatureCard(
                                    icon: Icons.edit_location_alt,
                                    color: AppColors.accentOrange,
                                    title: '作戦板（Tactical Board）',
                                    subtitle: 'コマ送りアニメーション作成・AI戦術自動生成',
                                    onTap: () => context.push('/tactics'),
                                  ),
                                  _FeatureCard(
                                    icon: Icons.event_note,
                                    color: AppColors.primaryNavy,
                                    title: '練習メニュー・日程表',
                                    subtitle: 'メニュー管理・時間割組み立て・作戦連携',
                                    onTap: () => context.push('/practice'),
                                  ),
                                  _FeatureCard(
                                    icon: Icons.video_library,
                                    color: AppColors.secondaryBlue,
                                    title: '試合・練習動画共有',
                                    subtitle: 'ローカル分析＆200MBクラウド共有・タグ検索',
                                    onTap: () => context.push('/videos'),
                                  ),
                                  _FeatureCard(
                                    icon: Icons.timer,
                                    color: const Color(0xFF0F766E),
                                    title: 'オフィシャル・スコア記録',
                                    subtitle: 'FIBA/ミニバス/3x3計測・スコアシートPDF/CSV出力',
                                    onTap: () => context.push('/official/setup'),
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FeatureCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _FeatureCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
                child: Icon(icon, color: color, size: 30),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textDark)),
                    const SizedBox(height: 4),
                    Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
