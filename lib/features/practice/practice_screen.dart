import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../main.dart';
import '../tactics/tactic_models.dart';
import '../team/team_provider.dart';
import 'practice_models.dart';

/// SCR-06: 練習メニュー・スケジュール管理画面
class PracticeScreen extends ConsumerStatefulWidget {
  const PracticeScreen({super.key});

  @override
  ConsumerState<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends ConsumerState<PracticeScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedCategory = 'すべて';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _openTacticBoardById(String tacticId, List<LocalTactic> tactics, bool canEdit) {
    final target = tactics.where((t) => t.id == tacticId).firstOrNull;
    if (target == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('紐づけられた作戦が見つかりません（削除された可能性があります）'), backgroundColor: AppColors.warning),
      );
      return;
    }
    context.push(canEdit ? '/tactics/editor' : '/tactics/editor?readonly=1', extra: target);
  }

  Future<void> _openMenuEditorDialog({
    LocalPracticeMenusData? existing,
    required List<LocalTactic> tactics,
  }) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final memoCtrl = TextEditingController(text: existing?.memo ?? '');
    final durationCtrl = TextEditingController(text: (existing?.durationMin ?? 15).toString());
    final playersCtrl = TextEditingController(text: (existing?.requiredPlayers ?? 5).toString());
    final courtCtrl = TextEditingController(text: (existing?.courtCount ?? 1).toString());

    final selectedCategories = <String>{
      if (existing != null) ...parsePracticeCategories(existing.category) else 'シュート',
    };

    String? linkedTacticId = (existing?.linkedTacticId != null && tactics.any((t) => t.id == existing!.linkedTacticId))
        ? existing!.linkedTacticId
        : null;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? '練習メニューの新規登録' : '練習メニューの編集'),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'メニュー名 *',
                      hintText: '例: ドリブルチェンジからのプルアップジャンパー',
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text('カテゴリ（複数選択可）*', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                      Text(
                        '選択中: ${selectedCategories.length}個',
                        style: const TextStyle(fontSize: 11.5, color: AppColors.primaryNavy, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: kPracticeCategories.map((cat) {
                      final isSelected = selectedCategories.contains(cat);
                      return FilterChip(
                        label: Text(cat, style: const TextStyle(fontSize: 12)),
                        selected: isSelected,
                        selectedColor: AppColors.primaryNavy.withValues(alpha: 0.16),
                        checkmarkColor: AppColors.primaryNavy,
                        onSelected: (checked) {
                          setDialogState(() {
                            if (checked) {
                              selectedCategories.add(cat);
                            } else if (selectedCategories.length > 1) {
                              selectedCategories.remove(cat);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: durationCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: '時間(分)'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: playersCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: '人数'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: courtCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'コート数'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String?>(
                    initialValue: linkedTacticId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: '連携する作戦板（任意）',
                      prefixIcon: Icon(Icons.sports_basketball, size: 18),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(value: null, child: Text('連携なし')),
                      ...tactics.map((t) => DropdownMenuItem<String?>(
                            value: t.id,
                            child: Text(t.title, overflow: TextOverflow.ellipsis),
                          )),
                    ],
                    onChanged: (v) => setDialogState(() => linkedTacticId = v),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: memoCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: '意識するポイント・ルールメモ',
                      hintText: '例: レッグスルーから即ストップしてシュート。左右各10本インでクリア。',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('キャンセル')),
            ElevatedButton(
              onPressed: () {
                if (titleCtrl.text.trim().isNotEmpty && selectedCategories.isNotEmpty) {
                  Navigator.pop(ctx, true);
                }
              },
              child: const Text('保存'),
            ),
          ],
        ),
      ),
    );

    if (saved != true) return;
    final team = ref.read(currentTeamProvider);
    if (team == null) return;

    final orderedCategories = kPracticeCategories.where((c) => selectedCategories.contains(c)).toList();

    await savePracticeMenu(
      db: ref.read(appDatabaseProvider),
      team: team,
      existingId: existing?.id,
      title: titleCtrl.text.trim(),
      categories: orderedCategories,
      requiredPlayers: int.tryParse(playersCtrl.text.trim()) ?? 5,
      memo: memoCtrl.text.trim(),
      durationMin: int.tryParse(durationCtrl.text.trim()) ?? 15,
      courtCount: int.tryParse(courtCtrl.text.trim()) ?? 1,
      linkedTacticId: linkedTacticId,
    );
  }

  Future<void> _openScheduleEditorDialog({
    LocalPracticeSchedule? existing,
    required List<LocalPracticeMenusData> menus,
    required List<LocalTactic> tactics,
  }) async {
    DateTime selectedDate = existing?.targetDate.toLocal() ?? DateTime.now();
    final titleCtrl = TextEditingController(
      text: existing?.title ?? '${DateFormat('M/d').format(selectedDate)} チーム練習',
    );
    List<ScheduleMenuItem> items = existing != null
        ? ScheduleMenuItem.decodeList(existing.itemsJson)
        : [
            ScheduleMenuItem(
              itemId: const Uuid().v4(),
              title: 'ダイナミックストレッチ・フットワーク',
              categories: const ['ウォーミングアップ'],
              durationMin: 15,
            ),
          ];

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final totalMin = items.fold<int>(0, (sum, e) => sum + e.durationMin);
          return AlertDialog(
            title: Text(existing == null ? '練習日程・時間割の作成' : '練習日程・時間割の編集'),
            content: SizedBox(
              width: 560,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: selectedDate,
                              firstDate: DateTime(2024),
                              lastDate: DateTime(2030),
                            );
                            if (picked != null) {
                              setDialogState(() {
                                selectedDate = picked;
                                if (existing == null) {
                                  titleCtrl.text = '${DateFormat('M/d').format(picked)} チーム練習';
                                }
                              });
                            }
                          },
                          icon: const Icon(Icons.calendar_today, size: 16),
                          label: Text(DateFormat('yyyy/MM/dd (E)', 'ja').format(selectedDate)),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.primaryNavy.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '合計時間: $totalMin 分',
                            style: AppTheme.tabularNumber(fontSize: 13, color: AppColors.primaryNavy),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(labelText: '練習タイトル *', hintText: '例: 体育館全面練習・ディフェンス強化'),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        const Text('タイムテーブル構成', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            if (menus.isNotEmpty)
                              ActionChip(
                                avatar: const Icon(Icons.library_add, size: 16),
                                label: const Text('ライブラリから追加', style: TextStyle(fontSize: 11.5)),
                                onPressed: () async {
                                  final pickedMenu = await showDialog<LocalPracticeMenusData>(
                                    context: ctx,
                                    builder: (mCtx) => SimpleDialog(
                                      title: const Text('メニューを選択'),
                                      children: menus.map((m) {
                                        final cats = parsePracticeCategories(m.category).join('・');
                                        return SimpleDialogOption(
                                          onPressed: () => Navigator.pop(mCtx, m),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(m.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                                                    Text(cats, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text('${m.durationMin ?? 15}分', style: const TextStyle(color: AppColors.textMuted)),
                                            ],
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  );
                                  if (pickedMenu != null) {
                                    setDialogState(() {
                                      items.add(ScheduleMenuItem(
                                        itemId: const Uuid().v4(),
                                        menuId: pickedMenu.id,
                                        title: pickedMenu.title,
                                        categories: parsePracticeCategories(pickedMenu.category),
                                        durationMin: pickedMenu.durationMin ?? 15,
                                        linkedTacticId: pickedMenu.linkedTacticId,
                                        note: pickedMenu.memo,
                                      ));
                                    });
                                  }
                                },
                              ),
                            ActionChip(
                              avatar: const Icon(Icons.add, size: 16),
                              label: const Text('フリー項目追加', style: TextStyle(fontSize: 11.5)),
                              onPressed: () {
                                setDialogState(() {
                                  items.add(ScheduleMenuItem(
                                    itemId: const Uuid().v4(),
                                    title: '5on5 スクリメージ',
                                    categories: const ['チーム戦術'],
                                    durationMin: 20,
                                  ));
                                });
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (items.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('上のボタンから練習メニューを追加してください', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textMuted)),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 6),
                        itemBuilder: (_, idx) {
                          final item = items[idx];
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceLight,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 13,
                                  backgroundColor: AppColors.primaryNavy,
                                  child: Text('${idx + 1}', style: const TextStyle(color: Colors.white, fontSize: 11)),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(item.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                      Text(
                                        '${item.categoryLabel}  |  ${item.durationMin}分${item.linkedTacticId != null ? "  |  作戦連携あり" : ""}',
                                        style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: '時間変更・編集',
                                  constraints: const BoxConstraints(),
                                  padding: const EdgeInsets.all(6),
                                  icon: const Icon(Icons.edit_outlined, size: 18),
                                  onPressed: () async {
                                    final editTitleCtrl = TextEditingController(text: item.title);
                                    final editMinCtrl = TextEditingController(text: item.durationMin.toString());
                                    final ok = await showDialog<bool>(
                                      context: ctx,
                                      builder: (eCtx) => AlertDialog(
                                        title: const Text('項目の編集'),
                                        content: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            TextField(controller: editTitleCtrl, decoration: const InputDecoration(labelText: '項目名')),
                                            const SizedBox(height: 10),
                                            TextField(
                                              controller: editMinCtrl,
                                              keyboardType: TextInputType.number,
                                              decoration: const InputDecoration(labelText: '所要時間(分)'),
                                            ),
                                          ],
                                        ),
                                        actions: [
                                          TextButton(onPressed: () => Navigator.pop(eCtx, false), child: const Text('キャンセル')),
                                          ElevatedButton(onPressed: () => Navigator.pop(eCtx, true), child: const Text('反映')),
                                        ],
                                      ),
                                    );
                                    if (ok == true && editTitleCtrl.text.trim().isNotEmpty) {
                                      setDialogState(() {
                                        items[idx] = ScheduleMenuItem(
                                          itemId: item.itemId,
                                          menuId: item.menuId,
                                          title: editTitleCtrl.text.trim(),
                                          categories: item.categories,
                                          durationMin: int.tryParse(editMinCtrl.text.trim()) ?? item.durationMin,
                                          linkedTacticId: item.linkedTacticId,
                                          note: item.note,
                                        );
                                      });
                                    }
                                  },
                                ),
                                IconButton(
                                  tooltip: '削除',
                                  constraints: const BoxConstraints(),
                                  padding: const EdgeInsets.all(6),
                                  icon: const Icon(Icons.close, size: 18, color: AppColors.danger),
                                  onPressed: () => setDialogState(() => items.removeAt(idx)),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('キャンセル')),
              ElevatedButton(
                onPressed: () {
                  if (titleCtrl.text.trim().isNotEmpty) {
                    Navigator.pop(ctx, true);
                  }
                },
                child: const Text('日程を保存'),
              ),
            ],
          );
        },
      ),
    );

    if (saved != true) return;
    final team = ref.read(currentTeamProvider);
    if (team == null) return;

    await savePracticeSchedule(
      db: ref.read(appDatabaseProvider),
      team: team,
      existingId: existing?.id,
      targetDate: selectedDate,
      title: titleCtrl.text.trim(),
      items: items,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentTeam = ref.watch(currentTeamProvider);
    final canEdit = currentTeam?.hasCreatePermission ?? false;
    final schedulesAsync = ref.watch(teamPracticeSchedulesProvider);
    final menusAsync = ref.watch(teamPracticeMenusProvider);
    final tactics = ref.watch(teamTacticsProvider).valueOrNull ?? [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('練習メニュー・日程表'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.accentOrange,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.calendar_month), text: '練習日程・時間割'),
            Tab(icon: Icon(Icons.fitness_center), text: '練習メニュー集'),
          ],
        ),
      ),
      floatingActionButton: canEdit
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.accentOrange,
              foregroundColor: Colors.white,
              onPressed: () {
                final menus = menusAsync.valueOrNull ?? [];
                if (_tabController.index == 0) {
                  _openScheduleEditorDialog(menus: menus, tactics: tactics);
                } else {
                  _openMenuEditorDialog(tactics: tactics);
                }
              },
              icon: const Icon(Icons.add),
              label: Text(_tabController.index == 0 ? '練習日程を作成' : 'メニューを登録'),
            )
          : null,
      body: SafeArea(
        child: TabBarView(
          controller: _tabController,
          children: [
            schedulesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Text('練習日程の読み込みに失敗しました: $e', textAlign: TextAlign.center),
                ),
              ),
              data: (schedules) {
                if (schedules.isEmpty) {
                  return Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 96),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.event_available_outlined, size: 64, color: AppColors.textMuted),
                          const SizedBox(height: 12),
                          const Text('練習日程がまだ登録されていません', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 6),
                          Text(
                            canEdit
                                ? '右下の「練習日程を作成」から練習日ごとの時間割を組み立てましょう。'
                                : '監督または権限を持つメンバーが練習日程を作成するとここに表示されます。',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final menus = menusAsync.valueOrNull ?? [];
                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 840),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                      itemCount: schedules.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final sched = schedules[index];
                        final items = ScheduleMenuItem.decodeList(sched.itemsJson);
                        final totalMin = items.fold<int>(0, (sum, e) => sum + e.durationMin);
                        final dateStr = DateFormat('yyyy/MM/dd (E)', 'ja').format(sched.targetDate.toLocal());

                        return Card(
                          child: ExpansionTile(
                            initiallyExpanded: index == 0,
                            leading: Container(
                              width: 48,
                              height: 48,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: AppColors.primaryNavy,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    DateFormat('M/d').format(sched.targetDate.toLocal()),
                                    style: AppTheme.tabularNumber(fontSize: 14, color: Colors.white),
                                  ),
                                  Text(
                                    DateFormat('E', 'ja').format(sched.targetDate.toLocal()),
                                    style: const TextStyle(fontSize: 10, color: Colors.white70),
                                  ),
                                ],
                              ),
                            ),
                            title: Row(
                              children: [
                                Expanded(child: Text(sched.title, style: const TextStyle(fontWeight: FontWeight.bold))),
                                if (sched.isDirty)
                                  const Padding(
                                    padding: EdgeInsets.only(left: 6),
                                    child: Icon(Icons.cloud_upload_outlined, size: 16, color: AppColors.warning),
                                  ),
                              ],
                            ),
                            subtitle: Text(
                              '$dateStr  |  全${items.length}項目（合計 $totalMin分）',
                              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                            ),
                            trailing: canEdit
                                ? Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: '編集',
                                        constraints: const BoxConstraints(),
                                        padding: const EdgeInsets.all(6),
                                        icon: const Icon(Icons.edit_outlined, size: 20),
                                        onPressed: () => _openScheduleEditorDialog(
                                          existing: sched,
                                          menus: menus,
                                          tactics: tactics,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: '削除',
                                        constraints: const BoxConstraints(),
                                        padding: const EdgeInsets.all(6),
                                        icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.danger),
                                        onPressed: () => deletePracticeSchedule(ref.read(appDatabaseProvider), sched.id),
                                      ),
                                    ],
                                  )
                                : null,
                            children: [
                              const Divider(height: 1),
                              if (items.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.all(14),
                                  child: Text('タイムテーブル項目が未登録です', style: TextStyle(color: AppColors.textMuted)),
                                )
                              else
                                ...items.asMap().entries.map((entry) {
                                  final idx = entry.key;
                                  final item = entry.value;
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        CircleAvatar(
                                          radius: 13,
                                          backgroundColor: AppColors.accentOrange.withValues(alpha: 0.15),
                                          child: Text('${idx + 1}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.accentOrange)),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(item.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                                              const SizedBox(height: 2),
                                              Text(
                                                '${item.categoryLabel}  |  ${item.durationMin}分${item.note.isNotEmpty ? "\n${item.note}" : ""}',
                                                style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                                              ),
                                              if (item.linkedTacticId != null) ...[
                                                const SizedBox(height: 6),
                                                OutlinedButton.icon(
                                                  style: OutlinedButton.styleFrom(
                                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                                    minimumSize: Size.zero,
                                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                                  ),
                                                  onPressed: () => _openTacticBoardById(item.linkedTacticId!, tactics, canEdit),
                                                  icon: const Icon(Icons.play_circle_outline, size: 15),
                                                  label: const Text('連携作戦を確認', style: TextStyle(fontSize: 11.5)),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                );
              },
            ),

            menusAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Text('メニューの読み込みに失敗しました: $e', textAlign: TextAlign.center),
                ),
              ),
              data: (menus) {
                final filtered = _selectedCategory == 'すべて'
                    ? menus
                    : menus.where((m) => parsePracticeCategories(m.category).contains(_selectedCategory)).toList();

                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 840),
                    child: Column(
                      children: [
                        SizedBox(
                          height: 52,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            children: ['すべて', ...kPracticeCategories].map((cat) {
                              final selected = _selectedCategory == cat;
                              return Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text(cat, style: const TextStyle(fontSize: 12)),
                                  selected: selected,
                                  onSelected: (_) => setState(() => _selectedCategory = cat),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        Expanded(
                          child: filtered.isEmpty
                              ? Center(
                                  child: SingleChildScrollView(
                                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 96),
                                    child: Text(
                                      menus.isEmpty ? '練習メニューがまだ登録されていません' : '該当カテゴリのメニューはありません',
                                      style: const TextStyle(color: AppColors.textMuted),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                )
                              : ListView.separated(
                                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                                  itemCount: filtered.length,
                                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                                  itemBuilder: (context, index) {
                                    final menu = filtered[index];
                                    final cats = parsePracticeCategories(menu.category);
                                    final linkedTactic = menu.linkedTacticId != null
                                        ? tactics.where((t) => t.id == menu.linkedTacticId).firstOrNull
                                        : null;

                                    return Card(
                                      child: Padding(
                                        padding: const EdgeInsets.all(14),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Expanded(
                                                  child: Wrap(
                                                    spacing: 6,
                                                    runSpacing: 4,
                                                    crossAxisAlignment: WrapCrossAlignment.center,
                                                    children: [
                                                      ...cats.map((cat) => Container(
                                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                            decoration: BoxDecoration(
                                                              color: AppColors.primaryNavy.withValues(alpha: 0.1),
                                                              borderRadius: BorderRadius.circular(6),
                                                            ),
                                                            child: Text(
                                                              cat,
                                                              style: const TextStyle(
                                                                fontSize: 11,
                                                                fontWeight: FontWeight.bold,
                                                                color: AppColors.primaryNavy,
                                                              ),
                                                            ),
                                                          )),
                                                      Text(
                                                        '目安 ${menu.durationMin ?? 15}分  |  ${menu.requiredPlayers}人〜  |  コート${menu.courtCount ?? 1}面',
                                                        style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                if (canEdit) ...[
                                                  IconButton(
                                                    tooltip: '編集',
                                                    constraints: const BoxConstraints(),
                                                    padding: const EdgeInsets.all(6),
                                                    icon: const Icon(Icons.edit_outlined, size: 19),
                                                    onPressed: () => _openMenuEditorDialog(existing: menu, tactics: tactics),
                                                  ),
                                                  IconButton(
                                                    tooltip: '削除',
                                                    constraints: const BoxConstraints(),
                                                    padding: const EdgeInsets.all(6),
                                                    icon: const Icon(Icons.delete_outline, size: 19, color: AppColors.danger),
                                                    onPressed: () => deletePracticeMenu(ref.read(appDatabaseProvider), menu.id),
                                                  ),
                                                ],
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            Text(menu.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                            if (menu.memo.isNotEmpty) ...[
                                              const SizedBox(height: 4),
                                              Text(menu.memo, style: const TextStyle(fontSize: 13, color: AppColors.textDark)),
                                            ],
                                            if (linkedTactic != null) ...[
                                              const SizedBox(height: 10),
                                              OutlinedButton.icon(
                                                onPressed: () => _openTacticBoardById(linkedTactic.id, tactics, canEdit),
                                                icon: const Icon(Icons.sports_basketball, size: 16, color: AppColors.accentOrange),
                                                label: Text('連携作戦を開く: ${linkedTactic.title}', style: const TextStyle(fontSize: 12)),
                                              ),
                                            ],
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
              },
            ),
          ],
        ),
      ),
    );
  }
}
