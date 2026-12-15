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
    this.deletedAt = const {},
    this.wishlist = const [],
    this.collections = const [],
    this.receipts = const [],
    this.profileName = '旅行者',
    this.profileSignature = '',
    this.avatarPath,
    this.profileUpdatedAtMs = 0,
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

  /// 墓碑表：被删除条目的 id → 删除时间（epoch 毫秒）。
  /// 合并时用它压过旧数据，避免「删掉的东西被另一台设备复活」。
  final Map<String, int> deletedAt;

  /// 心愿单（含本地行程规划）、主题清单、票据。
  final List<WishItem> wishlist;
  final List<ThemeCollection> collections;
  final List<Receipt> receipts;

  /// 个人资料（昵称/个签/头像，LWW 用 updatedAtMs）。
  final String profileName;
  final String profileSignature;
  final String? avatarPath;
  final int profileUpdatedAtMs;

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
        'deleted': deletedAt,
        'wishlist': wishlist.map((e) => e.toJson()).toList(),
        'collections': collections.map((e) => e.toJson()).toList(),
        'receipts': receipts.map((e) => e.toJson()).toList(),
        'profileName': profileName,
        'profileSignature': profileSignature,
        'avatarPath': avatarPath,
        'profileUpdatedAtMs': profileUpdatedAtMs,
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
        deletedAt: _parseDeleted(j['deleted']),
        wishlist: ((j['wishlist'] as List?) ?? const [])
            .whereType<Map>()
            .map((e) => WishItem.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        collections: ((j['collections'] as List?) ?? const [])
            .whereType<Map>()
            .map((e) => ThemeCollection.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        receipts: ((j['receipts'] as List?) ?? const [])
            .whereType<Map>()
            .map((e) => Receipt.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        profileName: (j['profileName'] as String?) ?? '旅行者',
        profileSignature: (j['profileSignature'] as String?) ?? '',
        avatarPath: j['avatarPath'] as String?,
        profileUpdatedAtMs: (j['profileUpdatedAtMs'] as num?)?.toInt() ?? 0,
      );

  static Map<String, int> _parseDeleted(Object? raw) {
    if (raw is! Map) return const {};
    final out = <String, int>{};
    raw.forEach((k, v) {
      final ts = (v as num?)?.toInt() ?? 0;
      if (ts > 0) out[k.toString()] = ts;
    });
    return out;
  }

  /// last-write-wins 合并：同 id 取 updatedAtMs 更大的，封面/资料同理；
  /// 墓碑时间 >= 条目修改时间时删除该条目（删除也遵循 LWW）。
  static SyncSnapshot merge(SyncSnapshot a, SyncSnapshot b) {
    final coverOwner = a.coverUpdatedAtMs >= b.coverUpdatedAtMs ? a : b;
    final profileOwner =
        a.profileUpdatedAtMs >= b.profileUpdatedAtMs ? a : b;
    final deleted = _mergeDeleted(a.deletedAt, b.deletedAt);
    return SyncSnapshot(
      deviceId: a.deviceId,
      exportedAt: DateTime.now().millisecondsSinceEpoch,
      stamps: _purgeStamps(_mergeStamps(a.stamps, b.stamps), deleted),
      memories: _purgeMemories(_mergeMemories(a.memories, b.memories), deleted),
      coverColorId: coverOwner.coverColorId,
      coverImagePath: coverOwner.coverImagePath,
      coverUpdatedAtMs: coverOwner.coverUpdatedAtMs,
      deletedAt: deleted,
      wishlist: _purgeWishes(_mergeWishes(a.wishlist, b.wishlist), deleted),
      collections: _purgeCollections(
        _mergeCollections(a.collections, b.collections),
        deleted,
      ),
      receipts: _purgeReceipts(_mergeReceipts(a.receipts, b.receipts), deleted),
      profileName: profileOwner.profileName,
      profileSignature: profileOwner.profileSignature,
      avatarPath: profileOwner.avatarPath,
      profileUpdatedAtMs: profileOwner.profileUpdatedAtMs,
    );
  }

  static Map<String, int> _mergeDeleted(
    Map<String, int> a,
    Map<String, int> b,
  ) {
    final out = <String, int>{...a};
    b.forEach((id, ts) {
      final cur = out[id];
      if (cur == null || ts > cur) out[id] = ts;
    });
    return out;
  }

  static List<Stamp> _purgeStamps(
    List<Stamp> items,
    Map<String, int> deleted,
  ) {
    return items
        .where((s) {
          final ts = deleted[s.id];
          return ts == null || s.updatedAtMs > ts;
        })
        .toList();
  }

  static List<Memory> _purgeMemories(
    List<Memory> items,
    Map<String, int> deleted,
  ) {
    return items
        .where((m) {
          final ts = deleted[m.id];
          return ts == null || m.updatedAtMs > ts;
        })
        .toList();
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

  static List<WishItem> _mergeWishes(List<WishItem> a, List<WishItem> b) {
    final map = <String, WishItem>{};
    for (final w in [...a, ...b]) {
      final cur = map[w.id];
      if (cur == null || w.updatedAtMs > cur.updatedAtMs) map[w.id] = w;
    }
    return map.values.toList()
      ..sort((x, y) => y.updatedAtMs.compareTo(x.updatedAtMs));
  }

  static List<WishItem> _purgeWishes(
    List<WishItem> items,
    Map<String, int> deleted,
  ) =>
      items.where((w) {
        final ts = deleted[w.id];
        return ts == null || w.updatedAtMs > ts;
      }).toList();

  static List<ThemeCollection> _mergeCollections(
    List<ThemeCollection> a,
    List<ThemeCollection> b,
  ) {
    final map = <String, ThemeCollection>{};
    for (final c in [...a, ...b]) {
      final cur = map[c.id];
      if (cur == null || c.updatedAtMs > cur.updatedAtMs) map[c.id] = c;
    }
    return map.values.toList()
      ..sort((x, y) => y.updatedAtMs.compareTo(x.updatedAtMs));
  }

  static List<ThemeCollection> _purgeCollections(
    List<ThemeCollection> items,
    Map<String, int> deleted,
  ) =>
      items.where((c) {
        final ts = deleted[c.id];
        return ts == null || c.updatedAtMs > ts;
      }).toList();

  static List<Receipt> _mergeReceipts(List<Receipt> a, List<Receipt> b) {
    final map = <String, Receipt>{};
    for (final r in [...a, ...b]) {
      final cur = map[r.id];
      if (cur == null || r.updatedAtMs > cur.updatedAtMs) map[r.id] = r;
    }
    return map.values.toList()
      ..sort((x, y) => y.updatedAtMs.compareTo(x.updatedAtMs));
  }

  static List<Receipt> _purgeReceipts(
    List<Receipt> items,
    Map<String, int> deleted,
  ) =>
      items.where((r) {
        final ts = deleted[r.id];
        return ts == null || r.updatedAtMs > ts;
      }).toList();
}

/// 一次同步的结果（用于 UI 提示）。
class SyncReport {
  const SyncReport({
    required this.stampCount,
    required this.memoryCount,
    required this.pulledStamps,
    required this.pulledMemories,
    this.pulledDeleted = 0,
    this.pulledWishlist = 0,
    this.pulledCollections = 0,
    this.pulledReceipts = 0,
    this.profilePulled = false,
  });

  final int stampCount;
  final int memoryCount;

  /// 本次从服务端新拉到的章数 / 明信片数。
  final int pulledStamps;
  final int pulledMemories;

  /// 本次根据云端墓碑被删除的本地条目数。
  final int pulledDeleted;

  /// 本次新增的心愿单 / 清单 / 票据数量。
  final int pulledWishlist;
  final int pulledCollections;
  final int pulledReceipts;

  /// 昵称/个签/头像是否从云端更新。
  final bool profilePulled;

  bool get hasChanges =>
      pulledStamps > 0 ||
      pulledMemories > 0 ||
      pulledDeleted > 0 ||
      pulledWishlist > 0 ||
      pulledCollections > 0 ||
      pulledReceipts > 0 ||
      profilePulled;
}
