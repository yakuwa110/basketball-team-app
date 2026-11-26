import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../main.dart';
import '../team/team_provider.dart';
import 'court_painter.dart';
import 'tactic_models.dart';

/// SCR-05: 作戦板エディタ（コマ送りアニメーション＆AI戦術生成）
class TacticEditorScreen extends ConsumerStatefulWidget {
  final LocalTactic? existingTactic;
  const TacticEditorScreen({super.key, this.existingTactic});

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
  String _toolMode = 'move'; // 'move' | 'pass' | 'dribble' | 'screen'
  BoardStroke? _drawingStroke;

  // アニメーション再生用
  Timer? _playTimer;
  bool _isPlaying = false;
  double _animProgress = 0.0; // 0.0 〜 1.0（次コマへの補間率）

  bool _isSaving = false;
  bool _isGeneratingAi = false;

  @override
  void initState() {
    super.initState();
    final t = widget.existingTactic;
    _titleController = TextEditingController(text: t?.title ?? '新規セットプレー');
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

  void _togglePlay() {
    if (_frames.length < 2) {
      _showSnack('再生するには2コマ以上のステップを追加してください');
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
      if (_currentFrameIdx >= _frames.length - 1) {
        _currentFrameIdx = 0;
      }
      _animProgress = 0.0;
    });

    _playTimer = Timer.periodic(const Duration(milliseconds: 30), (timer) {
      if (!mounted) return;
      setState(() {
        _animProgress += 0.03;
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

  void _addNextFrame() {
    final current = _frames[_currentFrameIdx];
    final clonedTokens = current.tokens.map((t) => BoardToken(id: t.id, label: t.label, type: t.type, x: t.x, y: t.y)).toList();
    final newFrame = TacticKeyframe(
      stepIndex: _frames.length,
      note: 'ステップ ${_frames.length + 1}',
      tokens: clonedTokens,
      strokes: const [],
    );
    setState(() {
      _frames.insert(_currentFrameIdx + 1, newFrame);
      _currentFrameIdx++;
    });
  }

  void _deleteCurrentFrame() {
    if (_frames.length <= 1) return;
    setState(() {
      _frames.removeAt(_currentFrameIdx);
      if (_currentFrameIdx >= _frames.length) {
        _currentFrameIdx = _frames.length - 1;
      }
    });
  }

  /// AI戦術自動生成ダイアログ（Edge Function: generate-tactic-ai 呼び出し）
  Future<void> _openAiGeneratorDialog() async {
    final promptController = TextEditingController();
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
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '作りたい戦術やシチュエーションを入力すると、コマ送り配置と解説を自動生成します。',
              style: TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: promptController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: '例: ハイピック＆ロールからコーナーのシューターへキックアウトするセットプレー',
              ),
            ),
          ],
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
      _showSnack('AI戦術生成に失敗しました（上限到達またはオフライン）: $e', isError: true);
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
      SnackBar(content: Text(msg), backgroundColor: isError ? AppColors.danger : AppColors.success),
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

  @override
  Widget build(BuildContext context) {
    final currentTeam = ref.watch(currentTeamProvider);
    final canEdit = currentTeam?.hasCreatePermission ?? false;
    final currentFrame = _frames[_currentFrameIdx];
    final displayTokens = _getInterpolatedTokens();

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 8,
        title: SizedBox(
          width: 240,
          child: TextField(
            controller: _titleController,
            enabled: canEdit,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
            decoration: const InputDecoration(
              isDense: true,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white)),
            ),
          ),
        ),
        actions: [
          if (canEdit) ...[
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              onPressed: _isGeneratingAi ? null : _openAiGeneratorDialog,
              icon: _isGeneratingAi
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.auto_awesome, color: AppColors.accentOrange),
              label: const Text('AI戦術生成'),
            ),
            const SizedBox(width: 6),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _save,
                icon: const Icon(Icons.save, size: 18),
                label: const Text('保存'),
              ),
            ),
          ],
        ],
      ),
      body: Row(
        children: [
          // 左側：ツールパレット（編集権限者のみ）
          if (canEdit)
            Container(
              width: 74,
              color: AppColors.cardLight,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _ToolBtn(
                    icon: Icons.open_with,
                    label: '移動',
                    selected: _toolMode == 'move',
                    onTap: () => setState(() => _toolMode = 'move'),
                  ),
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
                    icon: Icons.vertical_align_top,
                    label: 'スクリーン',
                    selected: _toolMode == 'screen',
                    onTap: () => setState(() => _toolMode = 'screen'),
                  ),
                  const Divider(),
                  IconButton(
                    tooltip: '直前の線を消す',
                    icon: const Icon(Icons.undo),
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
                    tooltip: 'コート切替（ハーフ/フル）',
                    icon: const Icon(Icons.aspect_ratio),
                    onPressed: () {
                      setState(() {
                        _courtType = _courtType == 'half' ? 'full' : 'half';
                        _frames = [TacticKeyframe.initial(courtType: _courtType)];
                        _currentFrameIdx = 0;
                      });
                    },
                  ),
                ],
              ),
            ),

          // 中央：バスケットボールコート Canvas（オール: 1800x1000 / ハーフ: 15x14）＋ドラッグ可能な駒
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Center(
                child: AspectRatio(
                  aspectRatio: _courtType == 'full' ? (1800.0 / 1000.0) : (15.0 / 14.0),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                  final w = constraints.maxWidth;
                  final h = constraints.maxHeight;

                  return GestureDetector(
                    onPanStart: (!canEdit || _toolMode == 'move' || _isPlaying)
                        ? null
                        : (details) {
                            final norm = Offset(details.localPosition.dx / w, details.localPosition.dy / h);
                            setState(() {
                              _drawingStroke = BoardStroke(lineType: _toolMode, points: [norm]);
                            });
                          },
                    onPanUpdate: (!canEdit || _toolMode == 'move' || _isPlaying)
                        ? null
                        : (details) {
                            if (_drawingStroke == null) return;
                            final norm = Offset(
                              (details.localPosition.dx / w).clamp(0.0, 1.0),
                              (details.localPosition.dy / h).clamp(0.0, 1.0),
                            );
                            setState(() {
                              _drawingStroke = BoardStroke(
                                lineType: _drawingStroke!.lineType,
                                points: [..._drawingStroke!.points, norm],
                              );
                            });
                          },
                    onPanEnd: (!canEdit || _toolMode == 'move' || _isPlaying)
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
                          ),
                        ),
                        // 駒（オフェンス・ディフェンス・ボール）配置
                        ...displayTokens.map((token) {
                          final isBall = token.type == 'ball';
                          final tokenSize = isBall ? 24.0 : 34.0;
                          final color = isBall
                              ? const Color(0xFF9A3412)
                              : (token.type == 'offense' ? AppColors.accentOrange : AppColors.primaryNavy);

                          return Positioned(
                            left: token.x * w - tokenSize / 2,
                            top: token.y * h - tokenSize / 2,
                            child: GestureDetector(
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
                              child: Container(
                                width: tokenSize,
                                height: tokenSize,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 2),
                                  boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 3, offset: Offset(0, 2))],
                                ),
                                child: isBall
                                    ? const Icon(Icons.sports_basketball, size: 16, color: Colors.white)
                                    : Text(
                                        token.label,
                                        style: AppTheme.tabularNumber(fontSize: 13, color: Colors.white),
                                      ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  );
                },
                  ),
                ),
              ),
            ),
          ),

          // 右側：コマ送りタイムライン＆解説メモパネル
          Container(
            width: 240,
            color: AppColors.cardLight,
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 再生コントロール
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isPlaying ? AppColors.danger : AppColors.success,
                        ),
                        onPressed: _togglePlay,
                        icon: Icon(_isPlaying ? Icons.stop : Icons.play_arrow),
                        label: Text(_isPlaying ? '停止' : '再生 (${_currentFrameIdx + 1}/${_frames.length})'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (canEdit)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isPlaying ? null : _addNextFrame,
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('コマ追加', style: TextStyle(fontSize: 12)),
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        tooltip: '現在のコマを削除',
                        icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                        onPressed: (_isPlaying || _frames.length <= 1) ? null : _deleteCurrentFrame,
                      ),
                    ],
                  ),
                const SizedBox(height: 8),
                // コマ一覧セレクタ
                SizedBox(
                  height: 44,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _frames.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 6),
                    itemBuilder: (context, idx) {
                      final selected = idx == _currentFrameIdx;
                      return ChoiceChip(
                        label: Text('Step ${idx + 1}'),
                        selected: selected,
                        selectedColor: AppColors.primaryNavy,
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : AppColors.textDark,
                          fontWeight: FontWeight.bold,
                        ),
                        onSelected: _isPlaying ? null : (_) => setState(() => _currentFrameIdx = idx),
                      );
                    },
                  ),
                ),
                const Divider(height: 18),
                const Text('作戦解説・ポイントメモ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Expanded(
                  child: TextField(
                    controller: _descController,
                    enabled: canEdit,
                    maxLines: null,
                    expands: true,
                    textAlignVertical: TextAlignVertical.top,
                    style: const TextStyle(fontSize: 13),
                    decoration: const InputDecoration(
                      hintText: '動きのタイミングや狙いを記入...',
                      contentPadding: EdgeInsets.all(10),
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
        padding: const EdgeInsets.symmetric(vertical: 10),
        color: selected ? AppColors.primaryNavy.withValues(alpha: 0.12) : Colors.transparent,
        child: Column(
          children: [
            Icon(icon, color: selected ? AppColors.accentOrange : AppColors.primaryNavy, size: 22),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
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
