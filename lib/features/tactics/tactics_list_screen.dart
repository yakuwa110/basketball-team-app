import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../main.dart';
import '../team/team_provider.dart';
import 'court_painter.dart';
import 'tactic_models.dart';

/// 一覧表示用の解析済みメタデータ
class _ParsedTacticMeta {
  final List<TacticKeyframe> frames;
  final String side; // 'offense' | 'defense'

  const _ParsedTacticMeta({required this.frames, required this.side});

  factory _ParsedTacticMeta.fromTactic(LocalTactic item) {
    List<TacticKeyframe> frames = [];
    try {
      final decoded = jsonDecode(item.keyframesJson) as List;
      frames = decoded.map((e) => TacticKeyframe.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {}

    final isDefense = item.title.contains('ディフェンス') ||
        item.title.contains('ゾーン') ||
        item.title.contains('プレス') ||
        item.title.contains('マンツー') ||
        item.title.contains('ボックス') ||
        item.title.contains('守備');

    return _ParsedTacticMeta(
      frames: frames,
      side: isDefense ? 'defense' : 'offense',
    );
  }
}

/// SCR-04: 作戦板一覧画面（検索・絞り込み・ソート・盤面プレビュー・ピン留め・複製対応）
class TacticsListScreen extends ConsumerStatefulWidget {
  const TacticsListScreen({super.key});

  @override
  ConsumerState<TacticsListScreen> createState() => _TacticsListScreenState();
}

class _TacticsListScreenState extends ConsumerState<TacticsListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _sideFilter = 'all'; // 'all' | 'offense' | 'defense'
  String _courtFilter = 'all'; // 'all' | 'half' | 'full'
  String _sourceFilter = 'all'; // 'all' | 'ai' | 'manual'
  bool _onlyPinned = false;
  String _sortBy = 'updated_desc'; // 'updated_desc' | 'updated_asc' | 'title_asc'
  Set<String> _pinnedIds = {};

  static const _pinnedPrefsKey = 'pinned_tactic_ids_v1';

  @override
  void initState() {
    super.initState();
    _loadPinnedIds();
  }

  Future<void> _loadPinnedIds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_pinnedPrefsKey) ?? [];
      if (mounted) {
        setState(() => _pinnedIds = list.toSet());
      }
    } catch (_) {}
  }

  Future<void> _togglePin(String id) async {
    setState(() {
      if (_pinnedIds.contains(id)) {
        _pinnedIds.remove(id);
      } else {
        _pinnedIds.add(id);
      }
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_pinnedPrefsKey, _pinnedIds.toList());
    } catch (_) {}
  }

  Future<void> _duplicateTactic(LocalTactic item, _ParsedTacticMeta meta) async {
    final team = ref.read(currentTeamProvider);
    if (team == null) return;
    final frames = meta.frames.isNotEmpty ? meta.frames : [TacticKeyframe.initial(courtType: item.courtType)];
    try {
      await saveTactic(
        db: ref.read(appDatabaseProvider),
        team: team,
        existingId: null,
        title: '${item.title}（コピー）',
        courtType: item.courtType,
        description: item.description,
        keyframes: frames,
        aiProvider: item.aiProvider,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('「${item.title}」を複製しました'),
          backgroundColor: AppColors.success,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('複製に失敗しました: $e'), backgroundColor: AppColors.danger),
      );
    }
  }

  void _resetFilters() {
    setState(() {
      _searchController.clear();
      _searchQuery = '';
      _sideFilter = 'all';
      _courtFilter = 'all';
      _sourceFilter = 'all';
      _onlyPinned = false;
    });
  }

  bool get _hasActiveFilters =>
      _searchQuery.isNotEmpty ||
      _sideFilter != 'all' ||
      _courtFilter != 'all' ||
      _sourceFilter != 'all' ||
      _onlyPinned;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tacticsAsync = ref.watch(teamTacticsProvider);
    final currentTeam = ref.watch(currentTeamProvider);
    final canEdit = currentTeam?.hasCreatePermission ?? false;
    final isNarrow = MediaQuery.of(context).size.width < 460;

    return Scaffold(
      appBar: AppBar(
        title: Text(isNarrow ? '作戦板' : '作戦板（Tactical Board）'),
        actions: [
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
            onPressed: () => context.push('/tactics/editor?quick=1'),
            icon: const Icon(Icons.bolt, color: AppColors.accentOrange, size: 20),
            label: Text(
              isNarrow ? 'ボード' : 'ホワイトボード',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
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
              label: const Text('新規作戦を作成', style: TextStyle(fontWeight: FontWeight.bold)),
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

            final metaMap = <String, _ParsedTacticMeta>{
              for (final t in tactics) t.id: _ParsedTacticMeta.fromTactic(t),
            };

            // 絞り込み適用
            final q = _searchQuery.trim().toLowerCase();
            final filtered = tactics.where((item) {
              final meta = metaMap[item.id]!;
              final isAi = item.aiProvider != 'manual';
              if (_onlyPinned && !_pinnedIds.contains(item.id)) return false;
              if (_sideFilter != 'all' && meta.side != _sideFilter) return false;
              if (_courtFilter != 'all' && item.courtType != _courtFilter) return false;
              if (_sourceFilter == 'ai' && !isAi) return false;
              if (_sourceFilter == 'manual' && isAi) return false;
              if (q.isNotEmpty) {
                final hitTitle = item.title.toLowerCase().contains(q);
                final hitDesc = item.description.toLowerCase().contains(q);
                if (!hitTitle && !hitDesc) return false;
              }
              return true;
            }).toList();

            // ピン留め優先 ＋ 選択順ソート
            filtered.sort((a, b) {
              final pinA = _pinnedIds.contains(a.id) ? 0 : 1;
              final pinB = _pinnedIds.contains(b.id) ? 0 : 1;
              if (pinA != pinB) return pinA.compareTo(pinB);

              switch (_sortBy) {
                case 'updated_asc':
                  return a.updatedAt.compareTo(b.updatedAt);
                case 'title_asc':
                  return a.title.compareTo(b.title);
                case 'updated_desc':
                default:
                  return b.updatedAt.compareTo(a.updatedAt);
              }
            });

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 880),
                child: Column(
                  children: [
                    // 検索バー・絞り込みチップ・ソートバー
                    Container(
                      margin: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            height: 44,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _searchController,
                                    onChanged: (v) => setState(() => _searchQuery = v),
                                    style: const TextStyle(fontSize: 13.5),
                                    decoration: InputDecoration(
                                      isDense: true,
                                      hintText: '戦術名・ポイントメモで検索...',
                                      prefixIcon: const Icon(Icons.search, size: 20),
                                      prefixIconConstraints: const BoxConstraints(minWidth: 38, minHeight: 44),
                                      suffixIcon: _searchQuery.isNotEmpty
                                          ? IconButton(
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(minWidth: 36, minHeight: 44),
                                              icon: const Icon(Icons.clear, size: 18),
                                              onPressed: () {
                                                _searchController.clear();
                                                setState(() => _searchQuery = '');
                                              },
                                            )
                                          : null,
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  height: 44,
                                  alignment: Alignment.center,
                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: _sortBy,
                                      isDense: true,
                                      padding: EdgeInsets.zero,
                                      alignment: AlignmentDirectional.center,
                                      icon: const Padding(
                                        padding: EdgeInsets.only(left: 4),
                                        child: Icon(Icons.sort, size: 18, color: AppColors.primaryNavy),
                                      ),
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textDark,
                                        height: 1.2,
                                      ),
                                      items: const [
                                        DropdownMenuItem(
                                          value: 'updated_desc',
                                          alignment: Alignment.center,
                                          child: Text('更新が新しい順'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'updated_asc',
                                          alignment: Alignment.center,
                                          child: Text('更新が古い順'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'title_asc',
                                          alignment: Alignment.center,
                                          child: Text('タイトル順'),
                                        ),
                                      ],
                                      onChanged: (val) {
                                        if (val != null) setState(() => _sortBy = val);
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildFilterGroupRow(
                                categoryLabel: '種別',
                                chips: [
                                  _buildFilterChip(
                                    label: 'すべて (${tactics.length})',
                                    selected: _sideFilter == 'all',
                                    onTap: () => setState(() => _sideFilter = 'all'),
                                  ),
                                  _buildFilterChip(
                                    label: 'オフェンス',
                                    selected: _sideFilter == 'offense',
                                    activeColor: AppColors.accentOrange,
                                    onTap: () => setState(() => _sideFilter = _sideFilter == 'offense' ? 'all' : 'offense'),
                                  ),
                                  _buildFilterChip(
                                    label: 'ディフェンス',
                                    selected: _sideFilter == 'defense',
                                    activeColor: AppColors.primaryNavy,
                                    onTap: () => setState(() => _sideFilter = _sideFilter == 'defense' ? 'all' : 'defense'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              _buildFilterGroupRow(
                                categoryLabel: 'コート',
                                chips: [
                                  _buildFilterChip(
                                    label: 'すべて',
                                    selected: _courtFilter == 'all',
                                    onTap: () => setState(() => _courtFilter = 'all'),
                                  ),
                                  _buildFilterChip(
                                    label: 'ハーフコート',
                                    selected: _courtFilter == 'half',
                                    onTap: () => setState(() => _courtFilter = _courtFilter == 'half' ? 'all' : 'half'),
                                  ),
                                  _buildFilterChip(
                                    label: 'オールコート',
                                    selected: _courtFilter == 'full',
                                    onTap: () => setState(() => _courtFilter = _courtFilter == 'full' ? 'all' : 'full'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              _buildFilterGroupRow(
                                categoryLabel: '条件',
                                chips: [
                                  _buildFilterChip(
                                    label: 'AI生成',
                                    icon: Icons.auto_awesome,
                                    selected: _sourceFilter == 'ai',
                                    onTap: () => setState(() => _sourceFilter = _sourceFilter == 'ai' ? 'all' : 'ai'),
                                  ),
                                  _buildFilterChip(
                                    label: 'ピン留めのみ',
                                    icon: Icons.push_pin,
                                    selected: _onlyPinned,
                                    onTap: () => setState(() => _onlyPinned = !_onlyPinned),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          if (_hasActiveFilters) ...[
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '絞り込み結果: ${filtered.length} 件 / 全 ${tactics.length} 件',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primaryNavy,
                                  ),
                                ),
                                InkWell(
                                  onTap: _resetFilters,
                                  child: const Text(
                                    '条件をリセット',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.accentOrange,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),

                    // 作戦カードリスト
                    Expanded(
                      child: filtered.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.search_off, size: 48, color: AppColors.textMuted),
                                    const SizedBox(height: 10),
                                    const Text(
                                      '条件に一致する作戦が見つかりませんでした',
                                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                                    ),
                                    const SizedBox(height: 8),
                                    OutlinedButton.icon(
                                      onPressed: _resetFilters,
                                      icon: const Icon(Icons.refresh, size: 18),
                                      label: const Text('絞り込み条件をクリア'),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 10, 16, 92),
                              itemCount: filtered.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final item = filtered[index];
                                final meta = metaMap[item.id]!;
                                final isAi = item.aiProvider != 'manual';
                                final isPinned = _pinnedIds.contains(item.id);
                                final stepCount = meta.frames.isEmpty ? 1 : meta.frames.length;
                                final dateStr = DateFormat('yyyy/MM/dd HH:mm').format(item.updatedAt.toLocal());

                                return Card(
                                  elevation: isPinned ? 2 : 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    side: BorderSide(
                                      color: isPinned ? AppColors.accentOrange : AppColors.border,
                                      width: isPinned ? 1.5 : 1.0,
                                    ),
                                  ),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () => context.push('/tactics/editor', extra: item),
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          // Step 1 盤面ミニプレビュー
                                          _TacticMiniPreview(
                                            courtType: item.courtType,
                                            firstFrame: meta.frames.isNotEmpty ? meta.frames.first : null,
                                          ),
                                          const SizedBox(width: 12),

                                          // 中央：タイトル・バッジ・解説・更新日時
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    if (isPinned)
                                                      const Padding(
                                                        padding: EdgeInsets.only(right: 4),
                                                        child: Icon(
                                                          Icons.push_pin,
                                                          size: 16,
                                                          color: AppColors.accentOrange,
                                                        ),
                                                      ),
                                                    Expanded(
                                                      child: Text(
                                                        item.title,
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                        style: const TextStyle(
                                                          fontWeight: FontWeight.bold,
                                                          fontSize: 16,
                                                          color: AppColors.textDark,
                                                        ),
                                                      ),
                                                    ),
                                                    if (item.isDirty)
                                                      const Tooltip(
                                                        message: '未同期（オンライン復帰時に自動送信）',
                                                        child: Icon(
                                                          Icons.cloud_upload_outlined,
                                                          size: 18,
                                                          color: AppColors.warning,
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                                const SizedBox(height: 6),
                                                Wrap(
                                                  spacing: 6,
                                                  runSpacing: 4,
                                                  children: [
                                                    _MetaBadge(
                                                      label: meta.side == 'defense' ? 'ディフェンス' : 'オフェンス',
                                                      bgColor: (meta.side == 'defense'
                                                              ? AppColors.primaryNavy
                                                              : AppColors.accentOrange)
                                                          .withValues(alpha: 0.14),
                                                      textColor: meta.side == 'defense'
                                                          ? AppColors.primaryNavy
                                                          : AppColors.accentOrange,
                                                    ),
                                                    _MetaBadge(
                                                      label: item.courtType == 'full' ? 'オールコート' : 'ハーフコート',
                                                      bgColor: Colors.grey.shade100,
                                                      textColor: AppColors.textDark,
                                                    ),
                                                    _MetaBadge(
                                                      label: '全$stepCountステップ',
                                                      bgColor: Colors.blueGrey.shade50,
                                                      textColor: AppColors.primaryNavy,
                                                    ),
                                                    if (isAi)
                                                      _MetaBadge(
                                                        label: 'AI生成',
                                                        icon: Icons.auto_awesome,
                                                        bgColor: AppColors.accentOrange.withValues(alpha: 0.14),
                                                        textColor: AppColors.accentOrange,
                                                      ),
                                                  ],
                                                ),
                                                if (item.description.isNotEmpty) ...[
                                                  const SizedBox(height: 6),
                                                  Text(
                                                    item.description,
                                                    maxLines: 2,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 12.5,
                                                      color: AppColors.textDark,
                                                      height: 1.35,
                                                    ),
                                                  ),
                                                ],
                                                const SizedBox(height: 6),
                                                Text(
                                                  '最終更新: $dateStr',
                                                  style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                                                ),
                                              ],
                                            ),
                                          ),

                                          // 右端：ピン留め・複製・削除アクション
                                          Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              IconButton(
                                                tooltip: isPinned ? 'ピン留め解除' : 'リスト最上部にピン留め',
                                                visualDensity: VisualDensity.compact,
                                                icon: Icon(
                                                  isPinned ? Icons.push_pin : Icons.push_pin_outlined,
                                                  size: 20,
                                                  color: isPinned ? AppColors.accentOrange : AppColors.textMuted,
                                                ),
                                                onPressed: () => _togglePin(item.id),
                                              ),
                                              if (canEdit) ...[
                                                IconButton(
                                                  tooltip: '作戦を複製',
                                                  visualDensity: VisualDensity.compact,
                                                  icon: const Icon(
                                                    Icons.copy_rounded,
                                                    size: 19,
                                                    color: AppColors.primaryNavy,
                                                  ),
                                                  onPressed: () => _duplicateTactic(item, meta),
                                                ),
                                                IconButton(
                                                  tooltip: '削除',
                                                  visualDensity: VisualDensity.compact,
                                                  icon: const Icon(
                                                    Icons.delete_outline,
                                                    size: 20,
                                                    color: AppColors.danger,
                                                  ),
                                                  onPressed: () async {
                                                    final ok = await showDialog<bool>(
                                                      context: context,
                                                      builder: (ctx) => AlertDialog(
                                                        title: const Text(
                                                          '作戦の削除',
                                                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                                        ),
                                                        content: Text(
                                                          '「${item.title}」を削除しますか？\n削除した作戦は元に戻せません。',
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
                                                    if (ok == true) {
                                                      await deleteTactic(ref.read(appDatabaseProvider), item.id);
                                                    }
                                                  },
                                                ),
                                              ],
                                            ],
                                          ),
                                        ],
                                      ),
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
          },
        ),
      ),
    );
  }

  Widget _buildFilterGroupRow({
    required String categoryLabel,
    required List<Widget> chips,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 48,
          child: Text(
            categoryLabel,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
              color: AppColors.textMuted,
            ),
          ),
        ),
        Expanded(
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: chips,
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    IconData? icon,
    Color activeColor = AppColors.primaryNavy,
  }) {
    return Material(
      color: selected ? activeColor : const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? activeColor : AppColors.border,
              width: 1.1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: selected ? Colors.white : activeColor),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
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

class _MetaBadge extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color textColor;
  final IconData? icon;

  const _MetaBadge({
    required this.label,
    required this.bgColor,
    required this.textColor,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: textColor),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: textColor),
          ),
        ],
      ),
    );
  }
}

/// Step 1 の盤面・駒配置ミニサムネイル
class _TacticMiniPreview extends StatelessWidget {
  final String courtType;
  final TacticKeyframe? firstFrame;

  const _TacticMiniPreview({required this.courtType, required this.firstFrame});

  @override
  Widget build(BuildContext context) {
    const double w = 96;
    const double h = 88;
    final frame = firstFrame;

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Stack(
          children: [
            CustomPaint(
              size: const Size(w, h),
              painter: BasketballCourtPainter(
                courtType: courtType,
                strokes: frame?.strokes ?? const [],
                showStrokes: true,
              ),
            ),
            if (frame != null)
              ...frame.tokens.where((t) => t.visible).map((token) {
                const dotSize = 11.0;
                return Positioned(
                  left: (token.x * w - dotSize / 2).clamp(1.0, w - dotSize - 1),
                  top: (token.y * h - dotSize / 2).clamp(1.0, h - dotSize - 1),
                  child: Container(
                    width: dotSize,
                    height: dotSize,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: token.type == 'offense' ? AppColors.accentOrange : AppColors.primaryNavy,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.0),
                    ),
                    child: Text(
                      token.label.replaceAll('#', ''),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 6.5,
                        fontWeight: FontWeight.bold,
                        height: 1.0,
                      ),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
