import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../team/team_provider.dart';
import '../team/team_settings_screen.dart';
import 'official_models.dart';

/// SCR-09: オフィシャル事前設定画面
class OfficialSetupScreen extends ConsumerStatefulWidget {
  const OfficialSetupScreen({super.key});

  @override
  ConsumerState<OfficialSetupScreen> createState() => _OfficialSetupScreenState();
}

class _OfficialSetupScreenState extends ConsumerState<OfficialSetupScreen> {
  String _selectedRuleType = 'fiba';
  final _opponentCtrl = TextEditingController(text: '対戦相手チーム');
  final Set<String> _selectedUserIds = {};
  final Set<String> _starterUserIds = {};
  final List<PlayerGameStats> _guestPlayers = [];
  bool _initializedMembers = false;

  int get _maxStarters => _selectedRuleType == '3x3' ? 3 : 5;

  @override
  void dispose() {
    _opponentCtrl.dispose();
    super.dispose();
  }

  void _navigateBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  void _selectRuleType(String ruleType) {
    setState(() {
      _selectedRuleType = ruleType;
      final limit = _maxStarters;
      if (_starterUserIds.length > limit) {
        final kept = _starterUserIds.take(limit).toSet();
        _starterUserIds
          ..clear()
          ..addAll(kept);
      }
    });
  }

  void _toggleStarter(String userId, bool nextIsStarter) {
    if (!nextIsStarter) {
      setState(() => _starterUserIds.remove(userId));
      return;
    }
    if (_starterUserIds.contains(userId)) return;

    if (_starterUserIds.length >= _maxStarters) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('先発（スターター）は最大$_maxStarters名までです。先に他の先発選手をベンチへ変更してください。'),
          backgroundColor: AppColors.warning,
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    setState(() => _starterUserIds.add(userId));
  }

  Widget _buildStarterToggleButton(String userId, bool isStarter) {
    return SizedBox(
      width: 68,
      height: 32,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: const Size(68, 32),
          maximumSize: const Size(68, 32),
          backgroundColor: isStarter ? AppColors.accentOrange.withValues(alpha: 0.16) : Colors.white,
          foregroundColor: isStarter ? AppColors.accentOrange : AppColors.textDark,
          side: BorderSide(
            color: isStarter ? AppColors.accentOrange : AppColors.border,
            width: isStarter ? 1.5 : 1,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        onPressed: () => _toggleStarter(userId, !isStarter),
        child: Text(
          isStarter ? '先発' : 'ベンチ',
          style: TextStyle(
            fontSize: 12,
            fontWeight: isStarter ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Future<void> _addGuestPlayerDialog() async {
    final numCtrl = TextEditingController(text: '${15 + _guestPlayers.length}');
    final nameCtrl = TextEditingController();
    final added = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ゲスト選手（助っ人・未登録選手）追加'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: numCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: '背番号（0〜99）'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: '選手名 *', hintText: '例: 佐藤 健太'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('キャンセル')),
          ElevatedButton(
            onPressed: () {
              if (nameCtrl.text.trim().isNotEmpty) Navigator.pop(ctx, true);
            },
            child: const Text('追加する'),
          ),
        ],
      ),
    );

    if (added == true) {
      final guestId = 'guest_${const Uuid().v4()}';
      final numVal = int.tryParse(numCtrl.text.trim()) ?? 0;
      setState(() {
        _guestPlayers.add(PlayerGameStats(
          userId: guestId,
          uniformNumber: numVal,
          playerName: nameCtrl.text.trim(),
        ));
        _selectedUserIds.add(guestId);
      });
    }
  }

  void _startLiveGame(List<TeamMemberItem> members) {
    final opponent = _opponentCtrl.text.trim().isEmpty ? '対戦相手チーム' : _opponentCtrl.text.trim();
    final rule = GameRuleConfig.preset(_selectedRuleType);

    final roster = <PlayerGameStats>[];
    for (final m in members.where((m) => m.isPlayer)) {
      if (_selectedUserIds.contains(m.userId)) {
        roster.add(PlayerGameStats(
          userId: m.userId,
          uniformNumber: m.uniformNumber ?? 0,
          playerName: m.displayName,
          isStarter: _starterUserIds.contains(m.userId),
        ));
      }
    }
    for (final g in _guestPlayers) {
      if (_selectedUserIds.contains(g.userId)) {
        roster.add(g.copyWith(isStarter: _starterUserIds.contains(g.userId)));
      }
    }

    if (roster.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('出場選手を1名以上選択してください'), backgroundColor: AppColors.danger),
      );
      return;
    }

    final starterCount = roster.where((p) => p.isStarter).length;
    if (starterCount > _maxStarters) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('先発は最大$_maxStarters名までにしてください'), backgroundColor: AppColors.danger),
      );
      return;
    }

    roster.sort((a, b) {
      if (a.isStarter != b.isStarter) return a.isStarter ? -1 : 1;
      return a.uniformNumber.compareTo(b.uniformNumber);
    });

    context.push(
      '/official/live',
      extra: LiveGameInitArgs(opponentName: opponent, ruleConfig: rule, roster: roster),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentTeam = ref.watch(currentTeamProvider);
    if (currentTeam == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final membersAsync = ref.watch(teamMembersListProvider(currentTeam.teamId));
    final isNarrow = MediaQuery.of(context).size.width < 400;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: '戻る',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => _navigateBack(context),
        ),
        title: Text(isNarrow ? 'オフィシャル設定' : 'オフィシャル計測・事前設定'),
        actions: [
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            onPressed: () => context.push('/official/history'),
            icon: const Icon(Icons.history, color: AppColors.accentOrange, size: 20),
            label: Text(isNarrow ? '履歴' : '試合履歴・PDF出力', style: const TextStyle(fontSize: 13)),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: membersAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Text('メンバー読み込みエラー: $e', textAlign: TextAlign.center),
            ),
          ),
          data: (members) {
            final playerMembers = members.where((m) => m.isPlayer).toList();
            if (!_initializedMembers && members.isNotEmpty) {
              _initializedMembers = true;
              for (int i = 0; i < playerMembers.length; i++) {
                _selectedUserIds.add(playerMembers[i].userId);
                if (i < _maxStarters) _starterUserIds.add(playerMembers[i].userId);
              }
            }

            return SingleChildScrollView(
              padding: EdgeInsets.all(isNarrow ? 12 : 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 820),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. 試合ルール＆対戦相手設定
                      Card(
                        child: Padding(
                          padding: EdgeInsets.all(isNarrow ? 14 : 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('1. 試合ルール・対戦カード設定', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _opponentCtrl,
                                decoration: InputDecoration(
                                  labelText: '対戦相手チーム名',
                                  prefixIcon: const Icon(Icons.shield_outlined),
                                  suffixText: isNarrow ? null : 'vs ${currentTeam.teamName}',
                                ),
                              ),
                              const SizedBox(height: 14),
                              const Text('競技ルールプリセット', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  ChoiceChip(
                                    label: const Text('FIBA一般・中高大（10分×4Q / 24秒）', style: TextStyle(fontSize: 12)),
                                    selected: _selectedRuleType == 'fiba',
                                    onSelected: (_) => _selectRuleType('fiba'),
                                  ),
                                  ChoiceChip(
                                    label: const Text('ミニバス（6分×4Q / 24秒）', style: TextStyle(fontSize: 12)),
                                    selected: _selectedRuleType == 'mini',
                                    onSelected: (_) => _selectRuleType('mini'),
                                  ),
                                  ChoiceChip(
                                    label: const Text('3x3（10分1本・21点先取 / 12秒）', style: TextStyle(fontSize: 12)),
                                    selected: _selectedRuleType == '3x3',
                                    onSelected: (_) => _selectRuleType('3x3'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 2. 出場ロスター・スターター選抜（個人スタッツ記録対象）
                      Card(
                        child: Padding(
                          padding: EdgeInsets.all(isNarrow ? 14 : 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text('2. 出場メンバー・スターター選抜', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                        Text(
                                          '出場: ${_selectedUserIds.length}名  /  スターター: ${_starterUserIds.length} / $_maxStarters名',
                                          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                    ),
                                    onPressed: _addGuestPlayerDialog,
                                    icon: const Icon(Icons.person_add_alt_1, size: 17),
                                    label: const Text('ゲスト追加', style: TextStyle(fontSize: 12.5)),
                                  ),
                                ],
                              ),
                              const Divider(height: 20),
                              if (playerMembers.isEmpty && _guestPlayers.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 12),
                                  child: Text(
                                    '選手（プレイヤー）権限のメンバーが登録されていません。右上の「ゲスト追加」から出場選手を追加してください。',
                                    style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                                  ),
                                ),
                              ...playerMembers.map((m) {
                                final isSelected = _selectedUserIds.contains(m.userId);
                                final isStarter = _starterUserIds.contains(m.userId);
                                return CheckboxListTile(
                                  value: isSelected,
                                  onChanged: (val) {
                                    setState(() {
                                      if (val == true) {
                                        _selectedUserIds.add(m.userId);
                                      } else {
                                        _selectedUserIds.remove(m.userId);
                                        _starterUserIds.remove(m.userId);
                                      }
                                    });
                                  },
                                  title: Text(m.displayName, style: const TextStyle(fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                                  subtitle: Text(m.roleDescription, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis),
                                  controlAffinity: ListTileControlAffinity.leading,
                                  activeColor: AppColors.primaryNavy,
                                  contentPadding: EdgeInsets.zero,
                                  dense: true,
                                  selected: isSelected,
                                  selectedTileColor: AppColors.primaryNavy.withValues(alpha: 0.03),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  secondary: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 38,
                                        height: 38,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: isSelected ? AppColors.primaryNavy : AppColors.border,
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          '#${m.uniformNumber ?? 0}',
                                          style: AppTheme.tabularNumber(fontSize: 12.5, color: Colors.white),
                                        ),
                                      ),
                                      if (isSelected) ...[
                                        const SizedBox(width: 8),
                                        _buildStarterToggleButton(m.userId, isStarter),
                                      ],
                                    ],
                                  ),
                                );
                              }),
                              if (_guestPlayers.isNotEmpty) ...[
                                const Padding(
                                  padding: EdgeInsets.only(top: 8, bottom: 4),
                                  child: Text('追加ゲスト選手', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textMuted)),
                                ),
                                ..._guestPlayers.map((g) {
                                  final isSelected = _selectedUserIds.contains(g.userId);
                                  final isStarter = _starterUserIds.contains(g.userId);
                                  return CheckboxListTile(
                                    value: isSelected,
                                    onChanged: (val) {
                                      setState(() {
                                        if (val == true) {
                                          _selectedUserIds.add(g.userId);
                                        } else {
                                          _selectedUserIds.remove(g.userId);
                                          _starterUserIds.remove(g.userId);
                                        }
                                      });
                                    },
                                    secondary: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 38,
                                          height: 38,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: AppColors.accentOrange,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text('#${g.uniformNumber}', style: AppTheme.tabularNumber(fontSize: 12.5, color: Colors.white)),
                                        ),
                                        if (isSelected) ...[
                                          const SizedBox(width: 8),
                                          _buildStarterToggleButton(g.userId, isStarter),
                                        ],
                                      ],
                                    ),
                                    title: Text(g.playerName, style: const TextStyle(fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                                    subtitle: const Text('ゲスト選手', style: TextStyle(fontSize: 12)),
                                    controlAffinity: ListTileControlAffinity.leading,
                                    contentPadding: EdgeInsets.zero,
                                    dense: true,
                                  );
                                }),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // 3. 計測開始ボタン
                      SizedBox(
                        height: 54,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.accentOrange, foregroundColor: Colors.white),
                          onPressed: () => _startLiveGame(members),
                          icon: const Icon(Icons.play_arrow_rounded, size: 28),
                          label: const Text('オフィシャル・スタッツ計測を開始する', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(height: 16),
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
