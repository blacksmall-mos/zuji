import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/models.dart';
import 'sync_models.dart';

/// 单张图片上限，避免一张原图把同步包撑爆。
const int kSyncImageMaxBytes = 1500 * 1024;

/// 一次同步里图片字节合计上限（不含 base64 膨胀）。
const int kSyncImageTotalBytes = 6 * 1024 * 1024;

const _videoExt = ['.mp4', '.mov', '.m4v', '.webm', '.3gp', '.mkv', '.avi'];

bool syncableImagePath(String path) {
  final lower = path.toLowerCase();
  return path.isNotEmpty && !_videoExt.any(lower.endsWith);
}

/// 头像、封面、票据、明信片照片和视频封面，按这个顺序收集。
List<String> imagePathsForSync(SyncSnapshot snapshot) {
  final out = <String>[];
  void add(String? path) {
    if (path == null || !syncableImagePath(path) || out.contains(path)) return;
    out.add(path);
  }

  add(snapshot.avatarPath);
  add(snapshot.coverImagePath);
  add(snapshot.coverEmblemPath);
  for (final receipt in snapshot.receipts) {
    add(receipt.imagePath);
  }
  for (final memory in snapshot.memories) {
    for (final item in memory.media) {
      if (item.isImage) add(item.path);
      add(item.thumbPath);
    }
  }
  for (final stamp in snapshot.stamps) {
    add(stamp.customMarkPath);
  }
  return out;
}

/// 把本机还在的图片读进快照。视频文件不进同步包。
Future<SyncSnapshot> attachLocalMedia(
  SyncSnapshot snapshot, {
  int maxFileBytes = kSyncImageMaxBytes,
  int maxTotalBytes = kSyncImageTotalBytes,
}) async {
  final files = Map<String, String>.of(snapshot.mediaFiles);
  var total = 0;
  for (final path in imagePathsForSync(snapshot)) {
    if (files.containsKey(path)) continue;
    final file = File(path);
    if (!file.existsSync()) continue;
    final length = await file.length();
    if (length <= 0 ||
        length > maxFileBytes ||
        total + length > maxTotalBytes) {
      continue;
    }
    files[path] = base64Encode(await file.readAsBytes());
    total += length;
  }
  if (files.length == snapshot.mediaFiles.length) return snapshot;
  return snapshot.copyWith(mediaFiles: files);
}

/// 把快照里的图片写到本机，并把记录中的路径改成本机路径。
Future<SyncSnapshot> materializeMedia(
  SyncSnapshot snapshot, {
  Directory? root,
}) async {
  if (snapshot.mediaFiles.isEmpty) return snapshot;
  final base = root ?? await getApplicationDocumentsDirectory();
  final dir = Directory('${base.path}${Platform.pathSeparator}synced');
  if (!dir.existsSync()) dir.createSync(recursive: true);
  final map = <String, String>{};
  for (final entry in snapshot.mediaFiles.entries) {
    final current = File(entry.key);
    if (current.existsSync()) {
      map[entry.key] = entry.key;
      continue;
    }
    final name = _safeName(entry.key);
    final dest = File('${dir.path}${Platform.pathSeparator}$name');
    if (!dest.existsSync()) {
      try {
        await dest.writeAsBytes(base64Decode(entry.value), flush: true);
      } catch (_) {
        continue;
      }
    }
    map[entry.key] = dest.path;
  }
  return _rewritePaths(snapshot, map).copyWith(mediaFiles: const {});
}

String _safeName(String path) {
  final slash = path.replaceAll('\\', '/');
  final base = slash.split('/').last;
  final dot = base.lastIndexOf('.');
  final ext = dot >= 0 && base.length - dot <= 8 ? base.substring(dot) : '.jpg';
  final hash = path.hashCode.toUnsigned(32).toRadixString(16);
  return '$hash$ext';
}

SyncSnapshot _rewritePaths(SyncSnapshot snapshot, Map<String, String> map) {
  String rewrite(String path) => map[path] ?? path;
  String? rewriteOpt(String? path) => path == null ? null : (map[path] ?? path);

  return snapshot.copyWith(
    stamps: [
      for (final s in snapshot.stamps)
        s.copyWith(customMarkPath: rewriteOpt(s.customMarkPath)),
    ],
    memories: [
      for (final m in snapshot.memories)
        m.copyWith(
          media: [
            for (final item in m.media)
              MediaItem(
                path: rewrite(item.path),
                kind: item.kind,
                byteSize: item.byteSize,
                thumbPath: rewriteOpt(item.thumbPath),
              ),
          ],
        ),
    ],
    receipts: [
      for (final r in snapshot.receipts)
        r.copyWith(imagePath: rewrite(r.imagePath)),
    ],
    coverImagePath: rewriteOpt(snapshot.coverImagePath),
    coverEmblemPath: rewriteOpt(snapshot.coverEmblemPath),
    avatarPath: rewriteOpt(snapshot.avatarPath),
    mediaFiles: const {},
  );
}
