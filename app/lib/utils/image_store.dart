import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../models/models.dart';
import 'video_privacy.dart';

/// 软提醒阈值：形式上无上限，超过后弹一次确认仍可继续。
const int kSoftMediaCount = 30;
const int kSoftVideoCount = 5;
const int kSoftTotalBytes = 200 * 1024 * 1024; // 200 MB
const int kSoftSingleVideoBytes = 100 * 1024 * 1024; // 100 MB

/// 单次相册多选建议批量（系统侧也可能有自己的上限）。
const int kAlbumBatchSuggest = 50;

String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  if (bytes < 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
}

int mediaTotalBytes(Iterable<MediaItem> items) =>
    items.fold<int>(0, (sum, e) => sum + e.byteSize);

String mediaCountLabel(Iterable<MediaItem> items) {
  var images = 0;
  var videos = 0;
  for (final m in items) {
    if (m.isVideo) {
      videos++;
    } else {
      images++;
    }
  }
  if (images == 0 && videos == 0) return '暂无媒体';
  final parts = <String>[];
  if (images > 0) parts.add('$images 张照片');
  if (videos > 0) parts.add('$videos 段视频');
  return parts.join(' · ');
}

/// 评估加入 [incoming] 后是否需要软提醒。返回 null 表示无需提醒。
String? softLimitMessage({
  required List<MediaItem> current,
  required List<MediaItem> incoming,
}) {
  if (incoming.isEmpty) return null;
  final next = [...current, ...incoming];
  final reasons = <String>[];

  if (current.length < kSoftMediaCount && next.length >= kSoftMediaCount) {
    reasons.add('媒体将达到 ${next.length} 条（建议一次别塞太多）');
  }
  final curVideos = current.where((m) => m.isVideo).length;
  final nextVideos = next.where((m) => m.isVideo).length;
  if (curVideos < kSoftVideoCount && nextVideos >= kSoftVideoCount) {
    reasons.add('视频将达到 $nextVideos 段（较占空间）');
  }
  final curBytes = mediaTotalBytes(current);
  final nextBytes = mediaTotalBytes(next);
  if (curBytes < kSoftTotalBytes && nextBytes >= kSoftTotalBytes) {
    reasons.add('合计约 ${formatBytes(nextBytes)}（可能占较多手机空间）');
  }
  for (final m in incoming) {
    if (m.isVideo && m.byteSize >= kSoftSingleVideoBytes) {
      reasons.add('有视频约 ${formatBytes(m.byteSize)}，保存会较慢');
      break;
    }
  }
  if (reasons.isEmpty) return null;
  return '${reasons.join('；')}。仍可继续添加。';
}

/// 从相机或相册选一张图，拷贝到应用文档目录（封面等单图场景）。
Future<String?> pickAndStoreImage(ImageSource source) async {
  final item = await pickAndStoreMedia(
    source: source,
    kind: MediaKind.image,
  );
  return item?.path;
}

/// 相册多选照片。无硬上限；[suggestLimit] 仅作单次批量建议。
Future<List<MediaItem>> pickAndStoreImages({
  int suggestLimit = kAlbumBatchSuggest,
}) async {
  final picker = ImagePicker();
  final picked = await picker.pickMultiImage(
    maxWidth: 1600,
    imageQuality: 85,
    limit: suggestLimit > 0 ? suggestLimit : null,
  );
  if (picked.isEmpty) return const [];
  final out = <MediaItem>[];
  var i = 0;
  for (final file in picked) {
    out.add(await _storeXFile(file, kind: MediaKind.image, suffix: '_$i'));
    i++;
  }
  return out;
}

/// 选一段视频（相册或相机）。
/// 照片经 image_picker 重编码后不再带 EXIF/定位。
/// 视频会去掉 MP4/MOV 里的定位盒子；解析不了的文件保持原样。
Future<MediaItem?> pickAndStoreVideo(ImageSource source) async {
  return pickAndStoreMedia(source: source, kind: MediaKind.video);
}

/// 选一张照片或一段视频。
Future<MediaItem?> pickAndStoreMedia({
  required ImageSource source,
  required MediaKind kind,
}) async {
  final picker = ImagePicker();
  final XFile? picked;
  if (kind == MediaKind.video) {
    picked = await picker.pickVideo(
      source: source,
      maxDuration: const Duration(minutes: 10),
    );
  } else {
    picked = await picker.pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 85,
    );
  }
  if (picked == null) return null;
  return _storeXFile(picked, kind: kind);
}

Future<MediaItem> _storeXFile(
  XFile picked, {
  required MediaKind kind,
  String suffix = '',
}) async {
  final dir = await getApplicationDocumentsDirectory();
  final src = picked.path;
  final dot = src.lastIndexOf('.');
  final fallback = kind == MediaKind.video ? '.mp4' : '.jpg';
  final ext = dot >= 0 ? src.substring(dot) : fallback;
  final name = 'media_${DateTime.now().microsecondsSinceEpoch}$suffix$ext';
  final dest = File('${dir.path}${Platform.pathSeparator}$name');
  await File(src).copy(dest.path);
  if (kind == MediaKind.video) {
    await _stripVideoLocation(dest);
  }
  final size = await dest.length();
  String? thumbPath;
  if (kind == MediaKind.video) {
    thumbPath = await _makeVideoThumb(dest.path, dir.path);
  }
  return MediaItem(
    path: dest.path,
    kind: kind,
    byteSize: size,
    thumbPath: thumbPath,
  );
}

Future<void> _stripVideoLocation(File dest) async {
  final lower = dest.path.toLowerCase();
  if (!lower.endsWith('.mp4') &&
      !lower.endsWith('.mov') &&
      !lower.endsWith('.m4v')) {
    return;
  }
  try {
    final original = await dest.readAsBytes();
    final stripped = stripMp4Location(original);
    if (stripped == null || identical(stripped, original)) return;
    await dest.writeAsBytes(stripped, flush: true);
  } catch (_) {}
}

/// 生成视频封面帧（失败返回 null，界面回退到播放图标）。
/// 用原生 MethodChannel（MediaMetadataRetriever）实现，避免引入未维护的第三方插件。
Future<String?> _makeVideoThumb(String videoPath, String dirPath) async {
  try {
    return await _thumbChannel.invokeMethod<String>('thumbnail', {
      'path': videoPath,
      'outDir': dirPath,
    });
  } catch (_) {
    return null;
  }
}

const MethodChannel _thumbChannel = MethodChannel('zuji/video_thumb');
