import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'sync_models.dart';

/// 云同步后端接口：真实服务端只需用 HTTP 实现 pull / push。
abstract class SyncBackend {
  /// 拉取服务端快照；服务端还没有数据时返回 null。
  Future<SyncSnapshot?> pull();

  /// 上传快照覆盖服务端数据。
  Future<void> push(SyncSnapshot snapshot);
}

/// 本地 JSON 文件模拟服务端（先跑通同步逻辑，之后换成 HTTP 实现）。
///
/// 服务端数据存在 `getApplicationDocumentsDirectory()/sync_server.json`，
/// 与 App 本地持久化（shared_preferences）分开，模拟「另一台设备 / 云端」。
class LocalSyncBackend implements SyncBackend {
  LocalSyncBackend();

  Future<File> _serverFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/sync_server.json');
  }

  @override
  Future<SyncSnapshot?> pull() async {
    final file = await _serverFile();
    if (!await file.exists()) return null;
    try {
      final j = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      return SyncSnapshot.fromJson(j);
    } catch (_) {
      return null; // 服务端数据损坏时视为空，走本地数据。
    }
  }

  @override
  Future<void> push(SyncSnapshot snapshot) async {
    final file = await _serverFile();
    await file.parent.create(recursive: true);
    await file.writeAsString(jsonEncode(snapshot.toJson()));
  }
}
