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

/// SCR-05: 作戦板エディタ v2（ボール追従・移動自動矢印・人数スピナー・背番号割当・速度調整・AIプリセット）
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
  String _selectedColor = 'default'; // 'default' | 'red' | 'blue'
  bool _autoArrowOnMove = true; // コマ移動時に自動で矢印遷移を描くモード
  bool _showGhostPrevious = false; // 前コマ残像表示トグル
  bool _showTrailsOnPlay = true; // 再生中の軌跡線表示トグル

  BoardStroke? _drawingStroke;
  String? _selectedTokenId; // タップ選択中のコマ（パス送信先指定用）
  Offset? _dragStartNorm; // コマ移動開始位置（自動矢印生成用）
  Offset? _freeBallDragPos; // ボール単体ドラッグ中座標

  // アニメーション再生用
  Timer? _playTimer;
  bool _isPlaying = false;
  double _animProgress = 0.0;
  double _playbackSpeed = 1.0; // 0.5 / 1.0 / 1.5

  bool _isSaving = false;
  bool _isGeneratingAi = false;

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

  /// オフェンス・ディフェンスの表示人数カウント
  int _visibleCount(String type) {
    return _frames[_currentFrameIdx].tokens.where((t) => t.type == type && t.visible).length;
  }

  /// 人数スピナー変更（全コマ共通で駒の表示数を1〜5 / 0〜5で増減）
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

        // ボール保持者が非表示になった場合は O1 に戻す
        String? holder = frame.ballHolderId;
        if (holder != null && !visibleIds.contains(holder) && type == 'offense') {
          holder = 'O1';
        }
        return frame.copyWith(tokens: updatedTokens, ballHolderId: holder);
      }).toList();
    });
  }

  /// チームメンバーの実名・背番号をコマ（1〜5）へ割り当てるダイアログ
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
                        SizedBox(width: 64, child: Text('PG/Pos $posNum', style: const TextStyle(fontWeight: FontWeight.bold))),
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

  /// コマタップ時のパス連携（ボール保持者を選択→別の味方コマをタップでパスライン生成＆保持切替）
  void _handleTokenTap(BoardToken tapped, bool canEdit) {
    if (!canEdit || _isPlaying) return;
    final frame = _frames[_currentFrameIdx];

    // 既にボール保持者を選択中で、別の可視オフェンスをタップした場合 → パス実行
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

  /// 連続再生の開始／停止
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

  /// 1コマずつ手動ステップ送り
  void _stepFrame(int delta) {
    if (_isPlaying) return;
    final nextIdx = (_currentFrameIdx + delta).clamp(0, _frames.length - 1);
    setState(() {
      _currentFrameIdx = nextIdx;
      _selectedTokenId = null;
    });
  }

  /// 次のコマを追加（現在コマの配置を引き継ぎ、矢印ストロークはリセットして見やすく保つ）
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
      tokens: clonedTokens,
      strokes: const [], // 新しいステップでは前ステップの線をクリアして視認性を確保
    );
    setState(() {
      _frames.insert(_currentFrameIdx + 1, newFrame);
      _currentFrameIdx++;
      _selectedTokenId = null;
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
    });
  }

  /// AI戦術自動生成ダイアログ（自由記述＋実戦プリセットテンプレート対応）
  Future<void> _openAiGeneratorDialog() async {
    final promptController = TextEditingController();
    final presets = [
      'ハイピック＆ロールからコーナーのシューターへキックアウトするセットプレー',
      '対2-3ゾーンディフェンスをハイポスト経由で崩すオフェンス',
      'エンドラインからのインバウンドプレー（エレベータースクリーンで3Pシュート）',
      '相手フルコートプレスを突破するプレスブレイクフォーメーション',
    ];

    final prompt = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.auto_awesome, color: AppColors.accentOrange),
            SizedBox(width: 8),
            Text('AI 戦術自動生成'),
          ],
        ),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '作りたい戦術を入力するか、下のシチュエーションテンプレートを選択してください。',
                  style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                ),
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
                const SizedBox(height: 12),
                TextField(
                  controller: promptController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: '戦術の内容やディフェンス対策を入力...',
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
                Navigator.pop(ctx, promptController.text.trim());
              }
            },
            icon: const Icon(Icons.auto_awesome, size: 18),
            label: const Text('AIで生成する'),
          ),
        ],
      ),
    );

    if (prompt == null) return;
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
        },
      );

      final data = res.data as Map<String, dynamic>;
      if (data['error'] != null) {
        throw Exception(data['error']);
      }

      final generatedFramesRaw = (data['keyframes'] as List? ?? []);
      if (generatedFramesRaw.isNotEmpty) {
        setState(() {
          _titleController.text = (data['title'] as String?) ?? 'AI生成戦術';
          _descController.text = (data['description'] as String?) ?? '';
          _aiProvider = (data['ai_provider'] as String?) ?? 'gemini';
          _frames = generatedFramesRaw
              .map((e) => TacticKeyframe.fromJson(e as Map<String, dynamic>))
              .toList();
          _currentFrameIdx = 0;
        });
        _showSnack('AI戦術を生成しました！内容を確認して「保存」を押してください。');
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

  /// 再生中の駒座標補間計算
  List<BoardToken> _getInterpolatedTokens() {
    final current = _frames[_currentFrameIdx];
    if (!_isPlaying || _currentFrameIdx >= _frames.length - 1) {
      return current.tokens;
    }
    final next = _frames[_currentFrameIdx + 1];
    return current.tokens.map((t1) {
      final t2 = next.tokens.firstWhere((t) => t.id == t1.id, orElse: () => t1);
      final ix = t1.x + (t2.x - t1.x) * _animProgress;
      final iy = t1.y + (t2.y - t1.y) * _animProgress;
      return t1.copyWith(x: ix, y: iy);
    }).toList();
  }

  /// 再生中のボール座標補間計算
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
                    // 移動時の自動矢印遷移トグル
                    InkWell(
                      onTap: () => setState(() => _autoArrowOnMove = !_autoArrowOnMove),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          children: [
                            Icon(
                              _autoArrowOnMove ? Icons.trending_flat : Icons.do_not_disturb_on_outlined,
                              size: 16,
                              color: _autoArrowOnMove ? AppColors.success : AppColors.textMuted,
                            ),
                            Text(
                              _autoArrowOnMove ? '自動矢印ON' : '矢印なし',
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
                      icon: Icons.gesture,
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
                    // カラー選択（標準・赤・青）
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
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),

          // 中央：バスケットボールコート Canvas（オール: 1800x1000 / ハーフ: 15x14）＋ドラッグ可能な駒＆ボール
          Expanded(
            child: Padding(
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
                                  setState(() {
                                    final updatedStrokes = [...currentFrame.strokes, _drawingStroke!];
                                    _frames[_currentFrameIdx] = currentFrame.copyWith(strokes: updatedStrokes);
                                    _drawingStroke = null;
                                  });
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
                                            final updatedTokens = currentFrame.tokens.map((t) {
                                              if (t.id != token.id) return t;
                                              return t.copyWith(
                                                x: t.x + details.delta.dx / w,
                                                y: t.y + details.delta.dy / h,
                                              );
                                            }).toList();
                                            _frames[_currentFrameIdx] = currentFrame.copyWith(tokens: updatedTokens);
                                          });
                                        },
                                  onPanEnd: (!canEdit || _toolMode != 'move' || _isPlaying)
                                      ? null
                                      : (_) {
                                          // 移動開始点から一定距離以上動いた場合、自動矢印遷移を描画
                                          if (_autoArrowOnMove && _dragStartNorm != null) {
                                            final movedToken = _frames[_currentFrameIdx]
                                                .tokens
                                                .firstWhere((t) => t.id == token.id);
                                            final endNorm = Offset(movedToken.x, movedToken.y);
                                            if ((endNorm - _dragStartNorm!).distance > 0.03) {
                                              final lineKind = isBallHolder ? 'dribble' : 'cut';
                                              final autoStroke = BoardStroke(
                                                id: const Uuid().v4(),
                                                lineType: lineKind,
                                                colorHex: _selectedColor,
                                                points: [_dragStartNorm!, endNorm],
                                              );
                                              setState(() {
                                                _frames[_currentFrameIdx] = _frames[_currentFrameIdx].copyWith(
                                                  strokes: [..._frames[_currentFrameIdx].strokes, autoStroke],
                                                );
                                              });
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

                            // バスケットボール（保持者に自動追従／単体ドラッグで別プレイヤーへパス）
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
                                        // ドロップ地点に最も近いオフェンスコマを探索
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
          ),

          // 右側：再生コントロール・人数スピナー・コマ送りタイムライン・解説パネル
          Container(
            width: isCompactWidth ? 210 : 250,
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

                // 再生速度（0.5x / 1.0x / 1.5x）
                const SizedBox(height: 6),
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
                // 軌跡・残像表示トグル（2段目に配置して横幅オーバーフローを防止）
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

                // 2. コマ人数スピナー（1on1〜5on5切替）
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
