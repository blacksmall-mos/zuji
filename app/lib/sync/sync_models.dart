import '../models/models.dart';

/// 云同步快照 —— 与未来服务端交互的 wire format。
///
/// 目前用本地 JSON 文件模拟服务端（见 sync_backend.dart 的 LocalSyncBackend），
/// 将来换成 HTTP 实现同一个 SyncBackend 接口即可，无需改 UI / 状态层。
class SyncSnapshot {
  const SyncSnapshot({
    required this.deviceId,
    required this.exportedAt,
    required this.stamps,
    required this.memories,
    required this.coverColorId,
    required this.coverImagePath,
    required this.coverUpdatedAtMs,
  });

  /// 最后写入该快照的设备 ID。
  final String deviceId;

  /// 导出时间（epoch 毫秒）。
  final int exportedAt;

  final List<Stamp> stamps;
  final List<Memory> memories;

  /// 封面颜色 id + 封面图片路径 + 封面最后修改时间。
  final String coverColorId;
  final String? coverImagePath;
  final int coverUpdatedAtMs;

  /// 服务端还没有任何数据时的基线快照。
  factory SyncSnapshot.empty() => const SyncSnapshot(
        deviceId: '',
        exportedAt: 0,
        stamps: [],
        memories: [],
        coverColorId: '',
        coverImagePath: null,
        coverUpdatedAtMs: 0,
      );

  Map<String, dynamic> toJson() => {
        'deviceId': deviceId,
        'exportedAt': exportedAt,
        'stamps': stamps.map((e) => e.toJson()).toList(),
        'memories': memories.map((e) => e.toJson()).toList(),
        'coverColorId': coverColorId,
        'coverImagePath': coverImagePath,
        'coverUpdatedAtMs': coverUpdatedAtMs,
      };

  factory SyncSnapshot.fromJson(Map<String, dynamic> j) => SyncSnapshot(
        deviceId: (j['deviceId'] as String?) ?? '',
        exportedAt: (j['exportedAt'] as num?)?.toInt() ?? 0,
        stamps: ((j['stamps'] as List?) ?? const [])
            .cast<Map<String, dynamic>>()
            .map(Stamp.fromJson)
            .toList(),
        memories: ((j['memories'] as List?) ?? const [])
            .cast<Map<String, dynamic>>()
            .map(Memory.fromJson)
            .toList(),
        coverColorId: (j['coverColorId'] as String?) ?? '',
        coverImagePath: j['coverImagePath'] as String?,
        coverUpdatedAtMs: (j['coverUpdatedAtMs'] as num?)?.toInt() ?? 0,
      );

  /// last-write-wins 合并：同 id 取 updatedAtMs 更大的，封面同理。
  static SyncSnapshot merge(SyncSnapshot a, SyncSnapshot b) {
    final coverOwner = a.coverUpdatedAtMs >= b.coverUpdatedAtMs ? a : b;
    return SyncSnapshot(
      deviceId: a.deviceId,
      exportedAt: DateTime.now().millisecondsSinceEpoch,
      stamps: _mergeStamps(a.stamps, b.stamps),
      memories: _mergeMemories(a.memories, b.memories),
      coverColorId: coverOwner.coverColorId,
      coverImagePath: coverOwner.coverImagePath,
      coverUpdatedAtMs: coverOwner.coverUpdatedAtMs,
    );
  }

  static List<Stamp> _mergeStamps(List<Stamp> a, List<Stamp> b) {
    final map = <String, Stamp>{};
    for (final s in [...a, ...b]) {
      final cur = map[s.id];
      if (cur == null || s.updatedAtMs > cur.updatedAtMs) map[s.id] = s;
    }
    return map.values.toList()
      ..sort((x, y) => y.updatedAtMs.compareTo(x.updatedAtMs));
  }

  static List<Memory> _mergeMemories(List<Memory> a, List<Memory> b) {
    final map = <String, Memory>{};
    for (final m in [...a, ...b]) {
      final cur = map[m.id];
      if (cur == null || m.updatedAtMs > cur.updatedAtMs) map[m.id] = m;
    }
    return map.values.toList()
      ..sort((x, y) => y.updatedAtMs.compareTo(x.updatedAtMs));
  }
}

/// 一次同步的结果（用于 UI 提示）。
class SyncReport {
  const SyncReport({
    required this.stampCount,
    required this.memoryCount,
    required this.pulledStamps,
    required this.pulledMemories,
  });

  final int stampCount;
  final int memoryCount;

  /// 本次从服务端新拉到的章数 / 明信片数。
  final int pulledStamps;
  final int pulledMemories;

  bool get hasChanges => pulledStamps > 0 || pulledMemories > 0;
}
