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

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 12,
            title: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: currentTeam.teamId,
                dropdownColor: AppColors.primaryNavy,
                iconEnabledColor: Colors.white,
                style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
                items: [
                  ...teams.map((t) => DropdownMenuItem(
                        value: t.teamId,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.shield, size: 18, color: AppColors.accentOrange),
                            const SizedBox(width: 8),
                            Text(t.teamName),
                          ],
                        ),
                      )),
                  const DropdownMenuItem(
                    value: '__add_team__',
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_circle_outline, size: 18, color: Colors.white70),
                        SizedBox(width: 8),
                        Text('＋ チーム追加 / 招待コード参加', style: TextStyle(fontSize: 14)),
                      ],
                    ),
                  ),
                ],
                onChanged: (val) {
                  if (val == '__add_team__') {
                    context.push('/team-setup');
                  } else if (val != null) {
                    ref.read(selectedTeamIdProvider.notifier).state = val;
                  }
                },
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
                                runSpacing: 12,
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
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceLight,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: AppColors.border),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.cloud_queue, size: 18, color: AppColors.primaryNavy),
                                        const SizedBox(width: 6),
                                        Text(
                                          '動画共有枠: ${currentTeam.storageUsedMb.toStringAsFixed(1)} / 200.0 MB',
                                          style: AppTheme.tabularNumber(
                                            fontSize: 13,
                                            color: currentTeam.storageUsedMb >= 160 ? AppColors.warning : AppColors.textDark,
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
