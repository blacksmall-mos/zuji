import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../state/app_state.dart';

/// 整本备份：把印章/明信片/封面/个人资料/心愿/清单 + 照片视频打成 .zuji 包。
class BackupService {
  BackupService(this.state);

  final AppState state;

  /// 导出备份 → 返回保存到的路径（用户取消返回 null）。
  Future<String?> exportBackup() async {
    final bundle = state.exportBundle();
    final mediaMap = <String, String>{}; // 原绝对路径 → 包内名

    // 收集所有媒体文件（明信片 media + 封面图 + 头像）。
    final paths = <String>{};
    void collect(String? p) {
      if (p != null && p.isNotEmpty) paths.add(p);
    }

    for (final m in (bundle['memories'] as List? ?? const [])) {
      final media = (m as Map)['media'] as List? ?? const [];
      for (final mm in media) {
        collect((mm as Map)['path'] as String?);
        collect((mm)['thumb'] as String?);
      }
    }
    collect(bundle['coverImagePath'] as String?);
    collect(bundle['coverEmblemPath'] as String?);
    collect(bundle['avatarPath'] as String?);
    for (final s in (bundle['stamps'] as List? ?? const [])) {
      collect((s as Map)['customMarkPath'] as String?);
    }
    for (final r in (bundle['receipts'] as List? ?? const [])) {
      collect((r as Map)['imagePath'] as String?);
    }

    final tmpDir = await getTemporaryDirectory();
    final tmpZip =
        '${tmpDir.path}/zuji-export-${DateTime.now().microsecondsSinceEpoch}.zuji';
    final encoder = ZipFileEncoder();
    encoder.create(tmpZip, level: ZipFileEncoder.store);
    var closed = false;
    var i = 0;
    try {
      for (final p in paths) {
        final f = File(p);
        if (!f.existsSync()) continue;
        final name = 'media/$i${_ext(p)}';
        mediaMap[p] = name;
        await encoder.addFile(f, name);
        i++;
      }

      // 改写 bundle 里的媒体路径为包内名。
      final data = _rewritePaths(bundle, mediaMap);
      final manifest = utf8.encode(
        jsonEncode({
          'app': 'zuji',
          'version': 1,
          'exportedAt': DateTime.now().millisecondsSinceEpoch,
          'data': data,
        }),
      );
      encoder.addArchiveFile(
        ArchiveFile('manifest.json', manifest.length, manifest),
      );
      await encoder.close();
      closed = true;

      // 交给系统文件选择器保存（需要字节；临时 zip 落盘避免整包常驻内存编码）。
      final bytes = await File(tmpZip).readAsBytes();
      final uri = await FilePicker.saveFile(
        fileName: 'zuji-backup-${_ts()}.zuji',
        bytes: bytes,
        mimeType: 'application/zip',
      );
      return uri?.toString();
    } catch (_) {
      if (!closed) {
        try {
          await encoder.close();
        } catch (_) {}
      }
      rethrow;
    } finally {
      try {
        final f = File(tmpZip);
        if (f.existsSync()) await f.delete();
      } catch (_) {}
    }
  }

  /// 导入备份 → 成功 true（用户取消返回 false）。
  Future<bool> importBackup() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['zuji'],
    );
    if (files.isEmpty) return false;
    final picked = files.first;
    final path = picked.path;
    final input = (path != null && path.isNotEmpty)
        ? InputFileStream(path)
        : null;
    final Archive archive;
    try {
      archive = input != null
          ? ZipDecoder().decodeStream(input)
          : ZipDecoder().decodeBytes(await picked.readAsBytes());

      final manifestFile = archive.findFile('manifest.json');
      if (manifestFile == null) return false;
      final manifest =
          jsonDecode(utf8.decode(manifestFile.content as List<int>)) as Map;
      final data = (manifest['data'] as Map).cast<String, dynamic>();

      // 把包内媒体文件写到本机文档目录，并改写路径。
      final dir = await getApplicationDocumentsDirectory();
      final mediaDir = Directory('${dir.path}/restored');
      if (!mediaDir.existsSync()) mediaDir.createSync(recursive: true);
      final restoredMap = <String, String>{}; // 包内名 → 本机绝对路径
      for (final f in archive.files) {
        if (f.isFile && f.name.startsWith('media/')) {
          final out = File('${mediaDir.path}/${f.name.split('/').last}');
          final content = f.content;
          await out.writeAsBytes(content);
          restoredMap[f.name] = out.path;
        }
      }
      final data2 = _rewritePaths(data, restoredMap);

      await state.importBundle(data2);
      return true;
    } finally {
      await input?.close();
    }
  }

  String _ext(String p) {
    final dot = p.lastIndexOf('.');
    if (dot < 0) return '';
    final e = p.substring(dot).toLowerCase();
    return (e.length > 8 || !e.contains('.')) ? '' : e;
  }

  String _ts() {
    final n = DateTime.now();
    final two = (int v) => v.toString().padLeft(2, '0');
    return '${n.year}${two(n.month)}${two(n.day)}-${two(n.hour)}${two(n.minute)}';
  }

  Map<String, dynamic> _rewritePaths(
    Map<String, dynamic> bundle,
    Map<String, String> map,
  ) {
    final b = jsonDecode(jsonEncode(bundle)) as Map<String, dynamic>;
    final memories = (b['memories'] as List?) ?? const [];
    for (final m in memories) {
      final media = ((m as Map)['media'] as List?) ?? const [];
      for (final mm in media) {
        final path = (mm as Map)['path'] as String?;
        if (path != null && map.containsKey(path)) mm['path'] = map[path];
        final thumb = mm['thumb'] as String?;
        if (thumb != null && map.containsKey(thumb)) mm['thumb'] = map[thumb];
      }
    }
    final stamps = (b['stamps'] as List?) ?? const [];
    for (final s in stamps) {
      final cmp = (s as Map)['customMarkPath'] as String?;
      if (cmp != null && map.containsKey(cmp)) {
        s['customMarkPath'] = map[cmp];
      }
    }
    final cover = b['coverImagePath'] as String?;
    if (cover != null && map.containsKey(cover))
      b['coverImagePath'] = map[cover];
    final emblem = b['coverEmblemPath'] as String?;
    if (emblem != null && map.containsKey(emblem)) {
      b['coverEmblemPath'] = map[emblem];
    }
    final avatar = b['avatarPath'] as String?;
    if (avatar != null && map.containsKey(avatar))
      b['avatarPath'] = map[avatar];
    final receipts = (b['receipts'] as List?) ?? const [];
    for (final r in receipts) {
      final img = (r as Map)['imagePath'] as String?;
      if (img != null && map.containsKey(img)) r['imagePath'] = map[img];
    }
    return b;
  }
}
