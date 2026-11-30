import 'dart:typed_data';
import 'package:drift/drift.dart' as drift;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../core/database/app_database.dart';
import '../../main.dart';
import '../team/team_provider.dart';

const int kMaxTeamStorageBytes = 200 * 1024 * 1024; // 200MB
const String kVideoBucketName = 'team-videos';

const List<String> kVideoTags = [
  '試合映像',
  '練習メニュー',
  'セットプレー',
  'ディフェンス',
  'シュートフォーム',
  'スカウティング',
];

/// Webセッション中のローカル選択動画のインメモリURL保持用
final Map<String, String> webSessionVideoUrls = {};

class ParsedVideoTitle {
  final String cleanTitle;
  final List<String> tags;

  const ParsedVideoTitle({required this.cleanTitle, required this.tags});

  factory ParsedVideoTitle.parse(String rawTitle) {
    final match = RegExp(r'^\[([^\]]+)\]\s*(.*)$').firstMatch(rawTitle.trim());
    if (match == null) {
      return ParsedVideoTitle(cleanTitle: rawTitle, tags: const []);
    }
    final tagList = match.group(1)!.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    return ParsedVideoTitle(cleanTitle: match.group(2)!.trim(), tags: tagList);
  }

  static String encode(String title, List<String> tags) {
    final clean = title.trim();
    if (tags.isEmpty) return clean;
    return '[${tags.join(',')}] $clean';
  }
}

final teamVideosProvider = StreamProvider<List<LocalVideo>>((ref) {
  final team = ref.watch(currentTeamProvider);
  if (team == null) return Stream.value([]);

  final db = ref.watch(appDatabaseProvider);
  syncCloudVideosWithSupabase(db, team.teamId);

  return (db.select(db.localVideos)
        ..where((t) => t.teamId.equals(team.teamId) & t.isDeleted.equals(false))
        ..orderBy([(t) => drift.OrderingTerm.desc(t.updatedAt)]))
      .watch();
});

Future<void> syncCloudVideosWithSupabase(AppDatabase db, String teamId) async {
  final client = Supabase.instance.client;
  if (client.auth.currentUser == null) return;

  try {
    final remoteList = await client
        .from('videos')
        .select()
        .eq('team_id', teamId)
        .eq('is_deleted', false);

    final remoteIds = <String>{};
    for (final row in (remoteList as List)) {
      final id = row['id'] as String;
      remoteIds.add(id);
      final remoteUpdated = DateTime.parse(row['updated_at'] as String).toUtc();
      final local = await (db.select(db.localVideos)..where((t) => t.id.equals(id))).getSingleOrNull();

      if (local == null || remoteUpdated.isAfter(local.updatedAt.toUtc())) {
        await db.into(db.localVideos).insertOnConflictUpdate(
              LocalVideosCompanion.insert(
                id: id,
                teamId: teamId,
                uploaderId: row['uploader_id'] as String,
                title: row['title'] as String,
                localFilePath: drift.Value(local?.localFilePath),
                storagePath: drift.Value(row['storage_path'] as String?),
                fileSizeBytes: drift.Value((row['file_size_bytes'] as num?)?.toInt() ?? 0),
                durationSec: drift.Value((row['duration_sec'] as num?)?.toInt() ?? 0),
                isSharedCloud: const drift.Value(true),
                isDeleted: const drift.Value(false),
                updatedAt: remoteUpdated,
              ),
            );
      }
    }
  } catch (_) {}
}

Future<void> addVideoEntry({
  required AppDatabase db,
  required WidgetRef ref,
  required TeamMembership team,
  required XFile pickedFile,
  required String title,
  required List<String> tags,
  required bool shareToCloud,
}) async {
  final client = Supabase.instance.client;
  final userId = client.auth.currentUser!.id;
  final id = const Uuid().v4();
  final now = DateTime.now().toUtc();
  final encodedTitle = ParsedVideoTitle.encode(title, tags);

  final Uint8List bytes = await pickedFile.readAsBytes();
  final int fileSize = bytes.lengthInBytes;

  if (shareToCloud) {
    if (team.storageUsedBytes + fileSize > kMaxTeamStorageBytes) {
      throw Exception(
        'チームのクラウド共有容量上限（200.0 MB）を超過します（残り ${(kMaxTeamStorageBytes - team.storageUsedBytes) / (1024 * 1024)} MB）。不要な共有動画を削除するか「ローカル分析」として保存してください。',
      );
    }

    final ext = pickedFile.name.contains('.') ? pickedFile.name.split('.').last.toLowerCase() : 'mp4';
    final storagePath = '${team.teamId}/$id.$ext';

    await client.storage.from(kVideoBucketName).uploadBinary(
          storagePath,
          bytes,
          fileOptions: FileOptions(contentType: 'video/$ext', upsert: true),
        );

    await client.from('videos').insert({
      'id': id,
      'team_id': team.teamId,
      'uploader_id': userId,
      'title': encodedTitle,
      'storage_path': storagePath,
      'file_size_bytes': fileSize,
      'duration_sec': 0,
      'is_deleted': false,
      'updated_at': now.toIso8601String(),
    });

    final nextStorage = team.storageUsedBytes + fileSize;
    await client.from('teams').update({'storage_used_bytes': nextStorage}).eq('id', team.teamId);

    await db.into(db.localVideos).insertOnConflictUpdate(
          LocalVideosCompanion.insert(
            id: id,
            teamId: team.teamId,
            uploaderId: userId,
            title: encodedTitle,
            localFilePath: drift.Value(pickedFile.path),
            storagePath: drift.Value(storagePath),
            fileSizeBytes: drift.Value(fileSize),
            durationSec: const drift.Value(0),
            isSharedCloud: const drift.Value(true),
            isDeleted: const drift.Value(false),
            updatedAt: now,
          ),
        );

    ref.invalidate(userTeamsProvider);
  } else {
    if (kIsWeb) {
      webSessionVideoUrls[id] = pickedFile.path;
    }
    await db.into(db.localVideos).insertOnConflictUpdate(
          LocalVideosCompanion.insert(
            id: id,
            teamId: team.teamId,
            uploaderId: userId,
            title: encodedTitle,
            localFilePath: drift.Value(pickedFile.path),
            storagePath: const drift.Value(null),
            fileSizeBytes: drift.Value(fileSize),
            durationSec: const drift.Value(0),
            isSharedCloud: const drift.Value(false),
            isDeleted: const drift.Value(false),
            updatedAt: now,
          ),
        );
  }
}

Future<void> deleteVideoEntry({
  required AppDatabase db,
  required WidgetRef ref,
  required TeamMembership team,
  required LocalVideo video,
}) async {
  final client = Supabase.instance.client;
  final now = DateTime.now().toUtc();

  if (video.isSharedCloud) {
    try {
      if (video.storagePath != null && video.storagePath!.isNotEmpty) {
        await client.storage.from(kVideoBucketName).remove([video.storagePath!]);
      }
      await client
          .from('videos')
          .update({'is_deleted': true, 'updated_at': now.toIso8601String()})
          .eq('id', video.id);

      final nextBytes = (team.storageUsedBytes - video.fileSizeBytes).clamp(0, kMaxTeamStorageBytes);
      await client.from('teams').update({'storage_used_bytes': nextBytes}).eq('id', team.teamId);
      ref.invalidate(userTeamsProvider);
    } catch (_) {}
  }

  webSessionVideoUrls.remove(video.id);
  await (db.update(db.localVideos)..where((t) => t.id.equals(video.id))).write(
    LocalVideosCompanion(
      isDeleted: const drift.Value(true),
      updatedAt: drift.Value(now),
    ),
  );
}

Future<String?> resolvePlayableVideoUrl(LocalVideo video) async {
  if (video.isSharedCloud && video.storagePath != null && video.storagePath!.isNotEmpty) {
    try {
      final signed = await Supabase.instance.client.storage
          .from(kVideoBucketName)
          .createSignedUrl(video.storagePath!, 3600);
      return signed;
    } catch (_) {
      return Supabase.instance.client.storage.from(kVideoBucketName).getPublicUrl(video.storagePath!);
    }
  }
  if (kIsWeb) {
    return webSessionVideoUrls[video.id] ?? video.localFilePath;
  }
  return video.localFilePath;
}
