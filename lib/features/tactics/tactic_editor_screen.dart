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
  Color _offenseTokenColor = AppColors.accentOrange;
  Color _defenseTokenColor = AppColors.primaryNavy;
  String _tacticSide = 'offense'; // 'offense' | 'defense'
  late String _initialSignature;
  bool _allowPopWithoutConfirm = false;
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
      if (t.title.contains('ディフェンス') || t.title.contains('ゾーン') || t.title.contains('プレス') || t.title.contains('マンツー')) {
        _tacticSide = 'defense';
      }
      final decoded = jsonDecode(t.keyframesJson) as List;
      _frames = decoded.map((e) => TacticKeyframe.fromJson(e as Map<String, dynamic>)).toList();
      if (_frames.isEmpty) _frames = [TacticKeyframe.initial(courtType: _courtType)];
    } else {
      _frames = [TacticKeyframe.initial(courtType: _courtType)];
    }
    _initialSignature = _buildCurrentSignature();
  }

  String _buildCurrentSignature() {
    return jsonEncode({
      'title': _titleController.text,
      'desc': _descController.text,
      'court': _courtType,
      'frames': _frames.map((f) => f.toJson()).toList(),
    });
  }

  bool get _hasUnsavedChanges {
    if (widget.readOnly || widget.isQuickWhiteboard) return false;
    return _buildCurrentSignature() != _initialSignature;
  }

  bool get _hasBoardProgress {
    if (_frames.length > 1) return true;
    final f = _frames.first;
    if (f.strokes.isNotEmpty) return true;
    final initial = TacticKeyframe.initial(courtType: _courtType);
    if (jsonEncode(f.toJson()) != jsonEncode(initial.toJson())) return true;
    return false;
  }

  Future<void> _handleBackPressed() async {
    if (!_hasUnsavedChanges) {
      _allowPopWithoutConfirm = true;
      if (mounted) context.pop();
      return;
    }

    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.warning),
            SizedBox(width: 8),
            Text('変更が保存されていません', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text(
          '編集中の戦術がまだ保存されていません。保存してから戻りますか？',
          style: TextStyle(fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'cancel'),
            child: const Text('キャンセル'),
          ),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.danger,
              side: const BorderSide(color: AppColors.danger),
            ),
            onPressed: () => Navigator.pop(ctx, 'discard'),
            child: const Text('保存せずに戻る'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentOrange,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, 'save'),
            icon: const Icon(Icons.save, size: 17),
            label: const Text('保存して戻る'),
          ),
        ],
      ),
    );

    if (action == 'save') {
      await _save();
    } else if (action == 'discard') {
      _allowPopWithoutConfirm = true;
      if (mounted) context.pop();
    }
  }

  Future<void> _handleSwitchCourtType() async {
    final nextCourt = _courtType == 'half' ? 'full' : 'half';
    final nextLabel = nextCourt == 'full' ? 'オールコート' : 'ハーフコート';

    if (_hasBoardProgress) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.aspect_ratio, color: AppColors.warning),
              SizedBox(width: 8),
              Text('コート種別の変更確認', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          content: Text(
            '「$nextLabel」に変更すると、現在作成したステップや線・駒の配置はすべてリセットされます。\n変更してもよろしいですか？',
            style: const TextStyle(fontSize: 13.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('キャンセル'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentOrange,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('リセットして変更する'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    setState(() {
      _courtType = nextCourt;
      final base = TacticKeyframe.initial(courtType: _courtType);
      _frames = [base.copyWith(tokens: _buildSidePresetTokens(base.tokens, _tacticSide))];
      _currentFrameIdx = 0;
      _selectedTokenId = null;
      _switchPrompt = null;
    });
    _showSnack('$nextLabel に切り替えました');
  }

  Future<void> _confirmAndDeleteCurrentFrame() async {
    if (_frames.length <= 1 || _isPlaying) return;
    final stepNumber = _currentFrameIdx + 1;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.delete_outline, color: AppColors.danger),
            SizedBox(width: 8),
            Text('ステップの削除確認', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(
          '「Step $stepNumber」を削除しますか？\nこのステップに描かれた線や駒の配置は元に戻せません。',
          style: const TextStyle(fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('キャンセル'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('削除する'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      _deleteCurrentFrame();
    }
  }

  Color _resolveStrokePreviewColor(String hexKey) {
    switch (hexKey) {
      case 'red':
        return const Color(0xFFDC2626);
      case 'blue':
        return const Color(0xFF2563EB);
      default:
        return AppColors.primaryNavy;
    }
  }

  /// iPad・スマホでもタップしやすい大きめの線カラー／駒カラー選択ダイアログ
  Future<void> _openColorPickerDialog() async {
    final strokeOptions = [
      {'key': 'default', 'label': 'ネイビー', 'color': AppColors.primaryNavy},
      {'key': 'red', 'label': 'レッド', 'color': const Color(0xFFDC2626)},
      {'key': 'blue', 'label': 'ブルー', 'color': const Color(0xFF2563EB)},
    ];
    final tokenColors = [
      AppColors.accentOrange,
      AppColors.primaryNavy,
      const Color(0xFFDC2626),
      const Color(0xFF2563EB),
      const Color(0xFF16A34A),
      const Color(0xFF7C3AED),
      const Color(0xFF1E293B),
    ];

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.palette_outlined, color: AppColors.accentOrange, size: 24),
              SizedBox(width: 8),
              Text('色設定（線・駒の色）', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.gesture, size: 18, color: AppColors.primaryNavy),
                      SizedBox(width: 6),
                      Text(
                        '矢印・線の色',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textDark),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'パス・ドリブル・カット・ペンの描画色を選択',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: strokeOptions.map((opt) {
                      final key = opt['key'] as String;
                      final color = opt['color'] as Color;
                      final label = opt['label'] as String;
                      final isSelected = _selectedColor == key;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Material(
                            color: isSelected ? color.withValues(alpha: 0.14) : Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(10),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () {
                                setState(() => _selectedColor = key);
                                setDialogState(() {});
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isSelected ? color : AppColors.border,
                                    width: isSelected ? 2.2 : 1.0,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Container(
                                      width: 26,
                                      height: 26,
                                      decoration: BoxDecoration(
                                        color: color,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.white, width: 2),
                                      ),
                                      child: isSelected ? const Icon(Icons.check, color: Colors.white, size: 16) : null,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      label,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                        color: AppColors.textDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const Divider(height: 24),
                  const Row(
                    children: [
                      Icon(Icons.circle, size: 18, color: AppColors.accentOrange),
                      SizedBox(width: 6),
                      Text(
                        '駒の色（オフェンス / ディフェンス）',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textDark),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text('オフェンス駒の色', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: tokenColors.map((c) {
                      final selected = _offenseTokenColor == c;
                      return GestureDetector(
                        onTap: () {
                          setState(() => _offenseTokenColor = c);
                          setDialogState(() {});
                        },
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selected ? const Color(0xFFFACC15) : Colors.white,
                              width: selected ? 3.5 : 2.0,
                            ),
                            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 3)],
                          ),
                          child: selected ? const Icon(Icons.check, color: Colors.white, size: 22) : null,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  const Text('ディフェンス駒の色', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: tokenColors.map((c) {
                      final selected = _defenseTokenColor == c;
                      return GestureDetector(
                        onTap: () {
                          setState(() => _defenseTokenColor = c);
                          setDialogState(() {});
                        },
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selected ? const Color(0xFFFACC15) : Colors.white,
                              width: selected ? 3.5 : 2.0,
                            ),
                            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 3)],
                          ),
                          child: selected ? const Icon(Icons.check, color: Colors.white, size: 22) : null,
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('完了', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  /// オフェンス / ディフェンス 切り替え時の駒位置再配置
  List<BoardToken> _buildSidePresetTokens(List<BoardToken> currentTokens, String side) {
    final isFull = _courtType == 'full';
    final Map<String, Offset> offensePreset = isFull
        ? {
            'O1': const Offset(0.58, 0.50),
            'O2': const Offset(0.68, 0.16),
            'O3': const Offset(0.68, 0.84),
            'O4': const Offset(0.76, 0.34),
            'O5': const Offset(0.76, 0.66),
            'D1': const Offset(0.64, 0.50),
            'D2': const Offset(0.72, 0.22),
            'D3': const Offset(0.72, 0.78),
            'D4': const Offset(0.79, 0.36),
            'D5': const Offset(0.79, 0.64),
          }
        : {
            'O1': const Offset(0.50, 0.72),
            'O2': const Offset(0.18, 0.56),
            'O3': const Offset(0.82, 0.56),
            'O4': const Offset(0.32, 0.38),
            'O5': const Offset(0.68, 0.38),
            'D1': const Offset(0.50, 0.63),
            'D2': const Offset(0.24, 0.50),
            'D3': const Offset(0.76, 0.50),
            'D4': const Offset(0.37, 0.34),
            'D5': const Offset(0.63, 0.34),
          };

    final Map<String, Offset> defensePreset = isFull
        ? {
            'D1': const Offset(0.70, 0.38),
            'D2': const Offset(0.70, 0.62),
            'D3': const Offset(0.83, 0.22),
            'D4': const Offset(0.85, 0.50),
            'D5': const Offset(0.83, 0.78),
            'O1': const Offset(0.56, 0.50),
            'O2': const Offset(0.64, 0.15),
            'O3': const Offset(0.64, 0.85),
            'O4': const Offset(0.75, 0.35),
            'O5': const Offset(0.86, 0.64),
          }
        : {
            'D1': const Offset(0.38, 0.44),
            'D2': const Offset(0.62, 0.44),
            'D3': const Offset(0.24, 0.25),
            'D4': const Offset(0.50, 0.23),
            'D5': const Offset(0.76, 0.25),
            'O1': const Offset(0.50, 0.73),
            'O2': const Offset(0.16, 0.54),
            'O3': const Offset(0.84, 0.54),
            'O4': const Offset(0.33, 0.36),
            'O5': const Offset(0.67, 0.20),
          };

    final preset = side == 'defense' ? defensePreset : offensePreset;
    return currentTokens.map((t) {
      final pos = preset[t.id];
      if (pos == null) return t;
      return t.copyWith(x: pos.dx, y: pos.dy);
    }).toList();
  }

  Future<void> _handleSwitchTacticSide(String nextSide) async {
    if (_tacticSide == nextSide) return;
    final sideLabel = nextSide == 'defense' ? 'ディフェンス' : 'オフェンス';

    if (_hasBoardProgress) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Row(
            children: [
              Icon(nextSide == 'defense' ? Icons.shield : Icons.sports_basketball, color: AppColors.accentOrange),
              const SizedBox(width: 8),
              Text('「$sideLabel」モードへ切り替え', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          content: Text(
            '「$sideLabel」に切り替えると、駒の配置を$sideLabel用の陣形に再配置します。\n切り替えてもよろしいですか？',
            style: const TextStyle(fontSize: 13.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('キャンセル'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: nextSide == 'defense' ? _defenseTokenColor : _offenseTokenColor,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('切り替える'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    setState(() {
      _tacticSide = nextSide;
      _dfAutoFollow = nextSide == 'offense';
      _switchPrompt = null;
      _selectedTokenId = null;
      _frames = _frames.map((frame) {
        return frame.copyWith(
          tokens: _buildSidePresetTokens(frame.tokens, nextSide),
          strokes: const [],
        );
      }).toList();
    });
    _showSnack('「$sideLabel」モードに切り替え、駒を配置しました');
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
    final playerMembers = members.where((m) => m.isPlayer).toList();
    final targetType = _tacticSide == 'defense' ? 'defense' : 'offense';
    final currentTokens = _frames[_currentFrameIdx].tokens.where((t) => t.type == targetType && t.visible).toList();

    String memberShortLabel(TeamMemberItem m) {
      if (m.uniformNumber != null) return '#${m.uniformNumber}';
      return m.displayName.length > 3 ? m.displayName.substring(0, 3) : m.displayName;
    }

    String memberDisplayName(TeamMemberItem m) {
      return m.uniformNumber != null ? '#${m.uniformNumber} ${m.displayName}' : m.displayName;
    }

    // 既にコマに割り当てられているラベルから、対応するメンバーIDを復元（重複除外しつつ保持）
    final Map<String, String?> selectedMemberIds = {};
    final Set<String> usedInitIds = {};
    for (final t in currentTokens) {
      final matched = playerMembers.where((m) => !usedInitIds.contains(m.userId) && memberShortLabel(m) == t.label).firstOrNull;
      if (matched != null) {
        selectedMemberIds[t.id] = matched.userId;
        usedInitIds.add(matched.userId);
      } else {
        selectedMemberIds[t.id] = null;
      }
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final assignedElsewhere = selectedMemberIds.values.whereType<String>().toSet();
          return AlertDialog(
            title: Text(
              'コマへのプレイヤー・背番号割り当て（${_tacticSide == 'defense' ? 'DF' : 'OF'}）',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            content: SizedBox(
              width: 390,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    currentTokens.isEmpty
                        ? '現在表示されている${_tacticSide == 'defense' ? 'DF' : 'OF'}のコマが0人です。人数を増やしてから割り当ててください。'
                        : playerMembers.isEmpty
                            ? '登録されているプレイヤーがいません。'
                            : '表示中のポジション（${currentTokens.length}人分）にプレイヤーを割り当てられます（同一選手の重複選択は不可）。',
                    style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 12),
                  ...currentTokens.map((t) {
                    final posNum = t.id.replaceAll(RegExp(r'[^0-9]'), '');
                    final defaultLabel = targetType == 'defense' ? 'X$posNum' : posNum;
                    final currentMemberId = selectedMemberIds[t.id];

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 68,
                            child: Text('Pos $posNum', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                          ),
                          Expanded(
                            child: DropdownButtonFormField<String?>(
                              initialValue: currentMemberId,
                              isDense: true,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                              ),
                              items: [
                                DropdownMenuItem<String?>(
                                  value: null,
                                  child: Text('デフォルト ($defaultLabel)'),
                                ),
                                ...playerMembers.map((m) {
                                  final isUsedInOtherPos = assignedElsewhere.contains(m.userId) && m.userId != currentMemberId;
                                  final labelText = isUsedInOtherPos
                                      ? '${memberDisplayName(m)}（割当中）'
                                      : memberDisplayName(m);
                                  return DropdownMenuItem<String?>(
                                    value: m.userId,
                                    enabled: !isUsedInOtherPos,
                                    child: Text(
                                      labelText,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: isUsedInOtherPos ? Colors.grey.shade400 : AppColors.textDark,
                                        fontWeight: m.userId == currentMemberId ? FontWeight.bold : FontWeight.normal,
                                      ),
                                    ),
                                  );
                                }),
                              ],
                              onChanged: (val) {
                                setDialogState(() {
                                  selectedMemberIds[t.id] = val;
                                });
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
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('反映する', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          );
        },
      ),
    );

    if (confirmed != true) return;
    final memberMap = {for (final m in playerMembers) m.userId: m};
    final Map<String, String> resolvedLabels = {};
    for (final t in currentTokens) {
      final posNum = t.id.replaceAll(RegExp(r'[^0-9]'), '');
      final defaultLabel = targetType == 'defense' ? 'X$posNum' : posNum;
      final mid = selectedMemberIds[t.id];
      if (mid != null && memberMap.containsKey(mid)) {
        resolvedLabels[t.id] = memberShortLabel(memberMap[mid]!);
      } else {
        resolvedLabels[t.id] = defaultLabel;
      }
    }

    setState(() {
      _frames = _frames.map((frame) {
        final updated = frame.tokens.map((t) {
          if (resolvedLabels.containsKey(t.id)) {
            return t.copyWith(label: resolvedLabels[t.id]);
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

    final isDefense = _tacticSide == 'defense';
    final createPresets = isDefense
        ? [
            '2-3ゾーンディフェンスの基本ローテーション（ボールがウイング〜コーナーへ動いた時のスライド）',
            'ハイピック＆ロールに対するショー＆リカバーとヘルプサイドのローテーション守備',
            '相手のエーススコアラーを封じるボックス＆ワン（Box-and-1）の守備陣形と動き',
            'エンドラインスローインからのオールコート1-2-1-1ゾーンプレスとトラップの仕掛け方',
          ]
        : [
            'ハイピック＆ロールからコーナーのシューターへキックアウトするセットプレー',
            '対2-3ゾーンディフェンスをハイポスト経由で崩すオフェンス',
            'エンドラインからのインバウンドプレー（エレベータースクリーンで3Pシュート）',
            'ホーンズ（Horns）セットからエルボーの4番を経由したバックドアカット',
          ];

    final refinePresets = isDefense
        ? [
            'Step 2 でボールサイドのコーナーへのパスに対してローポストのDFが素早くローテーションする動きに変えて',
            'ピック＆ロールに対してスイッチではなくアイス（サイドライン側へ追い込む守備）に修正して',
            'インサイドへのパスに対してダブルチームを仕掛けるステップを追加して',
            'リバウンド後の速攻ケアのためガード陣のセーフティ位置を少し高めに調整して',
          ]
        : [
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
                const Expanded(child: Text('AI 戦術生成＆対話ブラッシュアップ', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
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
                            ? '【${isDefense ? "ディフェンス" : "オフェンス"}】現在の盤面（${_frames.length}ステップ / ${ofCount}on$dfCount）を引き継いでAI修正します'
                            : '【${isDefense ? "ディフェンス" : "オフェンス"}】設定条件（${ofCount}on$dfCount / ${_courtType == "full" ? "フルコート" : "ハーフコート"}）で新規戦術を構築します',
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
      final sideInstruction = isDefense
          ? '【ディフェンス戦術として作成】守備側（X1〜X5）のローテーション・ポジショニング・ヘルプ・トラップの動きを中心に構築し、攻撃側（1〜5）は相手オフェンスの想定アクションとして配置してください。\n'
          : '【オフェンス戦術として作成】攻撃側（1〜5）のスペーシング・パス・スクリーン・カッティングを中心に構築してください。\n';

      final res = await Supabase.instance.client.functions.invoke(
        'generate-tactic-ai',
        body: {
          'team_id': team.teamId,
          'prompt': '$sideInstruction$prompt',
          'tactic_side': _tacticSide,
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
        // AI生成前に割り当てられていた背番号・プレイヤー名のラベルを退避
        final preservedLabels = <String, String>{
          for (final t in _frames[_currentFrameIdx].tokens) t.id: t.label,
        };
        setState(() {
          if (selectedMode == 'create') {
            _aiChatHistory.clear();
          }
          _aiChatHistory.add({'role': 'user', 'text': prompt});
          _aiChatHistory.add({'role': 'ai', 'text': coachReply});

          _titleController.text = (data['title'] as String?) ?? _titleController.text;
          _descController.text = (data['description'] as String?) ?? _descController.text;
          _aiProvider = (data['ai_provider'] as String?) ?? 'gemini';
          _frames = generatedFramesRaw.map((e) {
            final frame = TacticKeyframe.fromJson(e as Map<String, dynamic>);
            final restoredTokens = frame.tokens.map((t) {
              final savedLabel = preservedLabels[t.id];
              return savedLabel != null ? t.copyWith(label: savedLabel) : t;
            }).toList();
            return frame.copyWith(tokens: restoredTokens);
          }).toList();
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
      _initialSignature = _buildCurrentSignature();
      _allowPopWithoutConfirm = true;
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

    return PopScope(
      canPop: _allowPopWithoutConfirm || !_hasUnsavedChanges,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleBackPressed();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: '戻る',
            icon: const Icon(Icons.arrow_back),
            onPressed: _handleBackPressed,
          ),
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
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: TextField(
                    controller: _titleController,
                    enabled: canEdit,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14.5),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: '戦術タイトルを入力...',
                      hintStyle: const TextStyle(color: Colors.white60, fontSize: 13.5),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: canEdit ? 0.14 : 0.06),
                      prefixIcon: canEdit ? const Icon(Icons.edit, size: 16, color: Colors.white70) : null,
                      prefixIconConstraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: AppColors.accentOrange, width: 1.6),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            if (canEdit) ...[
              if (members.any((m) => m.isPlayer))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.white.withValues(alpha: 0.12),
                      side: BorderSide(color: Colors.white.withValues(alpha: 0.45)),
                      padding: EdgeInsets.symmetric(horizontal: isCompactWidth ? 8 : 12, vertical: 6),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => _openRosterAssignDialog(members),
                    icon: const Icon(Icons.badge_outlined, size: 17),
                    label: Text(
                      isCompactWidth ? '選手' : '選手・背番号割当',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: _isGeneratingAi
                        ? AppColors.accentOrange.withValues(alpha: 0.85)
                        : AppColors.accentOrange.withValues(alpha: 0.22),
                  ),
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      disabledForegroundColor: Colors.white,
                      backgroundColor: Colors.transparent,
                      side: const BorderSide(color: AppColors.accentOrange, width: 1.4),
                      padding: EdgeInsets.symmetric(horizontal: isCompactWidth ? 10 : 14, vertical: 6),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: _isGeneratingAi ? null : _openAiGeneratorDialog,
                    icon: _isGeneratingAi
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                          )
                        : const Icon(Icons.auto_awesome, color: AppColors.accentOrange, size: 17),
                    label: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: _isGeneratingAi
                          ? const Text(
                              '生成中...',
                              key: ValueKey('generating'),
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Colors.white),
                            )
                          : Text(
                              isCompactWidth ? 'AI' : 'AI戦術生成',
                              key: const ValueKey('idle'),
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                            ),
                    ),
                  ),
                ),
              ),
              if (!widget.isQuickWhiteboard)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accentOrange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: _isSaving ? null : _save,
                    icon: const Icon(Icons.save, size: 17),
                    label: const Text('保存', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
            ],
          ],
        ),
        body: Row(
        children: [
          // 左側：描画ツール＆カラー設定＆コート切替パレット（大きめ角丸カード）
          if (canEdit)
            Container(
              width: isCompactWidth ? 76 : 96,
              height: double.infinity,
              decoration: const BoxDecoration(
                color: Color(0xFFF1F5F9),
                border: Border(right: BorderSide(color: AppColors.border)),
              ),
              child: LayoutBuilder(
                builder: (context, leftConstraints) => SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: leftConstraints.maxHeight - 16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          children: [
                            _ToolBtn(
                              icon: Icons.open_with,
                              label: '移動',
                              selected: _toolMode == 'move',
                              onTap: () => setState(() => _toolMode = 'move'),
                            ),
                            const SizedBox(height: 5),
                            Material(
                              color: _autoArrowOnMove ? AppColors.success.withValues(alpha: 0.12) : Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () => setState(() => _autoArrowOnMove = !_autoArrowOnMove),
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: _autoArrowOnMove ? AppColors.success : AppColors.border,
                                      width: 1.2,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Icon(
                                        _autoArrowOnMove ? Icons.gesture : Icons.do_not_disturb_on_outlined,
                                        size: 20,
                                        color: _autoArrowOnMove ? AppColors.success : AppColors.textMuted,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _autoArrowOnMove ? '曲線矢印' : '矢印なし',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.bold,
                                          color: _autoArrowOnMove ? AppColors.success : AppColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const Divider(height: 12),
                            _ToolBtn(
                              icon: Icons.arrow_right_alt,
                              label: 'パス',
                              selected: _toolMode == 'pass',
                              onTap: () => setState(() => _toolMode = 'pass'),
                            ),
                            const SizedBox(height: 5),
                            _ToolBtn(
                              icon: Icons.waves,
                              label: 'ドリブル',
                              selected: _toolMode == 'dribble',
                              onTap: () => setState(() => _toolMode = 'dribble'),
                            ),
                            const SizedBox(height: 5),
                            _ToolBtn(
                              icon: Icons.north_east,
                              label: 'カット',
                              selected: _toolMode == 'cut',
                              onTap: () => setState(() => _toolMode = 'cut'),
                            ),
                            const SizedBox(height: 5),
                            _ToolBtn(
                              icon: Icons.vertical_align_top,
                              label: 'スクリーン',
                              selected: _toolMode == 'screen',
                              onTap: () => setState(() => _toolMode = 'screen'),
                            ),
                            const SizedBox(height: 5),
                            _ToolBtn(
                              icon: Icons.edit,
                              label: 'ペン',
                              selected: _toolMode == 'freehand',
                              onTap: () => setState(() => _toolMode = 'freehand'),
                            ),
                            const SizedBox(height: 5),
                            _ToolBtn(
                              icon: Icons.auto_fix_normal,
                              label: '消しゴム',
                              selected: _toolMode == 'eraser',
                              onTap: () => setState(() => _toolMode = 'eraser'),
                            ),
                          ],
                        ),
                        Column(
                          children: [
                            const Divider(height: 12),
                            Material(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: _openColorPickerDialog,
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: AppColors.border, width: 1.2),
                                  ),
                                  child: Column(
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Container(
                                            width: 16,
                                            height: 16,
                                            decoration: BoxDecoration(
                                              color: _resolveStrokePreviewColor(_selectedColor),
                                              shape: BoxShape.circle,
                                              border: Border.all(color: Colors.white, width: 1.2),
                                            ),
                                          ),
                                          const SizedBox(width: 3),
                                          Container(
                                            width: 16,
                                            height: 16,
                                            decoration: BoxDecoration(
                                              color: _offenseTokenColor,
                                              shape: BoxShape.circle,
                                              border: Border.all(color: Colors.white, width: 1.2),
                                            ),
                                          ),
                                          const SizedBox(width: 3),
                                          Container(
                                            width: 16,
                                            height: 16,
                                            decoration: BoxDecoration(
                                              color: _defenseTokenColor,
                                              shape: BoxShape.circle,
                                              border: Border.all(color: Colors.white, width: 1.2),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      const Text(
                                        '色設定',
                                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppColors.textDark),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Material(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: currentFrame.strokes.isEmpty
                                    ? null
                                    : () {
                                        setState(() {
                                          final updated = List<BoardStroke>.from(currentFrame.strokes)..removeLast();
                                          _frames[_currentFrameIdx] = currentFrame.copyWith(strokes: updated);
                                        });
                                      },
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  child: Column(
                                    children: [
                                      Icon(
                                        Icons.undo,
                                        size: 21,
                                        color: currentFrame.strokes.isEmpty ? Colors.grey.shade400 : AppColors.primaryNavy,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '1つ戻す',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.bold,
                                          color: currentFrame.strokes.isEmpty ? Colors.grey.shade400 : AppColors.textDark,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Material(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: _handleSwitchCourtType,
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: AppColors.primaryNavy.withValues(alpha: 0.45)),
                                  ),
                                  child: Column(
                                    children: [
                                      const Icon(Icons.aspect_ratio, size: 21, color: AppColors.primaryNavy),
                                      const SizedBox(height: 2),
                                      Text(
                                        _courtType == 'half' ? 'ハーフ' : 'オール',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.primaryNavy,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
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
                                              color: ghost.type == 'offense' ? _offenseTokenColor : _defenseTokenColor,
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
                                  final color = token.type == 'offense' ? _offenseTokenColor : _defenseTokenColor;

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
                                                  final shouldDrawMoveArrow = _autoArrowOnMove && ((_tacticSide == 'offense' && token.type == 'offense') || (_tacticSide == 'defense' && token.type == 'defense'));
                                              if (shouldDrawMoveArrow) {
                                                    final lineKind = (token.type == 'offense' && isBallHolder) ? 'dribble' : 'cut';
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

          // 右側：オフェンス/ディフェンス切替・再生コントロール・人数スピナー・ステップ管理・解説パネル
          Container(
            width: isCompactWidth ? 225 : 268,
            decoration: const BoxDecoration(
              color: AppColors.cardLight,
              border: Border(left: BorderSide(color: AppColors.border)),
            ),
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 0. オフェンス / ディフェンス 切り替え（1行表示・駒位置連動）
                SegmentedButton<String>(
                  showSelectedIcon: false,
                  style: ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    padding: WidgetStateProperty.all(const EdgeInsets.symmetric(horizontal: 4, vertical: 8)),
                    backgroundColor: WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return _tacticSide == 'defense' ? _defenseTokenColor : _offenseTokenColor;
                      }
                      return Colors.white;
                    }),
                    foregroundColor: WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return Colors.white;
                      }
                      return AppColors.textDark;
                    }),
                  ),
                  segments: const [
                    ButtonSegment(
                      value: 'offense',
                      label: Text(
                        'オフェンス',
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.visible,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                    ButtonSegment(
                      value: 'defense',
                      label: Text(
                        'ディフェンス',
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.visible,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                  selected: {_tacticSide},
                  onSelectionChanged: (s) => _handleSwitchTacticSide(s.first),
                ),
                const SizedBox(height: 8),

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
                    ButtonSegment(value: 0.5, label: Text('0.5x', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold))),
                    ButtonSegment(value: 1.0, label: Text('1.0x', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold))),
                    ButtonSegment(value: 1.5, label: Text('1.5x', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold))),
                  ],
                  selected: {_playbackSpeed},
                  onSelectionChanged: (s) => setState(() => _playbackSpeed = s.first),
                ),

                const SizedBox(height: 6),
                // 軌跡・残像表示トグル
                Row(
                  children: [
                    Expanded(
                      child: Material(
                        color: _showTrailsOnPlay ? AppColors.primaryNavy.withValues(alpha: 0.12) : Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => setState(() => _showTrailsOnPlay = !_showTrailsOnPlay),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: _showTrailsOnPlay ? AppColors.primaryNavy : AppColors.border,
                                width: _showTrailsOnPlay ? 1.6 : 1.0,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _showTrailsOnPlay ? Icons.check_circle : Icons.timeline,
                                  size: 19,
                                  color: _showTrailsOnPlay ? AppColors.primaryNavy : AppColors.textMuted,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  '軌跡',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.bold,
                                    color: _showTrailsOnPlay ? AppColors.primaryNavy : AppColors.textDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Material(
                        color: _showGhostPrevious ? AppColors.primaryNavy.withValues(alpha: 0.12) : Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => setState(() => _showGhostPrevious = !_showGhostPrevious),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: _showGhostPrevious ? AppColors.primaryNavy : AppColors.border,
                                width: _showGhostPrevious ? 1.6 : 1.0,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  _showGhostPrevious ? Icons.check_circle : Icons.blur_on,
                                  size: 19,
                                  color: _showGhostPrevious ? AppColors.primaryNavy : AppColors.textMuted,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  '残像',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.bold,
                                    color: _showGhostPrevious ? AppColors.primaryNavy : AppColors.textDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                // 2. コマ人数スピナー＆「DF自動追尾 ON/OFF」トグルボタン
                if (canEdit) ...[
                  const Divider(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _CountSpinner(
                          label: 'OF',
                          color: _offenseTokenColor,
                          count: _visibleCount('offense'),
                          onDec: () => _updateTeamCount('offense', -1),
                          onInc: () => _updateTeamCount('offense', 1),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _CountSpinner(
                          label: 'DF',
                          color: _defenseTokenColor,
                          count: _visibleCount('defense'),
                          onDec: () => _updateTeamCount('defense', -1),
                          onInc: () => _updateTeamCount('defense', 1),
                        ),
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
                        onPressed: (_isPlaying || _frames.length <= 1) ? null : _confirmAndDeleteCurrentFrame,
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
                        label: Text('Step ${idx + 1}', style: const TextStyle(fontSize: 12)),
                        selected: selected,
                        selectedColor: AppColors.accentOrange,
                        checkmarkColor: Colors.white,
                        backgroundColor: Colors.white,
                        side: BorderSide(
                          color: selected ? AppColors.accentOrange : AppColors.border,
                          width: selected ? 1.5 : 1.0,
                        ),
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
                const Row(
                  children: [
                    Icon(Icons.notes_rounded, size: 19, color: AppColors.primaryNavy),
                    SizedBox(width: 6),
                    Text(
                      '作戦解説・ポイントメモ',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.primaryNavy),
                    ),
                  ],
                ),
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
    return Material(
      color: selected ? AppColors.primaryNavy : Colors.white,
      borderRadius: BorderRadius.circular(10),
      elevation: selected ? 2 : 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? AppColors.accentOrange : AppColors.border,
              width: selected ? 1.8 : 1.1,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: selected ? AppColors.accentOrange : AppColors.primaryNavy, size: 24),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: selected ? Colors.white : AppColors.textDark,
                ),
              ),
            ],
          ),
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.4), width: 1.2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color)),
          InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: onDec,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(Icons.remove, size: 19, color: color),
            ),
          ),
          Text('$count', style: AppTheme.tabularNumber(fontSize: 15.5, color: color)),
          InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: onInc,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(Icons.add, size: 19, color: color),
            ),
          ),
        ],
      ),
    );
  }
}
