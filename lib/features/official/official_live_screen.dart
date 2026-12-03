import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../main.dart';
import '../team/team_provider.dart';
import 'official_models.dart';

/// SCR-10: オフィシャル計測・個人スタッツ記録画面（縦画面・横画面・タブレット対応）
class OfficialLiveScreen extends ConsumerStatefulWidget {
  final LiveGameInitArgs? initArgs;
  const OfficialLiveScreen({super.key, this.initArgs});

  @override
  ConsumerState<OfficialLiveScreen> createState() => _OfficialLiveScreenState();
}

class _OfficialLiveScreenState extends ConsumerState<OfficialLiveScreen> {
  late GameRuleConfig _rule;
  late String _opponentName;
  late List<PlayerGameStats> _roster;
  late List<int> _homeQuarterScores;
  late List<int> _awayQuarterScores;
  late List<int> _homeTeamFouls;
  late List<int> _awayTeamFouls;

  int _currentQuarter = 1; // 1..quarterCount, 5+ = OT
  late int _gameClockSec;
  late int _shotClockSec;
  bool _isRunning = false;
  Timer? _ticker;

  int _homeTimeouts = 0;
  int _awayTimeouts = 0;
  String? _selectedPlayerId;
  final List<PlayByPlayEvent> _events = [];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final args = widget.initArgs;
    _rule = args?.ruleConfig ?? GameRuleConfig.preset('fiba');
    _opponentName = args?.opponentName ?? '対戦相手チーム';
    _roster = args?.roster.map((e) => e).toList() ??
        [
          const PlayerGameStats(userId: 'p1', uniformNumber: 4, playerName: 'プレイヤー4', isStarter: true),
          const PlayerGameStats(userId: 'p2', uniformNumber: 5, playerName: 'プレイヤー5', isStarter: true),
          const PlayerGameStats(userId: 'p3', uniformNumber: 6, playerName: 'プレイヤー6', isStarter: true),
          const PlayerGameStats(userId: 'p4', uniformNumber: 7, playerName: 'プレイヤー7', isStarter: true),
          const PlayerGameStats(userId: 'p5', uniformNumber: 8, playerName: 'プレイヤー8', isStarter: true),
        ];

    final qLen = _rule.quarterCount;
    _homeQuarterScores = List.filled(qLen, 0);
    _awayQuarterScores = List.filled(qLen, 0);
    _homeTeamFouls = List.filled(qLen, 0);
    _awayTeamFouls = List.filled(qLen, 0);
    _gameClockSec = _rule.quarterDurationSec;
    _shotClockSec = _rule.shotClockSec;
    if (_roster.isNotEmpty) {
      _selectedPlayerId = _roster.first.userId;
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  int get _homeTotalScore => _homeQuarterScores.fold(0, (a, b) => a + b);
  int get _awayTotalScore => _awayQuarterScores.fold(0, (a, b) => a + b);
  int get _qIdx => (_currentQuarter - 1).clamp(0, _homeQuarterScores.length - 1);

  void _toggleClock() {
    if (_isRunning) {
      _ticker?.cancel();
      setState(() => _isRunning = false);
    } else {
      setState(() => _isRunning = true);
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {
          if (_gameClockSec > 0) {
            _gameClockSec--;
          } else {
            _isRunning = false;
            _ticker?.cancel();
          }
          if (_shotClockSec > 0 && _gameClockSec > 0) {
            _shotClockSec--;
          }
        });
      });
    }
  }

  void _resetShotClock(int sec) {
    setState(() {
      _shotClockSec = sec > _gameClockSec && _gameClockSec > 0 ? _gameClockSec : sec;
    });
  }

  void _nextQuarter() {
    _ticker?.cancel();
    setState(() {
      _isRunning = false;
      _currentQuarter++;
      if (_currentQuarter > _homeQuarterScores.length) {
        _homeQuarterScores.add(0);
        _awayQuarterScores.add(0);
        _homeTeamFouls.add(0);
        _awayTeamFouls.add(0);
        _gameClockSec = 300; // OT 5分
      } else {
        _gameClockSec = _rule.quarterDurationSec;
      }
      _shotClockSec = _rule.shotClockSec;
    });
  }

  void _recordPlayerAction(String action) {
    if (_selectedPlayerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('先にリストから選手を選択してください'), backgroundColor: AppColors.warning),
      );
      return;
    }

    final idx = _roster.indexWhere((p) => p.userId == _selectedPlayerId);
    if (idx < 0) return;

    final player = _roster[idx];
    if (action == 'PF' && player.pf >= _rule.foulOutLimit) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('#${player.uniformNumber} ${player.playerName} は既にファウルアウト（${_rule.foulOutLimit}F）です'), backgroundColor: AppColors.danger),
      );
      return;
    }

    int pts = 0;
    PlayerGameStats updated = player;

    switch (action) {
      case '2PM':
        pts = 2;
        updated = player.copyWith(fg2Made: player.fg2Made + 1, fg2Attempted: player.fg2Attempted + 1);
        break;
      case '2PA':
        updated = player.copyWith(fg2Attempted: player.fg2Attempted + 1);
        break;
      case '3PM':
        pts = 3;
        updated = player.copyWith(fg3Made: player.fg3Made + 1, fg3Attempted: player.fg3Attempted + 1);
        break;
      case '3PA':
        updated = player.copyWith(fg3Attempted: player.fg3Attempted + 1);
        break;
      case 'FTM':
        pts = 1;
        updated = player.copyWith(ftMade: player.ftMade + 1, ftAttempted: player.ftAttempted + 1);
        break;
      case 'FTA':
        updated = player.copyWith(ftAttempted: player.ftAttempted + 1);
        break;
      case 'OREB':
        updated = player.copyWith(oreb: player.oreb + 1);
        break;
      case 'DREB':
        updated = player.copyWith(dreb: player.dreb + 1);
        break;
      case 'STL':
        updated = player.copyWith(stl: player.stl + 1);
        break;
      case 'TO':
        updated = player.copyWith(to: player.to + 1);
        break;
      case 'PF':
        updated = player.copyWith(pf: player.pf + 1);
        break;
    }

    setState(() {
      _roster[idx] = updated;
      if (pts > 0) {
        _homeQuarterScores[_qIdx] += pts;
        _shotClockSec = _rule.shotClockSec;
      } else if (action == 'OREB') {
        _shotClockSec = _rule.offensiveReboundShotClockSec;
      } else if (action == 'DREB' || action == 'STL' || action == 'TO') {
        _shotClockSec = _rule.shotClockSec;
      }
      if (action == 'PF') {
        _homeTeamFouls[_qIdx] += 1;
      }

      _events.add(PlayByPlayEvent(
        id: const Uuid().v4(),
        quarter: _currentQuarter,
        gameClockSec: _gameClockSec,
        team: 'home',
        userId: player.userId,
        uniformNumber: player.uniformNumber,
        playerName: player.playerName,
        action: action,
        points: pts,
        homeScoreAfter: _homeTotalScore,
        awayScoreAfter: _awayTotalScore,
      ));
    });
  }

  void _recordAwayScore(int pts) {
    setState(() {
      _awayQuarterScores[_qIdx] += pts;
      _shotClockSec = _rule.shotClockSec;
      _events.add(PlayByPlayEvent(
        id: const Uuid().v4(),
        quarter: _currentQuarter,
        gameClockSec: _gameClockSec,
        team: 'away',
        playerName: _opponentName,
        action: 'AWAY_PTS',
        points: pts,
        homeScoreAfter: _homeTotalScore,
        awayScoreAfter: _awayTotalScore,
      ));
    });
  }

  void _recordAwayFoul() {
    setState(() {
      _awayTeamFouls[_qIdx] += 1;
      _events.add(PlayByPlayEvent(
        id: const Uuid().v4(),
        quarter: _currentQuarter,
        gameClockSec: _gameClockSec,
        team: 'away',
        playerName: _opponentName,
        action: 'AWAY_PF',
        points: 0,
        homeScoreAfter: _homeTotalScore,
        awayScoreAfter: _awayTotalScore,
      ));
    });
  }

  void _undoLastEvent() {
    if (_events.isEmpty) return;
    final last = _events.last;
    final qIndex = (last.quarter - 1).clamp(0, _homeQuarterScores.length - 1);

    setState(() {
      _events.removeLast();
      if (last.team == 'away') {
        if (last.action == 'AWAY_PTS') {
          _awayQuarterScores[qIndex] = (_awayQuarterScores[qIndex] - last.points).clamp(0, 999);
        } else if (last.action == 'AWAY_PF') {
          _awayTeamFouls[qIndex] = (_awayTeamFouls[qIndex] - 1).clamp(0, 99);
        }
        return;
      }

      if (last.points > 0) {
        _homeQuarterScores[qIndex] = (_homeQuarterScores[qIndex] - last.points).clamp(0, 999);
      }
      if (last.action == 'PF') {
        _homeTeamFouls[qIndex] = (_homeTeamFouls[qIndex] - 1).clamp(0, 99);
      }

      final pIdx = _roster.indexWhere((p) => p.userId == last.userId);
      if (pIdx >= 0) {
        final p = _roster[pIdx];
        switch (last.action) {
          case '2PM':
            _roster[pIdx] = p.copyWith(
              fg2Made: (p.fg2Made - 1).clamp(0, 999),
              fg2Attempted: (p.fg2Attempted - 1).clamp(0, 999),
            );
            break;
          case '2PA':
            _roster[pIdx] = p.copyWith(fg2Attempted: (p.fg2Attempted - 1).clamp(0, 999));
            break;
          case '3PM':
            _roster[pIdx] = p.copyWith(
              fg3Made: (p.fg3Made - 1).clamp(0, 999),
              fg3Attempted: (p.fg3Attempted - 1).clamp(0, 999),
            );
            break;
          case '3PA':
            _roster[pIdx] = p.copyWith(fg3Attempted: (p.fg3Attempted - 1).clamp(0, 999));
            break;
          case 'FTM':
            _roster[pIdx] = p.copyWith(
              ftMade: (p.ftMade - 1).clamp(0, 999),
              ftAttempted: (p.ftAttempted - 1).clamp(0, 999),
            );
            break;
          case 'FTA':
            _roster[pIdx] = p.copyWith(ftAttempted: (p.ftAttempted - 1).clamp(0, 999));
            break;
          case 'OREB':
            _roster[pIdx] = p.copyWith(oreb: (p.oreb - 1).clamp(0, 999));
            break;
          case 'DREB':
            _roster[pIdx] = p.copyWith(dreb: (p.dreb - 1).clamp(0, 999));
            break;
          case 'STL':
            _roster[pIdx] = p.copyWith(stl: (p.stl - 1).clamp(0, 999));
            break;
          case 'TO':
            _roster[pIdx] = p.copyWith(to: (p.to - 1).clamp(0, 999));
            break;
          case 'PF':
            _roster[pIdx] = p.copyWith(pf: (p.pf - 1).clamp(0, 99));
            break;
        }
      }
    });
  }

  void _showLiveBoxScoreModal() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('リアルタイム個人ボックススコア'),
        content: SizedBox(
          width: 760,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SingleChildScrollView(
              child: DataTable(
                columnSpacing: 14,
                headingRowHeight: 36,
                dataRowMinHeight: 34,
                dataRowMaxHeight: 38,
                columns: const [
                  DataColumn(label: Text('No.')),
                  DataColumn(label: Text('選手名')),
                  DataColumn(label: Text('PTS'), numeric: true),
                  DataColumn(label: Text('FG'), numeric: true),
                  DataColumn(label: Text('2P'), numeric: true),
                  DataColumn(label: Text('3P'), numeric: true),
                  DataColumn(label: Text('FT'), numeric: true),
                  DataColumn(label: Text('REB(O/D)'), numeric: true),
                  DataColumn(label: Text('STL'), numeric: true),
                  DataColumn(label: Text('TO'), numeric: true),
                  DataColumn(label: Text('PF'), numeric: true),
                ],
                rows: _roster.map((p) {
                  return DataRow(cells: [
                    DataCell(Text('#${p.uniformNumber}', style: const TextStyle(fontWeight: FontWeight.bold))),
                    DataCell(Text(p.playerName)),
                    DataCell(Text('${p.points}', style: const TextStyle(fontWeight: FontWeight.bold))),
                    DataCell(Text('${p.fgMade}/${p.fgAttempted}')),
                    DataCell(Text('${p.fg2Made}/${p.fg2Attempted}')),
                    DataCell(Text('${p.fg3Made}/${p.fg3Attempted}')),
                    DataCell(Text('${p.ftMade}/${p.ftAttempted}')),
                    DataCell(Text('${p.totalRebounds}(${p.oreb}/${p.dreb})')),
                    DataCell(Text('${p.stl}')),
                    DataCell(Text('${p.to}')),
                    DataCell(Text('${p.pf}')),
                  ]);
                }).toList(),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('閉じる')),
        ],
      ),
    );
  }

  Future<void> _finishAndSaveGame() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('試合終了・スタッツ保存'),
        content: Text('現在のスコア（$_homeTotalScore - $_awayTotalScore）および全選手の個人スタッツを保存して終了しますか？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('計測を続ける')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.accentOrange, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('保存して履歴へ'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    final team = ref.read(currentTeamProvider);
    if (team == null) return;

    _ticker?.cancel();
    setState(() => _isSaving = true);

    final gameLogMap = {
      'quarterScores': {
        'home': _homeQuarterScores,
        'away': _awayQuarterScores,
      },
      'teamFouls': {
        'home': _homeTeamFouls,
        'away': _awayTeamFouls,
      },
      'timeoutsUsed': {
        'home': _homeTimeouts,
        'away': _awayTimeouts,
      },
      'playerStats': _roster.map((e) => e.toJson()).toList(),
      'playByPlay': _events.map((e) => e.toJson()).toList(),
    };

    try {
      await saveGameRecord(
        db: ref.read(appDatabaseProvider),
        team: team,
        ruleConfig: _rule,
        opponentName: _opponentName,
        homeScore: _homeTotalScore,
        awayScore: _awayTotalScore,
        gameLogMap: gameLogMap,
        playedAt: DateTime.now(),
      );
      if (!mounted) return;
      context.go('/official/history');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('保存エラー: $e'), backgroundColor: AppColors.danger),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String _formatClock(int totalSec) {
    final m = (totalSec ~/ 60).toString().padLeft(2, '0');
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  /// 中央クロック＆ショットクロックウィジェット
  Widget _buildClockCapsule(String qLabel) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black45,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: _nextQuarter,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: AppColors.secondaryBlue, borderRadius: BorderRadius.circular(6)),
              child: Text(qLabel, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12.5)),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: _toggleClock,
            child: Text(
              _formatClock(_gameClockSec),
              style: AppTheme.tabularNumber(fontSize: 24, color: _isRunning ? const Color(0xFF4ADE80) : Colors.white),
            ),
          ),
          IconButton(
            constraints: const BoxConstraints(),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            icon: Icon(_isRunning ? Icons.pause_circle_filled : Icons.play_circle_filled, color: AppColors.accentOrange, size: 26),
            onPressed: _toggleClock,
          ),
          const SizedBox(width: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: _shotClockSec <= 5 ? AppColors.danger : Colors.black87,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              _shotClockSec.toString().padLeft(2, '0'),
              style: AppTheme.tabularNumber(fontSize: 20, color: Colors.amberAccent),
            ),
          ),
          const SizedBox(width: 4),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                onTap: () => _resetShotClock(_rule.shotClockSec),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4)),
                  child: Text('${_rule.shotClockSec}s', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
              ),
              if (_rule.offensiveReboundShotClockSec != _rule.shotClockSec) ...[
                const SizedBox(height: 2),
                InkWell(
                  onTap: () => _resetShotClock(_rule.offensiveReboundShotClockSec),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4)),
                    child: Text('${_rule.offensiveReboundShotClockSec}s', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  /// 上部スコアボード＆タイマーバー（スマホ縦画面では2段構成に自動切替）
  Widget _buildScoreboard(String teamName, String qLabel, bool isMobilePortrait) {
    if (isMobilePortrait) {
      return Container(
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
        color: AppColors.primaryNavy,
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: '戻る',
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(6),
                  icon: const Icon(Icons.arrow_back, color: Colors.white, size: 22),
                  onPressed: () => context.pop(),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(teamName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12.5)),
                      Text('F:${_homeTeamFouls[_qIdx]} TO:$_homeTimeouts', style: const TextStyle(color: Colors.white70, fontSize: 10.5)),
                    ],
                  ),
                ),
                Text('$_homeTotalScore', style: AppTheme.tabularNumber(fontSize: 24, color: AppColors.accentOrange)),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6),
                  child: Text('-', style: TextStyle(color: Colors.white54, fontSize: 18, fontWeight: FontWeight.bold)),
                ),
                Text('$_awayTotalScore', style: AppTheme.tabularNumber(fontSize: 24, color: Colors.white)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(_opponentName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12.5)),
                      Text('F:${_awayTeamFouls[_qIdx]} TO:$_awayTimeouts', style: const TextStyle(color: Colors.white70, fontSize: 10.5)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            _buildClockCapsule(qLabel),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      color: AppColors.primaryNavy,
      child: Row(
        children: [
          IconButton(
            tooltip: '戻る',
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => context.pop(),
          ),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(teamName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                      Text('チームF: ${_homeTeamFouls[_qIdx]}  |  TO: $_homeTimeouts', style: const TextStyle(color: Colors.white70, fontSize: 11)),
                    ],
                  ),
                ),
                Text('$_homeTotalScore', style: AppTheme.tabularNumber(fontSize: 30, color: AppColors.accentOrange)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _buildClockCapsule(qLabel),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              children: [
                Text('$_awayTotalScore', style: AppTheme.tabularNumber(fontSize: 30, color: Colors.white)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(_opponentName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                      Text('チームF: ${_awayTeamFouls[_qIdx]}  |  TO: $_awayTimeouts', style: const TextStyle(color: Colors.white70, fontSize: 11)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 出場ロスター選択ペイン（スマホ縦画面では横スクロールチップ・PC/横画面では左ペインリスト）
  Widget _buildRosterPane({required bool isMobilePortrait}) {
    if (isMobilePortrait) {
      return Container(
        height: 66,
        color: const Color(0xFF1E293B),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: _roster.length,
          separatorBuilder: (_, __) => const SizedBox(width: 6),
          itemBuilder: (context, idx) {
            final p = _roster[idx];
            final selected = p.userId == _selectedPlayerId;
            final fouledOut = p.pf >= _rule.foulOutLimit;
            return InkWell(
              onTap: () => setState(() => _selectedPlayerId = p.userId),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: selected ? AppColors.accentOrange : (fouledOut ? AppColors.danger.withValues(alpha: 0.25) : Colors.white.withValues(alpha: 0.08)),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: selected ? Colors.white : Colors.white24),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '#${p.uniformNumber} ${p.playerName}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                    Text(
                      '${p.points}pt / ${p.pf}F',
                      style: AppTheme.tabularNumber(fontSize: 10.5, color: selected ? Colors.white : Colors.white70),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    }

    return SizedBox(
      width: 250,
      child: Container(
        color: const Color(0xFF1E293B),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              color: Colors.black26,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('出場ロスター（タップで選択）', style: TextStyle(color: Colors.white70, fontSize: 11.5, fontWeight: FontWeight.bold)),
                  Text('PTS / PF', style: TextStyle(color: Colors.white54, fontSize: 11)),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(6),
                itemCount: _roster.length,
                separatorBuilder: (_, __) => const SizedBox(height: 4),
                itemBuilder: (context, idx) {
                  final p = _roster[idx];
                  final selected = p.userId == _selectedPlayerId;
                  final fouledOut = p.pf >= _rule.foulOutLimit;
                  return InkWell(
                    onTap: () => setState(() => _selectedPlayerId = p.userId),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.accentOrange : (fouledOut ? AppColors.danger.withValues(alpha: 0.25) : Colors.white.withValues(alpha: 0.06)),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: selected ? Colors.white : Colors.white12),
                      ),
                      child: Row(
                        children: [
                          Text(
                            '#${p.uniformNumber.toString().padLeft(2, '0')}',
                            style: AppTheme.tabularNumber(fontSize: 14, color: Colors.white),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              p.playerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ),
                          Text(
                            '${p.points}pt  ${p.pf}F',
                            style: AppTheme.tabularNumber(fontSize: 12, color: selected ? Colors.white : Colors.white70),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// スタッツ入力パネル（スマホ縦画面では3列×2行・3列×2行の押しやすいグリッドに自動変形）
  Widget _buildActionPanel(PlayerGameStats? selectedPlayer, {required bool isMobilePortrait}) {
    final shotButtons = [
      _StatBtnSpec('2P 成功\n(+2点)', const Color(0xFF16A34A), () => _recordPlayerAction('2PM')),
      _StatBtnSpec('2P 失敗\n(試投+1)', const Color(0xFF334155), () => _recordPlayerAction('2PA')),
      _StatBtnSpec('3P 成功\n(+3点)', const Color(0xFF0284C7), () => _recordPlayerAction('3PM')),
      _StatBtnSpec('3P 失敗\n(試投+1)', const Color(0xFF334155), () => _recordPlayerAction('3PA')),
      _StatBtnSpec('FT 成功\n(+1点)', const Color(0xFF0D9488), () => _recordPlayerAction('FTM')),
      _StatBtnSpec('FT 失敗\n(試投+1)', const Color(0xFF334155), () => _recordPlayerAction('FTA')),
    ];

    final otherButtons = [
      _StatBtnSpec('オフェンス\nREB', const Color(0xFF4F46E5), () => _recordPlayerAction('OREB')),
      _StatBtnSpec('ディフェンス\nREB', const Color(0xFF4338CA), () => _recordPlayerAction('DREB')),
      _StatBtnSpec('スティール\n(STL)', const Color(0xFFD97706), () => _recordPlayerAction('STL')),
      _StatBtnSpec('ターンオーバー\n(TO)', const Color(0xFFB45309), () => _recordPlayerAction('TO')),
      _StatBtnSpec('ファウル\n(PF)', AppColors.danger, () => _recordPlayerAction('PF')),
    ];

    final statusBox = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.accentOrange.withValues(alpha: 0.6)),
      ),
      child: selectedPlayer == null
          ? const Text('リストから選手を選択してください', style: TextStyle(color: Colors.white))
          : Wrap(
              spacing: 12,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '記録対象: #${selectedPlayer.uniformNumber} ${selectedPlayer.playerName}',
                  style: const TextStyle(color: AppColors.accentOrange, fontWeight: FontWeight.bold, fontSize: 13.5),
                ),
                Text(
                  'PTS:${selectedPlayer.points}  |  2P:${selectedPlayer.fg2Made}/${selectedPlayer.fg2Attempted}  |  3P:${selectedPlayer.fg3Made}/${selectedPlayer.fg3Attempted}  |  FT:${selectedPlayer.ftMade}/${selectedPlayer.ftAttempted}  |  REB:${selectedPlayer.totalRebounds}  |  STL:${selectedPlayer.stl}  |  TO:${selectedPlayer.to}  |  PF:${selectedPlayer.pf}',
                  style: const TextStyle(color: Colors.white, fontSize: 11.5),
                ),
              ],
            ),
    );

    final bottomControls = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(8)),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Wrap(
            spacing: 4,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('相手記録:', style: TextStyle(color: Colors.white70, fontSize: 12)),
              _MiniChipBtn(label: '+1', onTap: () => _recordAwayScore(1)),
              _MiniChipBtn(label: '+2', onTap: () => _recordAwayScore(2)),
              _MiniChipBtn(label: '+3', onTap: () => _recordAwayScore(3)),
              _MiniChipBtn(label: '相手F', color: AppColors.danger, onTap: _recordAwayFoul),
              const SizedBox(width: 4),
              _MiniChipBtn(label: '自TO', color: AppColors.secondaryBlue, onTap: () => setState(() => _homeTimeouts++)),
              _MiniChipBtn(label: '相手TO', color: AppColors.secondaryBlue, onTap: () => setState(() => _awayTimeouts++)),
            ],
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.amberAccent,
                  side: const BorderSide(color: Colors.amberAccent),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                ),
                onPressed: _events.isEmpty ? null : _undoLastEvent,
                icon: const Icon(Icons.undo, size: 15),
                label: const Text('1つ戻す', style: TextStyle(fontSize: 12)),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                ),
                onPressed: _showLiveBoxScoreModal,
                icon: const Icon(Icons.table_chart, size: 15),
                label: const Text('スタッツ表', style: TextStyle(fontSize: 12)),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accentOrange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                onPressed: _isSaving ? null : _finishAndSaveGame,
                icon: const Icon(Icons.save, size: 15),
                label: const Text('試合終了・保存', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ],
      ),
    );

    if (isMobilePortrait) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            statusBox,
            const SizedBox(height: 10),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 2.5,
              children: shotButtons.map((b) => _StatGridButton(spec: b)).toList(),
            ),
            const SizedBox(height: 10),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 3,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.75,
              children: otherButtons.map((b) => _StatGridButton(spec: b)).toList(),
            ),
            const SizedBox(height: 10),
            bottomControls,
            const SizedBox(height: 12),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          statusBox,
          const SizedBox(height: 8),
          Expanded(
            child: Row(
              children: shotButtons
                  .map((b) => Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: _StatGridButton(spec: b),
                        ),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Row(
              children: otherButtons
                  .map((b) => Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: _StatGridButton(spec: b),
                        ),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 8),
          bottomControls,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final teamName = ref.watch(currentTeamProvider)?.teamName ?? '自チーム';
    final selectedPlayer = _roster.where((p) => p.userId == _selectedPlayerId).firstOrNull;
    final qLabel = _currentQuarter <= _rule.quarterCount ? '${_currentQuarter}Q' : 'OT${_currentQuarter - _rule.quarterCount}';
    final isMobilePortrait = MediaQuery.of(context).size.width < 760;

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: SafeArea(
        child: Column(
          children: [
            _buildScoreboard(teamName, qLabel, isMobilePortrait),
            Expanded(
              child: isMobilePortrait
                  ? Column(
                      children: [
                        _buildRosterPane(isMobilePortrait: true),
                        Expanded(child: _buildActionPanel(selectedPlayer, isMobilePortrait: true)),
                      ],
                    )
                  : Row(
                      children: [
                        _buildRosterPane(isMobilePortrait: false),
                        Expanded(child: _buildActionPanel(selectedPlayer, isMobilePortrait: false)),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatBtnSpec {
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _StatBtnSpec(this.label, this.color, this.onTap);
}

class _StatGridButton extends StatelessWidget {
  final _StatBtnSpec spec;
  const _StatGridButton({required this.spec});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: spec.color,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: spec.onTap,
        borderRadius: BorderRadius.circular(10),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Text(
              spec.label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12.5),
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniChipBtn extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _MiniChipBtn({required this.label, this.color = const Color(0xFF475569), required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
        child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.bold)),
      ),
    );
  }
}
