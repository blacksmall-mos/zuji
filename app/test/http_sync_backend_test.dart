import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:zuji/models/models.dart';
import 'package:zuji/sync/http_sync_backend.dart';
import 'package:zuji/sync/sync_models.dart';

void main() {
  test('HttpSyncBackend 与本地服务端 push/pull 往返', () async {
    const base = 'http://127.0.0.1:8080';

    // 探活：本地服务端没起就跳过（避免无服务环境跑挂全量测试）。
    var up = false;
    try {
      final r = await http
          .get(Uri.parse('$base/health'))
          .timeout(const Duration(seconds: 2));
      up = r.statusCode == 200;
    } catch (_) {
      up = false;
    }
    if (!up) {
      markTestSkipped('本地服务端未启动，跳过 HTTP 往返测试');
      return;
    }

    final backend = HttpSyncBackend(baseUrl: base);
    final snapshot = SyncSnapshot(
      deviceId: 'test-device',
      exportedAt: 123,
      stamps: [
        Stamp(
          id: 's1',
          updatedAtMs: 100,
          city: '杭州',
          year: 2026,
          month: 5,
          mark: StampMark.water,
        ),
      ],
      memories: [],
      coverColorId: 'green',
      coverImagePath: null,
      coverUpdatedAtMs: 456,
    );

    await backend.push(snapshot);
    final pulled = await backend.pull();

    expect(pulled, isNotNull);
    expect(pulled!.stamps.single.id, 's1');
    expect(pulled.coverColorId, 'green');
    expect(pulled.coverUpdatedAtMs, 456);
  });
}
