import 'dart:convert';

import 'package:http/http.dart' as http;

import 'sync_backend.dart';
import 'sync_models.dart';

/// 真实云端后端：通过 HTTP 读写服务端快照（GET/POST /sync）。
class HttpSyncBackend implements SyncBackend {
  HttpSyncBackend({required this.baseUrl});

  /// 形如 http://1.2.3.4:8080（可带尾部 /）。
  final String baseUrl;

  Uri get _syncUri {
    final b = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    return Uri.parse('$b/sync');
  }

  @override
  Future<SyncSnapshot?> pull() async {
    final resp = await http.get(_syncUri).timeout(const Duration(seconds: 12));
    if (resp.statusCode != 200) return null;
    final body = resp.body.trim();
    if (body.isEmpty || body == 'null') return null;
    try {
      return SyncSnapshot.fromJson(jsonDecode(body) as Map<String, dynamic>);
    } catch (_) {
      return null; // 服务端数据损坏时视为空，走本地数据。
    }
  }

  @override
  Future<void> push(SyncSnapshot snapshot) async {
    final resp = await http
        .post(
          _syncUri,
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode(snapshot.toJson()),
        )
        .timeout(const Duration(seconds: 12));
    if (resp.statusCode != 200) {
      throw Exception('同步失败：服务器返回 ${resp.statusCode}');
    }
  }
}
