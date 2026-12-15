import 'dart:convert';

import 'package:http/http.dart' as http;

import 'sync_backend.dart';
import 'sync_models.dart';

/// 真实云端后端：通过 HTTP 读写服务端快照（GET/POST /sync）。
class HttpSyncBackend implements SyncBackend {
  HttpSyncBackend({required this.baseUrl, this.token = ''});

  /// 形如 http://1.2.3.4:9095（可带尾部 /）。
  final String baseUrl;

  /// 同步口令（与服务器 SYNC_TOKEN 一致；为空则不带鉴权头）。
  final String token;

  Map<String, String> _headers({bool json = false}) => {
        if (json) 'Content-Type': 'application/json',
        if (token.trim().isNotEmpty) 'x-sync-token': token.trim(),
      };

  Uri get _syncUri {
    final b = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    return Uri.parse('$b/sync');
  }

  @override
  Future<SyncSnapshot?> pull() async {
    final resp = await http
        .get(_syncUri, headers: _headers())
        .timeout(const Duration(seconds: 12));
    if (resp.statusCode == 401) {
      throw Exception('鉴权失败：同步口令不正确');
    }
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
          headers: _headers(json: true),
          body: jsonEncode(snapshot.toJson()),
        )
        .timeout(const Duration(seconds: 12));
    if (resp.statusCode == 401) {
      throw Exception('鉴权失败：同步口令不正确');
    }
    if (resp.statusCode != 200) {
      throw Exception('同步失败：服务器返回 ${resp.statusCode}');
    }
  }
}
