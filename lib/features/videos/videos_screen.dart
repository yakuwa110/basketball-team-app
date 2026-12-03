import 'dart:io' show File;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:video_player/video_player.dart';
import '../../core/database/app_database.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../main.dart';
import '../team/team_provider.dart';
import 'video_models.dart';

/// SCR-07: 動画一覧（ローカル分析 / 200MBクラウド共有）画面
class VideosScreen extends ConsumerStatefulWidget {
  const VideosScreen({super.key});

  @override
  ConsumerState<VideosScreen> createState() => _VideosScreenState();
}

class _VideosScreenState extends ConsumerState<VideosScreen> {
  String _scopeFilter = 'all'; // 'all' | 'cloud' | 'local'
  String _tagFilter = 'すべて';
  String _searchQuery = '';
  bool _isUploading = false;

  Future<void> _openAddVideoDialog(TeamMembership team) async {
    final picker = ImagePicker();
    final XFile? picked = await picker.pickVideo(source: ImageSource.gallery);
    if (picked == null || !mounted) return;

    final bytes = await picked.readAsBytes();
    final fileSizeMb = bytes.lengthInBytes / (1024 * 1024);
    final defaultTitle = picked.name.replaceAll(RegExp(r'\.[^.]+$'), '');
    final titleCtrl = TextEditingController(text: defaultTitle);
    final selectedTags = <String>{'試合映像'};
    bool shareToCloud = team.hasCreatePermission && (team.storageUsedBytes + bytes.lengthInBytes <= kMaxTeamStorageBytes);

    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final willExceed = shareToCloud && (team.storageUsedBytes + bytes.lengthInBytes > kMaxTeamStorageBytes);
          return AlertDialog(
            title: const Text('動画の登録・共有設定'),
            content: SizedBox(
              width: 480,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLight,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.video_file, color: AppColors.primaryNavy),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${picked.name} (${fileSizeMb.toStringAsFixed(1)} MB)',
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(labelText: '動画タイトル *'),
                      onChanged: (_) => setDialogState(() {}),
                    ),
                    const SizedBox(height: 12),
                    const Text('タグ分類（複数選択可）', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: kVideoTags.map((tag) {
                        final selected = selectedTags.contains(tag);
                        return FilterChip(
                          label: Text(tag, style: const TextStyle(fontSize: 12)),
                          selected: selected,
                          onSelected: (v) {
                            setDialogState(() {
                              if (v) {
                                selectedTags.add(tag);
                              } else {
                                selectedTags.remove(tag);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('チーム全員にクラウド共有する', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      subtitle: Text(
                        team.hasCreatePermission
                            ? 'ON: チーム共有枠（残り ${((kMaxTeamStorageBytes - team.storageUsedBytes) / (1024 * 1024)).clamp(0, 200).toStringAsFixed(1)} MB）を使用\nOFF: この端末内のみで再生・分析（容量消費なし）'
                            : '※ 共有アップロードには作成権限が必要です（ローカル分析のみ利用可）',
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      value: shareToCloud,
                      onChanged: team.hasCreatePermission
                          ? (val) => setDialogState(() => shareToCloud = val)
                          : null,
                    ),
                    if (willExceed)
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text(
                          '※ クラウド容量上限（200.0 MB）を超えるため共有できません。OFFにしてローカル分析として保存してください。',
                          style: TextStyle(color: AppColors.danger, fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('キャンセル')),
              ElevatedButton(
                onPressed: (titleCtrl.text.trim().isEmpty || willExceed) ? null : () => Navigator.pop(ctx, true),
                child: Text(shareToCloud ? 'アップロードして共有' : 'ローカルに保存'),
              ),
            ],
          );
        },
      ),
    );

    if (confirmed != true) return;
    setState(() => _isUploading = true);
    try {
      await addVideoEntry(
        db: ref.read(appDatabaseProvider),
        ref: ref,
        team: team,
        pickedFile: picked,
        title: titleCtrl.text.trim(),
        tags: selectedTags.toList(),
        shareToCloud: shareToCloud,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(shareToCloud ? 'チームへ動画をクラウド共有しました' : 'ローカル分析用動画を登録しました'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('登録エラー: $e'), backgroundColor: AppColors.danger),
      );
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _openVideoPlayer(LocalVideo video) async {
    final parsed = ParsedVideoTitle.parse(video.title);
    final url = await resolvePlayableVideoUrl(video);
    if (!mounted) return;

    if (url == null || url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('動画ソースが見つかりません（別端末のローカル動画の可能性があります）'), backgroundColor: AppColors.warning),
      );
      return;
    }

    await showDialog(
      context: context,
      builder: (ctx) => _VideoAnalysisDialog(title: parsed.cleanTitle, videoUrl: url, isCloud: video.isSharedCloud),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentTeam = ref.watch(currentTeamProvider);
    if (currentTeam == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final videosAsync = ref.watch(teamVideosProvider);
    final usedMb = currentTeam.storageUsedMb;
    final ratio = (usedMb / 200.0).clamp(0.0, 1.0);
    final isNarrow = MediaQuery.of(context).size.width < 520;

    final scopeSelector = SegmentedButton<String>(
      showSelectedIcon: false,
      style: ButtonStyle(
        visualDensity: VisualDensity.compact,
        padding: WidgetStateProperty.all(const EdgeInsets.symmetric(horizontal: 8)),
      ),
      segments: const [
        ButtonSegment(value: 'all', label: Text('すべて', style: TextStyle(fontSize: 12))),
        ButtonSegment(value: 'cloud', label: Text('共有', style: TextStyle(fontSize: 12))),
        ButtonSegment(value: 'local', label: Text('ローカル', style: TextStyle(fontSize: 12))),
      ],
      selected: {_scopeFilter},
      onSelectionChanged: (s) => setState(() => _scopeFilter = s.first),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('試合・練習動画共有'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.accentOrange,
        foregroundColor: Colors.white,
        onPressed: _isUploading ? null : () => _openAddVideoDialog(currentTeam),
        icon: _isUploading
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : const Icon(Icons.video_call),
        label: Text(_isUploading ? 'アップロード中...' : '動画を追加・共有'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: Column(
              children: [
                // 1. 200MB クラウドストレージ使用量バー
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  color: AppColors.surfaceLight,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.cloud_done, size: 18, color: AppColors.primaryNavy),
                          const SizedBox(width: 6),
                          const Expanded(
                            child: Text('チームクラウド共有容量', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                          ),
                          Text(
                            '${usedMb.toStringAsFixed(1)} / 200.0 MB',
                            style: AppTheme.tabularNumber(
                              fontSize: 13,
                              color: usedMb >= 180 ? AppColors.danger : AppColors.primaryNavy,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: ratio,
                        minHeight: 7,
                        borderRadius: BorderRadius.circular(4),
                        backgroundColor: AppColors.border,
                        color: usedMb >= 180 ? AppColors.danger : AppColors.accentOrange,
                      ),
                    ],
                  ),
                ),

                // 2. 検索＆フィルタバー（スマホ縦画面では縦2段に折り返し）
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (isNarrow) ...[
                        TextField(
                          decoration: const InputDecoration(
                            hintText: '動画タイトルで検索...',
                            prefixIcon: Icon(Icons.search, size: 20),
                            isDense: true,
                          ),
                          onChanged: (v) => setState(() => _searchQuery = v.trim().toLowerCase()),
                        ),
                        const SizedBox(height: 8),
                        scopeSelector,
                      ] else
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                decoration: const InputDecoration(
                                  hintText: '動画タイトルで検索...',
                                  prefixIcon: Icon(Icons.search, size: 20),
                                  isDense: true,
                                ),
                                onChanged: (v) => setState(() => _searchQuery = v.trim().toLowerCase()),
                              ),
                            ),
                            const SizedBox(width: 10),
                            scopeSelector,
                          ],
                        ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 36,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: ['すべて', ...kVideoTags].map((tag) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(tag, style: const TextStyle(fontSize: 11.5)),
                                selected: _tagFilter == tag,
                                onSelected: (_) => setState(() => _tagFilter = tag),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),

                // 3. 動画一覧
                Expanded(
                  child: videosAsync.when(
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Text('動画一覧の読み込みに失敗しました: $e', textAlign: TextAlign.center),
                      ),
                    ),
                    data: (videos) {
                      final filtered = videos.where((v) {
                        if (_scopeFilter == 'cloud' && !v.isSharedCloud) return false;
                        if (_scopeFilter == 'local' && v.isSharedCloud) return false;
                        final parsed = ParsedVideoTitle.parse(v.title);
                        if (_tagFilter != 'すべて' && !parsed.tags.contains(_tagFilter)) return false;
                        if (_searchQuery.isNotEmpty && !parsed.cleanTitle.toLowerCase().contains(_searchQuery)) return false;
                        return true;
                      }).toList();

                      if (filtered.isEmpty) {
                        return Center(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(24, 24, 24, 96),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Icon(Icons.video_library_outlined, size: 64, color: AppColors.textMuted),
                                SizedBox(height: 12),
                                Text('該当する動画がありません', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                SizedBox(height: 6),
                                Text(
                                  '右下の「動画を追加・共有」から試合や練習の動画を取り込めます。',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final video = filtered[index];
                          final parsed = ParsedVideoTitle.parse(video.title);
                          final sizeMb = (video.fileSizeBytes / (1024 * 1024)).toStringAsFixed(1);
                          final dateStr = DateFormat('yyyy/MM/dd HH:mm').format(video.updatedAt.toLocal());

                          return Card(
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              leading: CircleAvatar(
                                backgroundColor: video.isSharedCloud ? AppColors.secondaryBlue : AppColors.primaryNavy,
                                child: Icon(video.isSharedCloud ? Icons.cloud : Icons.smartphone, color: Colors.white),
                              ),
                              title: Text(parsed.cleanTitle, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Text(
                                    '${video.isSharedCloud ? "クラウド共有" : "ローカル端末"}  |  $sizeMb MB  |  $dateStr',
                                    style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                                  ),
                                  if (parsed.tags.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 4,
                                      runSpacing: 4,
                                      children: parsed.tags
                                          .map((t) => Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: AppColors.primaryNavy.withValues(alpha: 0.1),
                                                  borderRadius: BorderRadius.circular(4),
                                                ),
                                                child: Text(t, style: const TextStyle(fontSize: 10.5, color: AppColors.primaryNavy, fontWeight: FontWeight.bold)),
                                              ))
                                          .toList(),
                                    ),
                                  ],
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: '再生・スロー分析',
                                    constraints: const BoxConstraints(),
                                    padding: const EdgeInsets.all(6),
                                    icon: const Icon(Icons.play_circle_fill, color: AppColors.accentOrange, size: 30),
                                    onPressed: () => _openVideoPlayer(video),
                                  ),
                                  if (!video.isSharedCloud || currentTeam.hasCreatePermission)
                                    IconButton(
                                      tooltip: '削除',
                                      constraints: const BoxConstraints(),
                                      padding: const EdgeInsets.all(6),
                                      icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                                      onPressed: () => deleteVideoEntry(
                                        db: ref.read(appDatabaseProvider),
                                        ref: ref,
                                        team: currentTeam,
                                        video: video,
                                      ),
                                    ),
                                ],
                              ),
                              onTap: () => _openVideoPlayer(video),
                            ),
                          );
                        },
                      );
                    },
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

class _VideoAnalysisDialog extends StatefulWidget {
  final String title;
  final String videoUrl;
  final bool isCloud;

  const _VideoAnalysisDialog({
    required this.title,
    required this.videoUrl,
    required this.isCloud,
  });

  @override
  State<_VideoAnalysisDialog> createState() => _VideoAnalysisDialogState();
}

class _VideoAnalysisDialogState extends State<_VideoAnalysisDialog> {
  late VideoPlayerController _controller;
  bool _initialized = false;
  String? _errorMsg;
  double _playbackSpeed = 1.0;

  @override
  void initState() {
    super.initState();
    _initPlayer();
  }

  Future<void> _initPlayer() async {
    try {
      if (kIsWeb || widget.isCloud || widget.videoUrl.startsWith('http') || widget.videoUrl.startsWith('blob:')) {
        _controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl));
      } else {
        _controller = VideoPlayerController.file(File(widget.videoUrl));
      }
      await _controller.initialize();
      _controller.addListener(() {
        if (mounted) setState(() {});
      });
      if (mounted) {
        setState(() => _initialized = true);
        _controller.play();
      }
    } catch (e) {
      if (mounted) setState(() => _errorMsg = '動画の再生準備に失敗しました: $e');
    }
  }

  @override
  void dispose() {
    if (_initialized) _controller.dispose();
    super.dispose();
  }

  String _fmtDuration(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      content: SizedBox(
        width: 680,
        child: SingleChildScrollView(
          child: _errorMsg != null
              ? Padding(padding: const EdgeInsets.all(20), child: Text(_errorMsg!, style: const TextStyle(color: AppColors.danger)))
              : !_initialized
                  ? const SizedBox(height: 220, child: Center(child: CircularProgressIndicator()))
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ConstrainedBox(
                          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.45),
                          child: AspectRatio(
                            aspectRatio: _controller.value.aspectRatio == 0 ? 16 / 9 : _controller.value.aspectRatio,
                            child: Container(
                              color: Colors.black,
                              child: VideoPlayer(_controller),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        VideoProgressIndicator(_controller, allowScrubbing: true),
                        const SizedBox(height: 8),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: Icon(_controller.value.isPlaying ? Icons.pause : Icons.play_arrow),
                                  onPressed: () {
                                    setState(() {
                                      _controller.value.isPlaying ? _controller.pause() : _controller.play();
                                    });
                                  },
                                ),
                                Text(
                                  '${_fmtDuration(_controller.value.position)} / ${_fmtDuration(_controller.value.duration)}',
                                  style: AppTheme.tabularNumber(fontSize: 12),
                                ),
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text('再生速度: ', style: TextStyle(fontSize: 12)),
                                DropdownButton<double>(
                                  value: _playbackSpeed,
                                  isDense: true,
                                  items: const [
                                    DropdownMenuItem(value: 0.25, child: Text('0.25x (超スロー)', style: TextStyle(fontSize: 12))),
                                    DropdownMenuItem(value: 0.5, child: Text('0.5x (スロー)', style: TextStyle(fontSize: 12))),
                                    DropdownMenuItem(value: 0.75, child: Text('0.75x', style: TextStyle(fontSize: 12))),
                                    DropdownMenuItem(value: 1.0, child: Text('1.0x (標準)', style: TextStyle(fontSize: 12))),
                                    DropdownMenuItem(value: 1.5, child: Text('1.5x', style: TextStyle(fontSize: 12))),
                                  ],
                                  onChanged: (v) {
                                    if (v != null) {
                                      setState(() => _playbackSpeed = v);
                                      _controller.setPlaybackSpeed(v);
                                    }
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('閉じる')),
      ],
    );
  }
}
