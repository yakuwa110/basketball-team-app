import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../main.dart';
import '../../core/theme/app_colors.dart';
import '../team/team_provider.dart';

class TeamSetupScreen extends ConsumerStatefulWidget {
  const TeamSetupScreen({super.key});

  @override
  ConsumerState<TeamSetupScreen> createState() => _TeamSetupScreenState();
}

class _TeamSetupScreenState extends ConsumerState<TeamSetupScreen> {
  final _teamNameController = TextEditingController();
  final _inviteCodeController = TextEditingController();
  bool _isCreating = false;
  bool _isJoining = false;

  @override
  void dispose() {
    _teamNameController.dispose();
    _inviteCodeController.dispose();
    super.dispose();
  }

  /// 既存所属チーム名と重複しない連番名（例: ○○.(1), ○○.(2)）を算出
  String _resolveNumberedTeamName(String baseName, Iterable<String> existingNames) {
    final nameSet = existingNames.map((e) => e.trim()).toSet();
    int idx = 1;
    while (true) {
      final candidate = '$baseName.($idx)';
      if (!nameSet.contains(candidate)) {
        return candidate;
      }
      idx++;
    }
  }

  Future<void> _createTeam() async {
    final rawName = _teamNameController.text.trim();
    if (rawName.isEmpty) {
      _showSnack('チーム名を入力してください', isError: true);
      return;
    }

    final existingTeams = ref.read(userTeamsProvider).valueOrNull ?? [];
    final existingNames = existingTeams.map((t) => t.teamName.trim()).toSet();
    String targetName = rawName;

    if (existingNames.contains(rawName)) {
      final numberedCandidate = _resolveNumberedTeamName(rawName, existingNames);
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('チーム名の重複確認'),
          content: Text('同じチーム名「$rawName」が既に存在します。\n「$numberedCandidate」として作成しますか？'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('いいえ'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('はい'),
            ),
          ],
        ),
      );
      if (proceed != true) return;
      targetName = numberedCandidate;
    }

    setState(() => _isCreating = true);
    try {
      final newTeamId = await Supabase.instance.client.rpc(
        'create_team_with_coach',
        params: {'p_team_name': targetName},
      ) as String;

      ref.read(selectedTeamIdProvider.notifier).state = newTeamId;
      await ref.refresh(userTeamsProvider.future);

      if (!mounted) return;
      _showSnack('チーム「$targetName」を作成しました！');
      context.go('/home');
    } catch (e) {
      _showSnack('チーム作成に失敗しました: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isCreating = false);
    }
  }

  Future<void> _joinTeam() async {
    final code = _inviteCodeController.text.trim().toUpperCase();
    if (code.isEmpty) {
      _showSnack('招待コードを入力してください', isError: true);
      return;
    }

    setState(() => _isJoining = true);
    try {
      final joinedTeamId = await Supabase.instance.client.rpc(
        'join_team_by_code',
        params: {'p_invite_code': code},
      ) as String;

      ref.read(selectedTeamIdProvider.notifier).state = joinedTeamId;
      await ref.refresh(userTeamsProvider.future);

      if (!mounted) return;
      _showSnack('チームに参加しました！');
      context.go('/home');
    } catch (e) {
      final msg = e.toString().contains('INVITE_CODE_INVALID_OR_EXPIRED')
          ? '招待コードが無効か、有効期限（10分）が切れています。監督に再発行を依頼してください。'
          : '参加処理に失敗しました: $e';
      _showSnack(msg, isError: true);
    } finally {
      if (mounted) setState(() => _isJoining = false);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: isError ? AppColors.danger : AppColors.success),
    );
  }

  @override
  Widget build(BuildContext context) {
    final teams = ref.watch(userTeamsProvider).valueOrNull ?? [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('チーム作成・参加'),
        leading: (teams.isNotEmpty || context.canPop())
            ? IconButton(
                tooltip: '戻る',
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/home');
                  }
                },
              )
            : null,
        actions: [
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
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.group_add, color: AppColors.accentOrange),
                            SizedBox(width: 8),
                            Text('招待コードでチームに参加', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text('監督から共有された8桁の招待コード（有効期限10分）を入力してください。', style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _inviteCodeController,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(labelText: '招待コード（例: A1B2C3D4）', prefixIcon: Icon(Icons.vpn_key_outlined)),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _isJoining ? null : _joinTeam,
                          icon: const Icon(Icons.login),
                          label: _isJoining
                              ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Text('チームに参加する'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.add_business, color: AppColors.primaryNavy),
                            SizedBox(width: 8),
                            Text('新しいチームを作成する（監督として登録）', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text('作成者は自動的に「監督（全権限）」として登録されます。', style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _teamNameController,
                          decoration: const InputDecoration(labelText: 'チーム名（例: 大阪フェニックスBC）', prefixIcon: Icon(Icons.shield_outlined)),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: _isCreating ? null : _createTeam,
                          icon: const Icon(Icons.add),
                          label: _isCreating
                              ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Text('新規チームを作成する'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
