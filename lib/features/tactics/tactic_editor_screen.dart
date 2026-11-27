import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../main.dart';
import '../team/team_provider.dart';
import '../team/team_settings_screen.dart';
import 'court_painter.dart';
import 'tactic_models.dart';

/// スクリーン発生時のスイッチ提案データ
class _ScreenSwitchPrompt {
  final String defenderA; // スクリーンに引っかかったDF (例: 'D1')
  final String defenderB; // スクリーナーのマークDF (例: 'D4')
  final String message;

  const _ScreenSwitchPrompt({
    required this.defenderA,
    required this.defenderB,
    required this.message,
  });
}

/// SCR-05: 作戦板エディタ v3（曲線軌跡＆カーブ調整・DF自動追尾＆スイッチ選択・AI人数連動）
class TacticEditorScreen extends ConsumerStatefulWidget {
  final LocalTactic? existingTactic;
  final bool isQuickWhiteboard;
  final bool readOnly;

  const TacticEditorScreen({
    super.key,
    this.existingTactic,
    this.isQuickWhiteboard = false,
    this.readOnly = false,
  });

  @override
  ConsumerState<TacticEditorScreen> createState() => _TacticEditorScreenState();
}

class _TacticEditorScreenState extends ConsumerState<TacticEditorScreen> {
  late TextEditingController _titleController;
  late TextEditingController _descController;
  late String _courtType;
  late List<TacticKeyframe> _frames;
  String _aiProvider = 'manual';

  int _currentFrameIdx = 0;
  // 'move' | 'pass' | 'dribble' | 'cut' | 'screen' | 'freehand' | 'eraser'
  String _toolMode = 'move';
  String _selectedColor = 'default';
  bool _autoArrowOnMove = true;
  bool _dfAutoFollow = true; // 初期状態は「自動追尾 ON」
  bool _showGhostPrevious = false;
  bool _showTrailsOnPlay = true;

  BoardStroke? _drawingStroke;
  String? _selectedTokenId;
  Offset? _dragStartNorm;
  Offset? _freeBallDragPos;
  _ScreenSwitchPrompt? _switchPrompt;

  // アニメーション再生用
  Timer? _playTimer;
  bool _isPlaying = false;
  double _animProgress = 0.0;
  double _playbackSpeed = 1.0;

  bool _isSaving = false;
  bool _isGeneratingAi = false;
  final List<Map<String, String>> _aiChatHistory = [];

  @override
  void initState() {
    super.initState();
    final t = widget.existingTactic;
    _titleController = TextEditingController(
      text: widget.isQuickWhiteboard ? 'クイックホワイトボード' : (t?.title ?? '新規セットプレー'),
    );
    _descController = TextEditingController(text: t?.description ?? '');
    _courtType = t?.courtType ?? 'half';
    _aiProvider = t?.aiProvider ?? 'manual';

    if (t != null) {
      final decoded = jsonDecode(t.keyframesJson) as List;
      _frames = decoded.map((e) => TacticKeyframe.fromJson(e as Map<String, dynamic>)).toList();
      if (_frames.isEmpty) _frames = [TacticKeyframe.initial(courtType: _courtType)];
    } else {
      _frames = [TacticKeyframe.initial(courtType: _courtType)];
    }
  }

  @override
  void dispose() {
    _playTimer?.cancel();
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  /// ゴール中心の正規化座標（DF自動追尾時の守備インライン計算用）
  Offset _goalCenterNorm() {
    if (_courtType == 'full') {
      return const Offset(0.93, 0.50);
    }
    return const Offset(0.50, 0.12);
  }

  /// オフェンス位置に対するディフェンスの最適守備位置（ゴール側に半歩寄ったインライン位置）
  Offset _computeDefenderFollowPos(Offset offensePos) {
    final goal = _goalCenterNorm();
    final toGoal = goal - offensePos;
    final dist = toGoal.distance;
    if (dist < 0.01) return offensePos;
    final dir = toGoal / dist;
    const guardGap = 0.075;
    final target = offensePos + dir * guardGap;
    return Offset(target.dx.clamp(0.04, 0.96), target.dy.clamp(0.04, 0.96));
  }

  /// オフェンス移動時に割り当てられているディフェンスを自動追尾させる
  List<BoardToken> _applyDefenderAutoFollow(TacticKeyframe frame, List<BoardToken> tokens, String movedOffenseId) {
    if (!_dfAutoFollow) return tokens;
    final offense = tokens.where((t) => t.id == movedOffenseId).firstOrNull;
    if (offense == null) return tokens;

    // このオフェンスをマークしているディフェンスを探す
    String? assignedDefId;
    frame.defenseAssignments.forEach((defId, offId) {
      if (offId == movedOffenseId) assignedDefId = defId;
    });
    if (assignedDefId == null) return tokens;

    final followPos = _computeDefenderFollowPos(Offset(offense.x, offense.y));
    return tokens.map((t) {
      if (t.id == assignedDefId && t.visible) {
        return t.copyWith(x: followPos.dx, y: followPos.dy);
      }
      return t;
    }).toList();
  }

  /// スクリーン接触判定（移動経路またはスクリーン線が他のディフェンス進路と交差・接近したか）
  void _detectScreenAndPromptSwitch(TacticKeyframe frame, Offset pStart, Offset pEnd, {String? moverOffenseId}) {
    if (!_dfAutoFollow) return;

    // 移動したオフェンスのマークマンを特定
    String? moverDefId;
    if (moverOffenseId != null) {
      frame.defenseAssignments.forEach((defId, offId) {
        if (offId == moverOffenseId) moverDefId = defId;
      });
    }

    // 経路の近くに別のディフェンス（スクリーンに引っかかる対象）がいるか探索
    BoardToken? screenedDefender;
    double bestDist = 0.075;
    for (final def in frame.tokens.where((t) => t.type == 'defense' && t.visible)) {
      if (def.id == moverDefId) continue;
      final defPos = Offset(def.x, def.y);
      final d = BoardStroke.distToSegment(defPos, pStart, pEnd);
      if (d < bestDist) {
        bestDist = d;
        screenedDefender = def;
      }
    }

    if (screenedDefender == null) return;

    // スクリーナー側のディフェンスを特定（moverDefId がなければ、スクリーン地点に最も近い別のDF）
    BoardToken? screenerDefender;
    if (moverDefId != null) {
      screenerDefender = frame.tokens.where((t) => t.id == moverDefId && t.visible).firstOrNull;
    } else {
      double minD = 0.14;
      for (final def in frame.tokens.where((t) => t.type == 'defense' && t.visible && t.id != screenedDefender!.id)) {
        final d = (Offset(def.x, def.y) - pEnd).distance;
        if (d < minD) {
          minD = d;
          screenerDefender = def;
        }
      }
    }

    if (screenerDefender != null) {
      setState(() {
        _switchPrompt = _ScreenSwitchPrompt(
          defenderA: screenedDefender!.id,
          defenderB: screenerDefender!.id,
          message: 'スクリーン検知: ${screenedDefender.label} と ${screenerDefender.label} をスイッチしますか？',
        );
      });
    }
  }

  /// スイッチ確定処理（現在のコマ以降のマーク担当を入れ替え、守備位置も即座にスナップ）
  void _executeDefenderSwitch(_ScreenSwitchPrompt prompt) {
    setState(() {
      for (int i = _currentFrameIdx; i < _frames.length; i++) {
        final f = _frames[i];
        final newAssign = Map<String, String>.from(f.defenseAssignments);
        final targetA = newAssign[prompt.defenderA];
        final targetB = newAssign[prompt.defenderB];
        if (targetA != null && targetB != null) {
          newAssign[prompt.defenderA] = targetB;
          newAssign[prompt.defenderB] = targetA;
        }

        // 現在のコマでは入れ替わったマーク先へ守備位置も更新
        List<BoardToken> updatedTokens = f.tokens;
        if (i == _currentFrameIdx) {
          updatedTokens = f.tokens.map((t) {
            if (t.id == prompt.defenderA && targetB != null) {
              final off = f.tokens.firstWhere((o) => o.id == targetB);
              final pos = _computeDefenderFollowPos(Offset(off.x, off.y));
              return t.copyWith(x: pos.dx, y: pos.dy);
            }
            if (t.id == prompt.defenderB && targetA != null) {
              final off = f.tokens.firstWhere((o) => o.id == targetA);
              final pos = _computeDefenderFollowPos(Offset(off.x, off.y));
              return t.copyWith(x: pos.dx, y: pos.dy);
            }
            return t;
          }).toList();
        }

        _frames[i] = f.copyWith(defenseAssignments: newAssign, tokens: updatedTokens);
      }
      _switchPrompt = null;
    });
    _showSnack('ディフェンスをスイッチしました');
  }

  /// 移動開始点と終了点から自然な曲線制御点を初期生成（ラウンドカット方向へ少し膨らませる）
  Offset _createDefaultCurveControl(Offset start, Offset end) {
    final mid = Offset((start.dx + end.dx) / 2, (start.dy + end.dy) / 2);
    final diff = end - start;
    final len = diff.distance;
    if (len < 0.01) return mid;
    // コート中心から外側へ膨らむ向きに法線ベクトルを設定
    final perp = Offset(-diff.dy / len, diff.dx / len);
    final courtCenter = _courtType == 'full' ? const Offset(0.75, 0.50) : const Offset(0.50, 0.42);
    final outwardSign = ((mid + perp) - courtCenter).distance >= ((mid - perp) - courtCenter).distance ? 1.0 : -1.0;
    final bulge = (len * 0.24).clamp(0.025, 0.09);
    return Offset(
      (mid.dx + perp.dx * bulge * outwardSign).clamp(0.02, 0.98),
      (mid.dy + perp.dy * bulge * outwardSign).clamp(0.02, 0.98),
    );
  }

  int _visibleCount(String type) {
    return _frames[_currentFrameIdx].tokens.where((t) => t.type == type && t.visible).length;
  }

  void _updateTeamCount(String type, int delta) {
    final currentCount = _visibleCount(type);
    final minCount = type == 'offense' ? 1 : 0;
    final nextCount = (currentCount + delta).clamp(minCount, 5);
    if (nextCount == currentCount) return;

    final prefix = type == 'offense' ? 'O' : 'D';
    final visibleIds = List.generate(nextCount, (i) => '$prefix${i + 1}').toSet();

    setState(() {
      _frames = _frames.map((frame) {
        final updatedTokens = frame.tokens.map((t) {
          if (t.type != type) return t;
          return t.copyWith(visible: visibleIds.contains(t.id));
        }).toList();

        String? holder = frame.ballHolderId;
        if (holder != null && !visibleIds.contains(holder) && type == 'offense') {
          holder = 'O1';
        }
        return frame.copyWith(tokens: updatedTokens, ballHolderId: holder);
      }).toList();
    });
  }

  Future<void> _openRosterAssignDialog(List<TeamMemberItem> members) async {
    final currentTokens = _frames[_currentFrameIdx].tokens.where((t) => t.type == 'offense').toList();
    final Map<String, String> labels = {for (final t in currentTokens) t.id: t.label};

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('コマへのメンバー・背番号割り当て'),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  '各ポジション（1〜5）にチームの選手・背番号を割り当てられます。',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
                const SizedBox(height: 12),
                ...currentTokens.map((t) {
                  final posNum = t.id.replaceAll('O', '');
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        SizedBox(width: 64, child: Text('Pos $posNum', style: const TextStyle(fontWeight: FontWeight.bold))),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: labels[t.id],
                            isDense: true,
                            decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                            items: [
                              DropdownMenuItem(value: posNum, child: Text('デフォルト ($posNum)')),
                              ...members.map((m) {
                                final shortLabel = m.uniformNumber != null
                                    ? '#${m.uniformNumber}'
                                    : (m.displayName.length > 3 ? m.displayName.substring(0, 3) : m.displayName);
                                final display = m.uniformNumber != null
                                    ? '#${m.uniformNumber} ${m.displayName}'
                                    : m.displayName;
                                return DropdownMenuItem(value: shortLabel, child: Text(display, overflow: TextOverflow.ellipsis));
                              }),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setDialogState(() => labels[t.id] = val);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('キャンセル')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('反映する')),
          ],
        ),
      ),
    );

    if (confirmed != true) return;
    setState(() {
      _frames = _frames.map((frame) {
        final updated = frame.tokens.map((t) {
          if (labels.containsKey(t.id)) {
            return t.copyWith(label: labels[t.id]);
          }
          return t;
        }).toList();
        return frame.copyWith(tokens: updated);
      }).toList();
    });
  }

  void _handleTokenTap(BoardToken tapped, bool canEdit) {
    if (!canEdit || _isPlaying) return;
    final frame = _frames[_currentFrameIdx];

    if (_selectedTokenId != null &&
        _selectedTokenId == frame.ballHolderId &&
        tapped.type == 'offense' &&
        tapped.id != frame.ballHolderId) {
      final sender = frame.tokens.firstWhere((t) => t.id == frame.ballHolderId);
      final passStroke = BoardStroke(
        id: const Uuid().v4(),
        lineType: 'pass',
        colorHex: _selectedColor,
        points: [Offset(sender.x, sender.y), Offset(tapped.x, tapped.y)],
      );
      setState(() {
        _frames[_currentFrameIdx] = frame.copyWith(
          ballHolderId: tapped.id,
          strokes: [...frame.strokes, passStroke],
        );
        _selectedTokenId = tapped.id;
      });
      _showSnack('${sender.label} → ${tapped.label} へパス');
      return;
    }

    setState(() {
      _selectedTokenId = (_selectedTokenId == tapped.id) ? null : tapped.id;
    });
  }

  void _togglePlay() {
    if (_frames.length < 2) {
      _showSnack('連続再生するには2コマ以上のステップを追加してください');
      return;
    }

    if (_isPlaying) {
      _playTimer?.cancel();
      setState(() {
        _isPlaying = false;
        _animProgress = 0.0;
      });
      return;
    }

    setState(() {
      _isPlaying = true;
      _selectedTokenId = null;
      _switchPrompt = null;
      if (_currentFrameIdx >= _frames.length - 1) {
        _currentFrameIdx = 0;
      }
      _animProgress = 0.0;
    });

    _playTimer = Timer.periodic(const Duration(milliseconds: 30), (timer) {
      if (!mounted) return;
      setState(() {
        _animProgress += 0.028 * _playbackSpeed;
        if (_animProgress >= 1.0) {
          _animProgress = 0.0;
          if (_currentFrameIdx < _frames.length - 2) {
            _currentFrameIdx++;
          } else {
            _currentFrameIdx = _frames.length - 1;
            _isPlaying = false;
            timer.cancel();
          }
        }
      });
    });
  }

  void _stepFrame(int delta) {
    if (_isPlaying) return;
    final nextIdx = (_currentFrameIdx + delta).clamp(0, _frames.length - 1);
    setState(() {
      _currentFrameIdx = nextIdx;
      _selectedTokenId = null;
      _switchPrompt = null;
    });
  }

  void _addNextFrame() {
    final current = _frames[_currentFrameIdx];
    final clonedTokens = current.tokens
        .map((t) => BoardToken(id: t.id, label: t.label, type: t.type, x: t.x, y: t.y, visible: t.visible))
        .toList();
    final newFrame = TacticKeyframe(
      stepIndex: _frames.length,
      note: 'ステップ ${_frames.length + 1}',
      ballHolderId: current.ballHolderId,
      freeBallPos: current.freeBallPos,
      defenseAssignments: Map<String, String>.from(current.defenseAssignments),
      tokens: clonedTokens,
      strokes: const [],
    );
    setState(() {
      _frames.insert(_currentFrameIdx + 1, newFrame);
      _currentFrameIdx++;
      _selectedTokenId = null;
      _switchPrompt = null;
    });
  }

  void _deleteCurrentFrame() {
    if (_frames.length <= 1) return;
    setState(() {
      _frames.removeAt(_currentFrameIdx);
      if (_currentFrameIdx >= _frames.length) {
        _currentFrameIdx = _frames.length - 1;
      }
      _selectedTokenId = null;
      _switchPrompt = null;
    });
  }

  Future<void> _openAiGeneratorDialog() async {
    final ofCount = _visibleCount('offense');
    final dfCount = _visibleCount('defense');
    final promptController = TextEditingController();
    String mode = (_frames.length > 1 || _aiChatHistory.isNotEmpty) ? 'refine' : 'create';

    final createPresets = [
      'ハイピック＆ロールからコーナーのシューターへキックアウトするセットプレー',
      '対2-3ゾーンディフェンスをハイポスト経由で崩すオフェンス',
      'エンドラインからのインバウンドプレー（エレベータースクリーンで3Pシュート）',
      'ホーンズ（Horns）セットからエルボーの4番を経由したバックドアカット',
    ];

    final refinePresets = [
      'Step 2 のスクリーンの角度をもっとゴール向きに変えて',
      'インサイドが混んでいるので5番を逆サイドのローポストへ逃がしてスペースを空けて',
      'ディフェンスがスイッチしてきた想定の動きに修正して',
      '最後に逆サイドのコーナーへパスを出して3Pシュートを打つステップを追加して',
    ];

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final presets = mode == 'refine' ? refinePresets : createPresets;
          return AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.auto_awesome, color: AppColors.accentOrange),
                const SizedBox(width: 8),
                const Expanded(child: Text('AI 戦術生成＆対話ブラッシュアップ', style: TextStyle(fontSize: 16))),
                if (_aiChatHistory.isNotEmpty)
                  TextButton(
                    onPressed: () {
                      setState(() => _aiChatHistory.clear());
                      setDialogState(() {});
                    },
                    child: const Text('履歴クリア', style: TextStyle(fontSize: 11)),
                  ),
              ],
            ),
            content: SizedBox(
              width: 500,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SegmentedButton<String>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: 'refine',
                          icon: Icon(Icons.chat_bubble_outline, size: 16),
                          label: Text('現在の盤面を対話修正', style: TextStyle(fontSize: 12)),
                        ),
                        ButtonSegment(
                          value: 'create',
                          icon: Icon(Icons.add_circle_outline, size: 16),
                          label: Text('ゼロから新規作成', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                      selected: {mode},
                      onSelectionChanged: (s) => setDialogState(() => mode = s.first),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.primaryNavy.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        mode == 'refine'
                            ? '現在の盤面（${_frames.length}ステップ / ${ofCount}on$dfCount）を引き継いでAIと壁打ち修正します'
                            : '設定条件（${ofCount}on$dfCount / ${_courtType == "full" ? "フルコート" : "ハーフコート"}）で新規戦術を構築します',
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppColors.primaryNavy),
                      ),
                    ),
                    if (_aiChatHistory.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        constraints: const BoxConstraints(maxHeight: 150),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: _aiChatHistory.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 6),
                          itemBuilder: (_, idx) {
                            final msg = _aiChatHistory[idx];
                            final isUser = msg['role'] == 'user';
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  isUser ? Icons.person : Icons.auto_awesome,
                                  size: 14,
                                  color: isUser ? AppColors.primaryNavy : AppColors.accentOrange,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    msg['text'] ?? '',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: isUser ? FontWeight.bold : FontWeight.normal,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: presets.map((p) {
                        return ActionChip(
                          label: Text(p, style: const TextStyle(fontSize: 11)),
                          onPressed: () => promptController.text = p,
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: promptController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: mode == 'refine'
                            ? '例: Step 2で4番のスクリーン位置をもっと高くして、3番をコーナーへ開かせて...'
                            : '作りたい戦術の内容やディフェンス対策を入力...',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('キャンセル')),
              ElevatedButton.icon(
                onPressed: () {
                  if (promptController.text.trim().isNotEmpty) {
                    Navigator.pop(ctx, {'prompt': promptController.text.trim(), 'mode': mode});
                  }
                },
                icon: Icon(mode == 'refine' ? Icons.send : Icons.auto_awesome, size: 17),
                label: Text(mode == 'refine' ? '指示を送って盤面を更新' : 'AIで新規生成'),
              ),
            ],
          );
        },
      ),
    );

    if (result == null) return;
    final prompt = result['prompt']!;
    final selectedMode = result['mode']!;
    final team = ref.read(currentTeamProvider);
    if (team == null) return;

    setState(() => _isGeneratingAi = true);
    try {
      final res = await Supabase.instance.client.functions.invoke(
        'generate-tactic-ai',
        body: {
          'team_id': team.teamId,
          'prompt': prompt,
          'court_type': _courtType,
          'offense_count': ofCount,
          'defense_count': dfCount,
          'mode': selectedMode,
          if (selectedMode == 'refine')
            'current_keyframes': _frames.map((f) => f.toJson()).toList(),
          'chat_history': _aiChatHistory.length > 6
              ? _aiChatHistory.sublist(_aiChatHistory.length - 6)
              : _aiChatHistory,
        },
      );

      final data = res.data as Map<String, dynamic>;
      if (data['error'] != null) {
        throw Exception(data['error']);
      }

      final generatedFramesRaw = (data['keyframes'] as List? ?? []);
      if (generatedFramesRaw.isNotEmpty) {
        final coachReply = (data['coach_reply'] as String?) ?? '盤面を更新しました。';
        setState(() {
          if (selectedMode == 'create') {
            _aiChatHistory.clear();
          }
          _aiChatHistory.add({'role': 'user', 'text': prompt});
          _aiChatHistory.add({'role': 'ai', 'text': coachReply});

          _titleController.text = (data['title'] as String?) ?? _titleController.text;
          _descController.text = (data['description'] as String?) ?? _descController.text;
          _aiProvider = (data['ai_provider'] as String?) ?? 'gemini';
          _frames = generatedFramesRaw
              .map((e) => TacticKeyframe.fromJson(e as Map<String, dynamic>))
              .toList();
          _currentFrameIdx = 0;
          _switchPrompt = null;
        });
        _showSnack('AIコーチ: $coachReply');
      }
    } catch (e) {
      _showSnack('AI戦術生成に失敗しました: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isGeneratingAi = false);
    }
  }

  Future<void> _save() async {
    final team = ref.read(currentTeamProvider);
    if (team == null) return;
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      _showSnack('作戦タイトルを入力してください', isError: true);
      return;
    }

    setState(() => _isSaving = true);
    try {
      await saveTactic(
        db: ref.read(appDatabaseProvider),
        team: team,
        existingId: widget.existingTactic?.id,
        title: title,
        courtType: _courtType,
        description: _descController.text.trim(),
        keyframes: _frames,
        aiProvider: _aiProvider,
      );
      if (!mounted) return;
      _showSnack('作戦「$title」を保存しました');
      context.pop();
    } catch (e) {
      _showSnack('保存エラー: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: isError ? AppColors.danger : AppColors.success, duration: const Duration(seconds: 2)),
    );
  }

  /// 再生中の駒座標補間計算（曲線矢印が設定されている場合はベジェ曲線に沿って移動）
  List<BoardToken> _getInterpolatedTokens() {
    final current = _frames[_currentFrameIdx];
    if (!_isPlaying || _currentFrameIdx >= _frames.length - 1) {
      return current.tokens;
    }
    final next = _frames[_currentFrameIdx + 1];
    return current.tokens.map((t1) {
      final t2 = next.tokens.firstWhere((t) => t.id == t1.id, orElse: () => t1);
      final curveStroke = current.strokes.where((s) => s.linkedTokenId == t1.id && s.controlPoint != null).firstOrNull;
      if (curveStroke != null) {
        final pos = BoardStroke.evaluateQuadraticBezier(
          Offset(t1.x, t1.y),
          curveStroke.controlPoint!,
          Offset(t2.x, t2.y),
          _animProgress,
        );
        return t1.copyWith(x: pos.dx, y: pos.dy);
      }
      final ix = t1.x + (t2.x - t1.x) * _animProgress;
      final iy = t1.y + (t2.y - t1.y) * _animProgress;
      return t1.copyWith(x: ix, y: iy);
    }).toList();
  }

  Offset _getInterpolatedBallPos() {
    if (_freeBallDragPos != null) return _freeBallDragPos!;
    final current = _frames[_currentFrameIdx];
    final p1 = current.resolveBallPosition();
    if (!_isPlaying || _currentFrameIdx >= _frames.length - 1) {
      return p1;
    }
    final next = _frames[_currentFrameIdx + 1];
    final p2 = next.resolveBallPosition();
    return Offset(
      p1.dx + (p2.dx - p1.dx) * _animProgress,
      p1.dy + (p2.dy - p1.dy) * _animProgress,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentTeam = ref.watch(currentTeamProvider);
    final members = currentTeam != null
        ? (ref.watch(teamMembersListProvider(currentTeam.teamId)).valueOrNull ?? [])
        : <TeamMemberItem>[];

    final canEdit = !widget.readOnly && (widget.isQuickWhiteboard || (currentTeam?.hasCreatePermission ?? false));
    final currentFrame = _frames[_currentFrameIdx];
    final prevFrame = (_showGhostPrevious && _currentFrameIdx > 0 && !_isPlaying)
        ? _frames[_currentFrameIdx - 1]
        : null;
    final displayTokens = _getInterpolatedTokens();
    final ballPos = _getInterpolatedBallPos();

    final isCompactWidth = MediaQuery.of(context).size.width < 760;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 8,
        title: Row(
          children: [
            if (widget.isQuickWhiteboard)
              Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: AppColors.accentOrange, borderRadius: BorderRadius.circular(6)),
                child: const Text('即時ホワイトボード', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
              ),
            Expanded(
              child: TextField(
                controller: _titleController,
                enabled: canEdit,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                decoration: const InputDecoration(
                  isDense: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white)),
                ),
              ),
            ),
          ],
        ),
        actions: [
          if (canEdit) ...[
            if (members.isNotEmpty)
              IconButton(
                tooltip: 'コマへ選手・背番号を割り当て',
                icon: const Icon(Icons.badge_outlined),
                onPressed: () => _openRosterAssignDialog(members),
              ),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              onPressed: _isGeneratingAi ? null : _openAiGeneratorDialog,
              icon: _isGeneratingAi
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.auto_awesome, color: AppColors.accentOrange),
              label: Text(isCompactWidth ? 'AI' : 'AI戦術生成'),
            ),
            if (!widget.isQuickWhiteboard)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _save,
                  icon: const Icon(Icons.save, size: 17),
                  label: const Text('保存'),
                ),
              )
            else
              IconButton(
                tooltip: '盤面を全消去（リセット）',
                icon: const Icon(Icons.refresh),
                onPressed: () {
                  setState(() {
                    _frames = [TacticKeyframe.initial(courtType: _courtType)];
                    _currentFrameIdx = 0;
                    _selectedTokenId = null;
                    _switchPrompt = null;
                  });
                },
              ),
          ],
        ],
      ),
      body: Row(
        children: [
          // 左側：描画ツール＆カラー＆コート切替パレット
          if (canEdit)
            Container(
              width: isCompactWidth ? 58 : 74,
              color: AppColors.cardLight,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    _ToolBtn(
                      icon: Icons.open_with,
                      label: '移動',
                      selected: _toolMode == 'move',
                      onTap: () => setState(() => _toolMode = 'move'),
                    ),
                    InkWell(
                      onTap: () => setState(() => _autoArrowOnMove = !_autoArrowOnMove),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          children: [
                            Icon(
                              _autoArrowOnMove ? Icons.gesture : Icons.do_not_disturb_on_outlined,
                              size: 16,
                              color: _autoArrowOnMove ? AppColors.success : AppColors.textMuted,
                            ),
                            Text(
                              _autoArrowOnMove ? '曲線矢印ON' : '矢印なし',
                              style: TextStyle(fontSize: 8.5, color: _autoArrowOnMove ? AppColors.success : AppColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Divider(height: 8),
                    _ToolBtn(
                      icon: Icons.arrow_right_alt,
                      label: 'パス',
                      selected: _toolMode == 'pass',
                      onTap: () => setState(() => _toolMode = 'pass'),
                    ),
                    _ToolBtn(
                      icon: Icons.waves,
                      label: 'ドリブル',
                      selected: _toolMode == 'dribble',
                      onTap: () => setState(() => _toolMode = 'dribble'),
                    ),
                    _ToolBtn(
                      icon: Icons.north_east,
                      label: 'カット',
                      selected: _toolMode == 'cut',
                      onTap: () => setState(() => _toolMode = 'cut'),
                    ),
                    _ToolBtn(
                      icon: Icons.vertical_align_top,
                      label: 'スクリーン',
                      selected: _toolMode == 'screen',
                      onTap: () => setState(() => _toolMode = 'screen'),
                    ),
                    _ToolBtn(
                      icon: Icons.edit,
                      label: 'ペン',
                      selected: _toolMode == 'freehand',
                      onTap: () => setState(() => _toolMode = 'freehand'),
                    ),
                    _ToolBtn(
                      icon: Icons.auto_fix_normal,
                      label: '消しゴム',
                      selected: _toolMode == 'eraser',
                      onTap: () => setState(() => _toolMode = 'eraser'),
                    ),
                    const Divider(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _ColorDot(
                          color: AppColors.primaryNavy,
                          selected: _selectedColor == 'default',
                          onTap: () => setState(() => _selectedColor = 'default'),
                        ),
                        const SizedBox(width: 4),
                        _ColorDot(
                          color: const Color(0xFFDC2626),
                          selected: _selectedColor == 'red',
                          onTap: () => setState(() => _selectedColor = 'red'),
                        ),
                        const SizedBox(width: 4),
                        _ColorDot(
                          color: const Color(0xFF2563EB),
                          selected: _selectedColor == 'blue',
                          onTap: () => setState(() => _selectedColor = 'blue'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    IconButton(
                      tooltip: '直前の線を1つ戻す',
                      icon: const Icon(Icons.undo, size: 20),
                      onPressed: currentFrame.strokes.isEmpty
                          ? null
                          : () {
                              setState(() {
                                final updated = List<BoardStroke>.from(currentFrame.strokes)..removeLast();
                                _frames[_currentFrameIdx] = currentFrame.copyWith(strokes: updated);
                              });
                            },
                    ),
                    IconButton(
                      tooltip: 'コート切替（ハーフ/オール）',
                      icon: const Icon(Icons.aspect_ratio, size: 20),
                      onPressed: () {
                        setState(() {
                          _courtType = _courtType == 'half' ? 'full' : 'half';
                          _frames = [TacticKeyframe.initial(courtType: _courtType)];
                          _currentFrameIdx = 0;
                          _selectedTokenId = null;
                          _switchPrompt = null;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),

          // 中央：バスケットボールコート Canvas＋ドラッグ可能な駒・カーブハンドル・スイッチ確認バー
          Expanded(
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: _courtType == 'full' ? (1800.0 / 1000.0) : (15.0 / 14.0),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final w = constraints.maxWidth;
                          final h = constraints.maxHeight;

                          return GestureDetector(
                            onTapDown: (!canEdit || _toolMode != 'eraser' || _isPlaying)
                                ? null
                                : (details) {
                                    final tapNorm = Offset(details.localPosition.dx / w, details.localPosition.dy / h);
                                    final idx = currentFrame.strokes.lastIndexWhere((s) => s.isNear(tapNorm));
                                    if (idx != -1) {
                                      setState(() {
                                        final updated = List<BoardStroke>.from(currentFrame.strokes)..removeAt(idx);
                                        _frames[_currentFrameIdx] = currentFrame.copyWith(strokes: updated);
                                      });
                                    }
                                  },
                            onPanStart: (!canEdit || _toolMode == 'move' || _toolMode == 'eraser' || _isPlaying)
                                ? null
                                : (details) {
                                    final norm = Offset(
                                      (details.localPosition.dx / w).clamp(0.0, 1.0),
                                      (details.localPosition.dy / h).clamp(0.0, 1.0),
                                    );
                                    setState(() {
                                      _drawingStroke = BoardStroke(
                                        id: const Uuid().v4(),
                                        lineType: _toolMode,
                                        colorHex: _selectedColor,
                                        points: [norm],
                                      );
                                    });
                                  },
                            onPanUpdate: (!canEdit || _toolMode == 'move' || _toolMode == 'eraser' || _isPlaying)
                                ? null
                                : (details) {
                                    if (_drawingStroke == null) return;
                                    final norm = Offset(
                                      (details.localPosition.dx / w).clamp(0.0, 1.0),
                                      (details.localPosition.dy / h).clamp(0.0, 1.0),
                                    );
                                    setState(() {
                                      _drawingStroke = BoardStroke(
                                        id: _drawingStroke!.id,
                                        lineType: _drawingStroke!.lineType,
                                        colorHex: _drawingStroke!.colorHex,
                                        points: [..._drawingStroke!.points, norm],
                                      );
                                    });
                                  },
                            onPanEnd: (!canEdit || _toolMode == 'move' || _toolMode == 'eraser' || _isPlaying)
                                ? null
                                : (_) {
                                    if (_drawingStroke != null && _drawingStroke!.points.length >= 2) {
                                      final finished = _drawingStroke!;
                                      setState(() {
                                        final updatedStrokes = [...currentFrame.strokes, finished];
                                        _frames[_currentFrameIdx] = currentFrame.copyWith(strokes: updatedStrokes);
                                        _drawingStroke = null;
                                      });
                                      // スクリーン線を引いた場合もスイッチ検知
                                      if (finished.lineType == 'screen') {
                                        _detectScreenAndPromptSwitch(
                                          _frames[_currentFrameIdx],
                                          finished.points.first,
                                          finished.points.last,
                                        );
                                      }
                                    } else {
                                      setState(() => _drawingStroke = null);
                                    }
                                  },
                            child: Stack(
                              children: [
                                CustomPaint(
                                  size: Size(w, h),
                                  painter: BasketballCourtPainter(
                                    courtType: _courtType,
                                    strokes: currentFrame.strokes,
                                    activeStroke: _drawingStroke,
                                    showStrokes: !_isPlaying || _showTrailsOnPlay,
                                  ),
                                ),

                                // 1コマ前の残像（ゴースト表示）
                                if (prevFrame != null)
                                  ...prevFrame.tokens.where((t) => t.visible).map((ghost) {
                                    const size = 32.0;
                                    return Positioned(
                                      left: ghost.x * w - size / 2,
                                      top: ghost.y * h - size / 2,
                                      child: IgnorePointer(
                                        child: Opacity(
                                          opacity: 0.30,
                                          child: Container(
                                            width: size,
                                            height: size,
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                              color: ghost.type == 'offense' ? AppColors.accentOrange : AppColors.primaryNavy,
                                              shape: BoxShape.circle,
                                              border: Border.all(color: Colors.white, width: 1.5),
                                            ),
                                            child: Text(ghost.label, style: const TextStyle(color: Colors.white, fontSize: 11)),
                                          ),
                                        ),
                                      ),
                                    );
                                  }),

                                // 曲線矢印のカーブ調整ハンドル（編集時のみ表示・ドラッグで曲率変更）
                                if (canEdit && !_isPlaying)
                                  ...currentFrame.strokes.map((stroke) {
                                    final handlePos = stroke.resolveHandlePosition();
                                    if (handlePos == null) return const SizedBox.shrink();
                                    return Positioned(
                                      left: handlePos.dx * w - 9,
                                      top: handlePos.dy * h - 9,
                                      child: GestureDetector(
                                        onPanUpdate: (details) {
                                          final nextPeak = Offset(
                                            (handlePos.dx + details.delta.dx / w).clamp(0.02, 0.98),
                                            (handlePos.dy + details.delta.dy / h).clamp(0.02, 0.98),
                                          );
                                          final newCtrl = BoardStroke.controlPointFromPeak(
                                            stroke.points.first,
                                            nextPeak,
                                            stroke.points.last,
                                          );
                                          setState(() {
                                            final updatedStrokes = currentFrame.strokes.map((s) {
                                              if (s.id != stroke.id) return s;
                                              return s.copyWith(controlPoint: newCtrl);
                                            }).toList();
                                            _frames[_currentFrameIdx] = currentFrame.copyWith(strokes: updatedStrokes);
                                          });
                                        },
                                        child: Tooltip(
                                          message: 'ドラッグで曲線の膨らみを調整',
                                          child: Container(
                                            width: 18,
                                            height: 18,
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFFACC15),
                                              shape: BoxShape.circle,
                                              border: Border.all(color: AppColors.primaryNavy, width: 1.8),
                                              boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 2)],
                                            ),
                                            child: const Icon(Icons.open_with, size: 10, color: AppColors.primaryNavy),
                                          ),
                                        ),
                                      ),
                                    );
                                  }),

                                // 駒（オフェンス・ディフェンス）配置
                                ...displayTokens.where((t) => t.visible).map((token) {
                                  final tokenSize = isCompactWidth ? 30.0 : 35.0;
                                  final isSelected = _selectedTokenId == token.id;
                                  final isBallHolder = currentFrame.ballHolderId == token.id;
                                  final color = token.type == 'offense' ? AppColors.accentOrange : AppColors.primaryNavy;

                                  return Positioned(
                                    left: token.x * w - tokenSize / 2,
                                    top: token.y * h - tokenSize / 2,
                                    child: GestureDetector(
                                      onTap: () => _handleTokenTap(token, canEdit),
                                      onPanStart: (!canEdit || _toolMode != 'move' || _isPlaying)
                                          ? null
                                          : (_) {
                                              _dragStartNorm = Offset(token.x, token.y);
                                              setState(() => _selectedTokenId = token.id);
                                            },
                                      onPanUpdate: (!canEdit || _toolMode != 'move' || _isPlaying)
                                          ? null
                                          : (details) {
                                              setState(() {
                                                var updatedTokens = currentFrame.tokens.map((t) {
                                                  if (t.id != token.id) return t;
                                                  return t.copyWith(
                                                    x: t.x + details.delta.dx / w,
                                                    y: t.y + details.delta.dy / h,
                                                  );
                                                }).toList();

                                                // オフェンス移動時は担当ディフェンスを自動追尾
                                                if (token.type == 'offense') {
                                                  updatedTokens = _applyDefenderAutoFollow(
                                                    currentFrame,
                                                    updatedTokens,
                                                    token.id,
                                                  );
                                                }
                                                _frames[_currentFrameIdx] = currentFrame.copyWith(tokens: updatedTokens);
                                              });
                                            },
                                      onPanEnd: (!canEdit || _toolMode != 'move' || _isPlaying)
                                          ? null
                                          : (_) {
                                              if (_dragStartNorm != null) {
                                                final movedToken = _frames[_currentFrameIdx]
                                                    .tokens
                                                    .firstWhere((t) => t.id == token.id);
                                                final endNorm = Offset(movedToken.x, movedToken.y);
                                                if ((endNorm - _dragStartNorm!).distance > 0.03) {
                                                  // オフェンス移動時は曲線矢印を自動生成（DF手動調整時は矢印を描かない）
                                                  if (_autoArrowOnMove && token.type == 'offense') {
                                                    final lineKind = isBallHolder ? 'dribble' : 'cut';
                                                    final autoStroke = BoardStroke(
                                                      id: const Uuid().v4(),
                                                      lineType: lineKind,
                                                      colorHex: _selectedColor,
                                                      points: [_dragStartNorm!, endNorm],
                                                      controlPoint: _createDefaultCurveControl(_dragStartNorm!, endNorm),
                                                      linkedTokenId: token.id,
                                                    );
                                                    setState(() {
                                                      _frames[_currentFrameIdx] = _frames[_currentFrameIdx].copyWith(
                                                        strokes: [..._frames[_currentFrameIdx].strokes, autoStroke],
                                                      );
                                                    });
                                                  }

                                                  // オフェンス移動が他のDF進路（スクリーン）と交差したかチェック
                                                  if (token.type == 'offense') {
                                                    _detectScreenAndPromptSwitch(
                                                      _frames[_currentFrameIdx],
                                                      _dragStartNorm!,
                                                      endNorm,
                                                      moverOffenseId: token.id,
                                                    );
                                                  }
                                                }
                                              }
                                              _dragStartNorm = null;
                                            },
                                      child: Container(
                                        width: tokenSize,
                                        height: tokenSize,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: color,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: isSelected ? const Color(0xFFFACC15) : Colors.white,
                                            width: isSelected ? 3.2 : 2.0,
                                          ),
                                          boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 3, offset: Offset(0, 2))],
                                        ),
                                        child: Text(
                                          token.label,
                                          style: AppTheme.tabularNumber(fontSize: token.label.length >= 3 ? 10.5 : 13, color: Colors.white),
                                        ),
                                      ),
                                    ),
                                  );
                                }),

                                // バスケットボール（保持者に自動追従／単体ドラッグでパス）
                                Positioned(
                                  left: ballPos.dx * w - 12,
                                  top: ballPos.dy * h - 12,
                                  child: GestureDetector(
                                    onPanStart: (!canEdit || _isPlaying)
                                        ? null
                                        : (_) {
                                            setState(() => _freeBallDragPos = ballPos);
                                          },
                                    onPanUpdate: (!canEdit || _isPlaying)
                                        ? null
                                        : (details) {
                                            if (_freeBallDragPos == null) return;
                                            setState(() {
                                              _freeBallDragPos = Offset(
                                                (_freeBallDragPos!.dx + details.delta.dx / w).clamp(0.02, 0.98),
                                                (_freeBallDragPos!.dy + details.delta.dy / h).clamp(0.02, 0.98),
                                              );
                                            });
                                          },
                                    onPanEnd: (!canEdit || _isPlaying)
                                        ? null
                                        : (_) {
                                            if (_freeBallDragPos == null) return;
                                            final dropPos = _freeBallDragPos!;
                                            BoardToken? receiver;
                                            double minDist = 0.08;
                                            for (final t in currentFrame.tokens.where((t) => t.type == 'offense' && t.visible)) {
                                              final d = (Offset(t.x, t.y) - dropPos).distance;
                                              if (d < minDist) {
                                                minDist = d;
                                                receiver = t;
                                              }
                                            }

                                            final startBall = currentFrame.resolveBallPosition();
                                            if (receiver != null && receiver.id != currentFrame.ballHolderId) {
                                              final passStroke = BoardStroke(
                                                id: const Uuid().v4(),
                                                lineType: 'pass',
                                                colorHex: _selectedColor,
                                                points: [startBall, Offset(receiver.x, receiver.y)],
                                              );
                                              setState(() {
                                                _frames[_currentFrameIdx] = currentFrame.copyWith(
                                                  ballHolderId: receiver!.id,
                                                  strokes: [...currentFrame.strokes, passStroke],
                                                );
                                                _freeBallDragPos = null;
                                              });
                                              _showSnack('${receiver.label} へパス');
                                            } else {
                                              setState(() => _freeBallDragPos = null);
                                            }
                                          },
                                    child: Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF9A3412),
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.white, width: 1.8),
                                        boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 3)],
                                      ),
                                      child: const Icon(Icons.sports_basketball, size: 15, color: Colors.white),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),

                // スクリーン検知時のスイッチ選択フローティングバー
                if (_switchPrompt != null && canEdit)
                  Positioned(
                    top: 14,
                    left: 16,
                    right: 16,
                    child: Center(
                      child: Material(
                        elevation: 6,
                        borderRadius: BorderRadius.circular(10),
                        color: AppColors.primaryNavy,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          child: Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 10,
                            children: [
                              const Icon(Icons.swap_horiz, color: AppColors.accentOrange, size: 20),
                              Text(
                                _switchPrompt!.message,
                                style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.bold),
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.accentOrange,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  minimumSize: Size.zero,
                                ),
                                onPressed: () => _executeDefenderSwitch(_switchPrompt!),
                                child: const Text('スイッチする', style: TextStyle(fontSize: 11.5)),
                              ),
                              TextButton(
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.white70,
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                  minimumSize: Size.zero,
                                ),
                                onPressed: () => setState(() => _switchPrompt = null),
                                child: const Text('しない（追走）', style: TextStyle(fontSize: 11.5)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // 右側：再生コントロール・DF追尾トグル・人数スピナー・ステップ管理・解説パネル
          Container(
            width: isCompactWidth ? 215 : 254,
            color: AppColors.cardLight,
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. 再生＆ステップ送りコントロール
                Row(
                  children: [
                    IconButton(
                      tooltip: '前のステップへ',
                      icon: const Icon(Icons.skip_previous),
                      onPressed: (_isPlaying || _currentFrameIdx <= 0) ? null : () => _stepFrame(-1),
                    ),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          backgroundColor: _isPlaying ? AppColors.danger : AppColors.success,
                        ),
                        onPressed: _togglePlay,
                        icon: Icon(_isPlaying ? Icons.stop : Icons.play_arrow, size: 20),
                        label: Text(
                          _isPlaying ? '停止' : '再生 (${_currentFrameIdx + 1}/${_frames.length})',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: '次のステップへ',
                      icon: const Icon(Icons.skip_next),
                      onPressed: (_isPlaying || _currentFrameIdx >= _frames.length - 1) ? null : () => _stepFrame(1),
                    ),
                  ],
                ),

                const SizedBox(height: 6),
                // 再生速度（0.5x / 1.0x / 1.5x）
                SegmentedButton<double>(
                  showSelectedIcon: false,
                  style: ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    padding: WidgetStateProperty.all(const EdgeInsets.symmetric(horizontal: 4)),
                  ),
                  segments: const [
                    ButtonSegment(value: 0.5, label: Text('0.5x', style: TextStyle(fontSize: 10.5))),
                    ButtonSegment(value: 1.0, label: Text('1.0x', style: TextStyle(fontSize: 10.5))),
                    ButtonSegment(value: 1.5, label: Text('1.5x', style: TextStyle(fontSize: 10.5))),
                  ],
                  selected: {_playbackSpeed},
                  onSelectionChanged: (s) => setState(() => _playbackSpeed = s.first),
                ),

                const SizedBox(height: 6),
                // 軌跡・残像表示トグル
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                          foregroundColor: _showTrailsOnPlay ? AppColors.accentOrange : AppColors.textMuted,
                          side: BorderSide(color: _showTrailsOnPlay ? AppColors.accentOrange : AppColors.border),
                        ),
                        onPressed: () => setState(() => _showTrailsOnPlay = !_showTrailsOnPlay),
                        icon: Icon(_showTrailsOnPlay ? Icons.timeline : Icons.linear_scale, size: 15),
                        label: const Text('軌跡', style: TextStyle(fontSize: 10.5)),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                          foregroundColor: _showGhostPrevious ? AppColors.secondaryBlue : AppColors.textMuted,
                          side: BorderSide(color: _showGhostPrevious ? AppColors.secondaryBlue : AppColors.border),
                        ),
                        onPressed: () => setState(() => _showGhostPrevious = !_showGhostPrevious),
                        icon: const Icon(Icons.flip_to_back, size: 15),
                        label: const Text('残像', style: TextStyle(fontSize: 10.5)),
                      ),
                    ),
                  ],
                ),

                // 2. コマ人数スピナー＆「DF自動追尾 ON/OFF」トグルボタン
                if (canEdit) ...[
                  const Divider(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _CountSpinner(
                        label: 'OF',
                        color: AppColors.accentOrange,
                        count: _visibleCount('offense'),
                        onDec: () => _updateTeamCount('offense', -1),
                        onInc: () => _updateTeamCount('offense', 1),
                      ),
                      _CountSpinner(
                        label: 'DF',
                        color: AppColors.primaryNavy,
                        count: _visibleCount('defense'),
                        onDec: () => _updateTeamCount('defense', -1),
                        onInc: () => _updateTeamCount('defense', 1),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      backgroundColor: _dfAutoFollow ? AppColors.primaryNavy.withValues(alpha: 0.08) : Colors.transparent,
                      foregroundColor: _dfAutoFollow ? AppColors.primaryNavy : AppColors.textMuted,
                      side: BorderSide(color: _dfAutoFollow ? AppColors.primaryNavy : AppColors.border),
                    ),
                    onPressed: () {
                      setState(() {
                        _dfAutoFollow = !_dfAutoFollow;
                        if (!_dfAutoFollow) _switchPrompt = null;
                      });
                    },
                    icon: Icon(_dfAutoFollow ? Icons.shield : Icons.shield_outlined, size: 16),
                    label: Text(
                      _dfAutoFollow ? 'DF自動追尾: ON' : 'DF自動追尾: OFF（自由配置）',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],

                const Divider(height: 12),

                // 3. ステップ（コマ）追加・削除＆チップ一覧
                if (canEdit)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isPlaying ? null : _addNextFrame,
                          icon: const Icon(Icons.add, size: 17),
                          label: const Text('次ステップ追加', style: TextStyle(fontSize: 11.5)),
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        tooltip: '現在のステップを削除',
                        icon: const Icon(Icons.delete_outline, color: AppColors.danger, size: 20),
                        onPressed: (_isPlaying || _frames.length <= 1) ? null : _deleteCurrentFrame,
                      ),
                    ],
                  ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _frames.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 5),
                    itemBuilder: (context, idx) {
                      final selected = idx == _currentFrameIdx;
                      return ChoiceChip(
                        label: Text('Step ${idx + 1}', style: const TextStyle(fontSize: 11)),
                        selected: selected,
                        selectedColor: AppColors.primaryNavy,
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : AppColors.textDark,
                          fontWeight: FontWeight.bold,
                        ),
                        onSelected: _isPlaying
                            ? null
                            : (_) => setState(() {
                                  _currentFrameIdx = idx;
                                  _selectedTokenId = null;
                                  _switchPrompt = null;
                                }),
                      );
                    },
                  ),
                ),

                const Divider(height: 14),
                const Text('作戦解説・ポイントメモ', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Expanded(
                  child: TextField(
                    controller: _descController,
                    enabled: canEdit,
                    maxLines: null,
                    expands: true,
                    textAlignVertical: TextAlignVertical.top,
                    style: const TextStyle(fontSize: 12.5),
                    decoration: const InputDecoration(
                      hintText: '動きのタイミングや狙いを記入...',
                      contentPadding: EdgeInsets.all(8),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ToolBtn({required this.icon, required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 7),
        color: selected ? AppColors.primaryNavy.withValues(alpha: 0.12) : Colors.transparent,
        child: Column(
          children: [
            Icon(icon, color: selected ? AppColors.accentOrange : AppColors.primaryNavy, size: 20),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                color: selected ? AppColors.accentOrange : AppColors.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _ColorDot({required this.color, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 17,
        height: 17,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? const Color(0xFFFACC15) : Colors.white,
            width: selected ? 2.5 : 1.2,
          ),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 2)],
        ),
      ),
    );
  }
}

class _CountSpinner extends StatelessWidget {
  final String label;
  final Color color;
  final int count;
  final VoidCallback onDec;
  final VoidCallback onInc;

  const _CountSpinner({
    required this.label,
    required this.color,
    required this.count,
    required this.onDec,
    required this.onInc,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color)),
          InkWell(onTap: onDec, child: const Padding(padding: EdgeInsets.all(3), child: Icon(Icons.remove, size: 15))),
          Text('$count', style: AppTheme.tabularNumber(fontSize: 12.5, color: color)),
          InkWell(onTap: onInc, child: const Padding(padding: EdgeInsets.all(3), child: Icon(Icons.add, size: 15))),
        ],
      ),
    );
  }
}
