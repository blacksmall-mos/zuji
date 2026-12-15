import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/seed.dart';
import '../models/models.dart';
import '../sync/sync_models.dart';
import '../utils/image_store.dart';

/// 全局可变状态：封面颜色 + 印章 + 明信片。
///
/// 数据用 shared_preferences（JSON）持久化，重启不丢；云同步见 [SyncService]。
class AppState extends ChangeNotifier {
  AppState() {
    _coverColor = Seed.coverColors.first;
    _stamps = List.of(Seed.stamps);
    _memories = List.of(Seed.memories);
    _wishlist = List.of(Seed.wishlist);
    _collections = List.of(Seed.themeCollections);
  }

  static const _kStamps = 'zuji.stamps';
  static const _kMemories = 'zuji.memories';
  static const _kCoverColor = 'zuji.coverColor';
  static const _kCoverImage = 'zuji.coverImage';
  static const _kCoverEmblem = 'zuji.coverEmblem';
  static const _kCoverUpdatedAt = 'zuji.coverUpdatedAt';
  static const _kLastSyncAt = 'zuji.lastSyncAt';
  static const _kDeviceId = 'zuji.deviceId';
  static const _kDrafts = 'zuji.drafts';
  static const _kWishlist = 'zuji.wishlist';
  static const _kCollections = 'zuji.collections';
  static const _kName = 'zuji.name';
  static const _kSignature = 'zuji.signature';
  static const _kAvatar = 'zuji.avatar';
  static const _kProfileUpdatedAt = 'zuji.profileUpdatedAt';
  static const _kServerUrl = 'zuji.serverUrl';
  static const _kServerToken = 'zuji.serverToken';
  static const _kDeleted = 'zuji.deleted';
  static const _kReceipts = 'zuji.receipts';
  static const _kTrips = 'zuji.trips';

  late CoverColor _coverColor;
  late List<Stamp> _stamps;
  late List<Memory> _memories;
  late List<WishItem> _wishlist;
  late List<ThemeCollection> _collections;
  List<Receipt> _receipts = <Receipt>[];
  List<TripInfo> _trips = <TripInfo>[];
  String _name = '旅行者';
  String _signature = '';
  String? _avatarPath;
  int _profileUpdatedAtMs = 0;
  String _serverUrl = '';
  String _serverToken = '';
  String? _coverImagePath;
  String? _coverEmblemPath;
  int _coverUpdatedAtMs = 0;
  int? _lastSyncAtMs;
  String _deviceId = '';

  /// 墓碑表：被删除条目的 id → 删除时间（epoch 毫秒），防止同步后复活。
  final Map<String, int> _deleted = <String, int>{};

  CoverColor get coverColor => _coverColor;
  List<Stamp> get stamps => List.unmodifiable(_stamps);
  List<Memory> get memories => List.unmodifiable(_memories);
  List<WishItem> get wishlist => List.unmodifiable(_wishlist);
  List<ThemeCollection> get collections => List.unmodifiable(_collections);
  List<Receipt> get receipts => List.unmodifiable(_receipts);
  List<TripInfo> get trips => List.unmodifiable(_trips);

  /// 某一段旅程的补充信息（出发/返程/备注）。
  TripInfo? tripInfo(String name) {
    final n = name.trim();
    for (final t in _trips) {
      if (t.name == n) return t;
    }
    return null;
  }

  /// 所有出现过的旅程名（去重，保持先出现的顺序）。
  List<String> get tripNames {
    final out = <String>[];
    void add(String name) {
      final n = name.trim();
      if (n.isNotEmpty && !out.contains(n)) out.add(n);
    }

    for (final m in _memories) {
      add(m.trip.trim().isEmpty ? _cityOf(m) : m.trip);
    }
    for (final s in _stamps) {
      add(s.trip.trim().isEmpty ? s.city : s.trip);
    }
    for (final r in _receipts) {
      add(r.trip);
    }
    for (final t in _trips) {
      add(t.name);
    }
    return out;
  }

  /// 某趟旅程的票据合计（只统计填了金额的票据）。
  double tripSpent(String name) {
    final n = name.trim();
    var sum = 0.0;
    for (final r in _receipts) {
      if (r.trip.trim() == n && r.amount != null) {
        sum += r.amount!;
      }
    }
    return sum;
  }

  /// 保存/更新一段旅程的补充信息（按 name 覆盖）。
  Future<void> saveTripInfo(TripInfo info) async {
    final name = info.name.trim();
    if (name.isEmpty) return;
    final next = TripInfo(
      name: name,
      startDate: info.startDate.trim(),
      endDate: info.endDate.trim(),
      note: info.note.trim(),
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    final idx = _trips.indexWhere((t) => t.name == name);
    if (idx >= 0) {
      _trips = [for (final t in _trips) t.name == name ? next : t];
    } else {
      _trips = [next, ..._trips];
    }
    notifyListeners();
    await _persistTrips();
  }

  /// 用户昵称。
  String get name => _name;

  /// 个性签名。
  String get signature => _signature;

  /// 自定义头像路径（无则用默认「足」字头像）。
  String? get avatarPath => _avatarPath;

  /// 个人资料最后修改时间（云同步 LWW 用）。
  int get profileUpdatedAtMs => _profileUpdatedAtMs;

  /// 云同步服务器地址（如 http://1.2.3.4:9095，空则未配置）。
  String get serverUrl => _serverUrl;

  /// 云同步口令（服务端配置了 SYNC_TOKEN 时用于鉴权）。
  String get serverToken => _serverToken;

  /// 已删除条目的墓碑（同步用）。
  Map<String, int> get deletedAt => Map.unmodifiable(_deleted);

  /// 已打卡的城市集合（心愿单「去过」标记用）。
  Set<String> get visitedCities => _stamps.map((s) => s.city).toSet();

  /// 自定义封面图路径（无则用纯色封面）。
  String? get coverImagePath => _coverImagePath;

  /// 自定义集章册图标路径（无则用品牌邮戳 Logo）。
  String? get coverEmblemPath => _coverEmblemPath;

  /// 上次成功同步时间（epoch 毫秒；null = 从未同步）。
  int? get lastSyncAtMs => _lastSyncAtMs;

  /// 本设备稳定 ID（云同步去重用）。
  String get deviceId => _deviceId;

  /// 已集城市数（= 章数）。
  int get cityCount => _stamps.length;

  /// 已点亮省份（按盖章时间倒序去重）。
  List<String> get provinces {
    final seen = <String>[];
    for (final s in _stamps.reversed) {
      final name = Seed.provinceFor(s.city);
      if (!seen.contains(name)) seen.add(name);
    }
    return seen;
  }

  int get provinceCount => provinces.length;

  /// 「沿海线」主题徽章是否已点亮（集满 coastalAt 城）。
  bool get coastal => cityCount >= Seed.coastalAt;

  /// 某枚徽章当前进度（把当前数据换算成 0..target 的进度值）。
  int badgeProgress(TravelBadge b) {
    switch (b.id) {
      case 'first':
        return cityCount.clamp(0, 1).toInt();
      case 'coastal':
        return cityCount.clamp(0, b.target).toInt();
      case 'six_provinces':
        return provinceCount.clamp(0, b.target).toInt();
      case 'four_marks':
        return const [
          StampMark.mountain,
          StampMark.water,
          StampMark.city,
          StampMark.sea,
        ].where((m) => _stamps.any((s) => s.mark == m)).length;
      case 'foodie':
        return _stamps.any((s) => s.mark == StampMark.food) ? 1 : 0;
      case 'snow':
        return _stamps.any((s) => s.mark == StampMark.snow) ? 1 : 0;
      case 'town':
        return _stamps.any((s) => s.mark == StampMark.town) ? 1 : 0;
      case 'five_peaks':
        return _stamps
            .where((s) => s.mark == StampMark.mountain)
            .map((s) => s.city)
            .toSet()
            .length
            .clamp(0, b.target)
            .toInt();
      case 'streak':
        return longestStreakDays.clamp(0, b.target).toInt();
      case 'year_traveler':
        final year = DateTime.now().year;
        return _stamps
            .where((s) => s.year == year)
            .map((s) => s.city)
            .toSet()
            .length
            .clamp(0, b.target)
            .toInt();
    }
    return 0;
  }

  bool badgeUnlocked(TravelBadge b) => badgeProgress(b) >= b.target;

  /// 已点亮的徽章列表。
  List<TravelBadge> get unlockedBadges =>
      Seed.badges.where(badgeUnlocked).toList();

  int get badgeCount => unlockedBadges.length;

  int get badgeTotal => Seed.badges.length;

  int get coastalLeft => (Seed.coastalAt - cityCount).clamp(0, Seed.coastalAt);

  /// 连续盖章的最长天数（按日期去重，从早到晚算连续自然日）。
  int get longestStreakDays => longestStreak(_stamps);

  /// 计算一组印章里最长的连续自然日天数。
  static int longestStreak(Iterable<Stamp> stamps) {
    final days = <int>{};
    for (final s in stamps) {
      final d = DateTime.utc(s.year, s.month, s.day);
      days.add(d.millisecondsSinceEpoch ~/ Duration.millisecondsPerDay);
    }
    if (days.isEmpty) return 0;
    final sorted = days.toList()..sort();
    var best = 1;
    var cur = 1;
    for (var i = 1; i < sorted.length; i++) {
      if (sorted[i] == sorted[i - 1] + 1) {
        cur++;
        if (cur > best) best = cur;
      } else {
        cur = 1;
      }
    }
    return best;
  }

  String get coastalHint => coastal
      ? '「${Seed.coastalTitle}」徽章已收入护照'
      : '再集 $coastalLeft 城，解锁「${Seed.coastalTitle}」主题徽章';

  double get progress => (cityCount / Seed.goalCities).clamp(0.0, 1.0);

  /// 明信片标题里的旧地名换成新地名（「杭州 · 西湖」→「苏州 · 西湖」）。
  static String retitleMemory(String title, String oldCity, String newCity) {
    if (oldCity == newCity || oldCity.isEmpty) return title;
    final prefix = '$oldCity · ';
    if (title.startsWith(prefix)) {
      return '$newCity · ${title.substring(prefix.length)}';
    }
    if (title.trim() == oldCity) return newCity;
    return title;
  }

  /// 把「2026 年 5 月」换成新的年月，其余说明保留。
  static String rewriteMemoryMeta(String meta, int year, int month) {
    final next = '$year 年 $month 月';
    final replaced = meta.replaceFirst(
      RegExp(r'\d{4}\s*年\s*\d{1,2}\s*月'),
      next,
    );
    return replaced == meta && !meta.contains('年') ? next : replaced;
  }

  /// 同一城市第几次盖章。列表须保持新→旧，最新的一枚次数最大。
  static int visitOrdinal(List<Stamp> stamps, Stamp stamp) {
    final same = stamps.where((s) => s.city == stamp.city).toList();
    final index = same.indexWhere((s) => s.id == stamp.id);
    if (index < 0) return same.length + 1;
    return same.length - index;
  }

  /// 心愿标题里的地名（「大理 · 苍山」→「大理」）。
  static String wishCity(WishItem wish) {
    final idx = wish.title.indexOf(' · ');
    return idx >= 0 ? wish.title.substring(0, idx) : wish.title;
  }

  /// 下一站：优先最早有出发日、且还没盖过章的心愿。
  WishItem? get nextStop {
    WishItem? fallback;
    WishItem? planned;
    String? plannedDate;
    for (final raw in _wishlist) {
      final wish = raw.normalized();
      if (visitedCities.contains(wishCity(wish))) continue;
      fallback ??= wish;
      final anchor = wish.planStart.isNotEmpty ? wish.planStart : wish.planEnd;
      if (anchor.isNotEmpty &&
          (plannedDate == null || anchor.compareTo(plannedDate) < 0)) {
        planned = wish;
        plannedDate = anchor;
      }
    }
    return planned ?? fallback;
  }

  /// 那年今日：往年同月同日盖的章（新→旧）。
  List<Stamp> get onThisDay {
    final now = DateTime.now();
    final list =
        _stamps
            .where(
              (s) =>
                  s.year < now.year && s.month == now.month && s.day == now.day,
            )
            .toList()
          ..sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));
    return list;
  }

  /// 按年份分组的章（年份新→旧，组内保持原顺序）。
  List<MapEntry<int, List<Stamp>>> get yearGroups {
    final map = <int, List<Stamp>>{};
    for (final s in _stamps) {
      map.putIfAbsent(s.year, () => []).add(s);
    }
    final years = map.keys.toList()..sort((a, b) => b.compareTo(a));
    return [for (final y in years) MapEntry(y, map[y]!)];
  }

  /// 按「这一趟」分组的明信片（最新一趟在前，组内保持原顺序）。
  List<MapEntry<String, List<Memory>>> get tripGroups {
    final order = <String>[];
    final map = <String, List<Memory>>{};
    for (final m in _memories) {
      final key = m.trip.trim().isEmpty ? _cityOf(m) : m.trip.trim();
      if (!map.containsKey(key)) {
        order.add(key);
        map[key] = [];
      }
      map[key]!.add(m);
    }
    return [for (final k in order) MapEntry(k, map[k]!)];
  }

  /// 从明信片标题取城市（"杭州 · xxx" → "杭州"）。
  String _cityOf(Memory m) {
    final idx = m.title.indexOf(' · ');
    return idx >= 0 ? m.title.substring(0, idx) : m.title;
  }

  /// 从本地存储恢复持久化数据；首次启动无数据（或数据损坏）时保留种子数据。
  Future<void> restore() async {
    final sp = await SharedPreferences.getInstance();
    try {
      _deviceId = sp.getString(_kDeviceId) ?? genSyncId();
      if (sp.getString(_kDeviceId) == null) {
        await sp.setString(_kDeviceId, _deviceId);
      }

      final stampsRaw = sp.getString(_kStamps);
      if (stampsRaw != null) {
        _stamps = (jsonDecode(stampsRaw) as List)
            .cast<Map<String, dynamic>>()
            .map(Stamp.fromJson)
            .toList();
      }

      final memoriesRaw = sp.getString(_kMemories);
      if (memoriesRaw != null) {
        _memories = (jsonDecode(memoriesRaw) as List)
            .cast<Map<String, dynamic>>()
            .map(Memory.fromJson)
            .toList();
      }

      final wishRaw = sp.getString(_kWishlist);
      if (wishRaw != null) {
        _wishlist = (jsonDecode(wishRaw) as List)
            .cast<Map<String, dynamic>>()
            .map(WishItem.fromJson)
            .toList();
      }

      final colRaw = sp.getString(_kCollections);
      if (colRaw != null) {
        _collections = (jsonDecode(colRaw) as List)
            .cast<Map<String, dynamic>>()
            .map(ThemeCollection.fromJson)
            .toList();
      }

      final receiptsRaw = sp.getString(_kReceipts);
      if (receiptsRaw != null) {
        _receipts = (jsonDecode(receiptsRaw) as List)
            .cast<Map<String, dynamic>>()
            .map(Receipt.fromJson)
            .toList();
      }

      final tripsRaw = sp.getString(_kTrips);
      if (tripsRaw != null) {
        _trips = (jsonDecode(tripsRaw) as List)
            .whereType<Map>()
            .map((e) => TripInfo.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }

      _name = sp.getString(_kName) ?? '旅行者';
      _signature = sp.getString(_kSignature) ?? '';
      _avatarPath = sp.getString(_kAvatar);
      _profileUpdatedAtMs = sp.getInt(_kProfileUpdatedAt) ?? 0;
      _serverUrl = sp.getString(_kServerUrl) ?? '';
      _serverToken = sp.getString(_kServerToken) ?? '';

      final deletedRaw = sp.getString(_kDeleted);
      if (deletedRaw != null) {
        final map = jsonDecode(deletedRaw);
        if (map is Map) {
          _deleted
            ..clear()
            ..addAll(
              map.map(
                (k, v) => MapEntry(k.toString(), (v as num?)?.toInt() ?? 0),
              ),
            );
        }
      }

      final coverId = sp.getString(_kCoverColor);
      if (coverId != null) {
        _coverColor = Seed.coverColors.firstWhere(
          (c) => c.id == coverId,
          orElse: () => Seed.coverColors.first,
        );
      }

      _coverImagePath = sp.getString(_kCoverImage);
      _coverEmblemPath = sp.getString(_kCoverEmblem);
      _coverUpdatedAtMs = sp.getInt(_kCoverUpdatedAt) ?? 0;
      _lastSyncAtMs = sp.getInt(_kLastSyncAt);
      await _migrateCheckinLinks();
    } catch (_) {
      // 数据损坏时回退到构造函数里的种子数据，不影响启动。
    }
    notifyListeners();
  }

  Future<void> setCoverColor(CoverColor color) async {
    if (color.id == _coverColor.id && _coverImagePath == null) return;
    _coverColor = color;
    _coverImagePath = null; // 选纯色时清除自定义封面图
    _coverUpdatedAtMs = DateTime.now().millisecondsSinceEpoch;
    notifyListeners();
    final sp = await SharedPreferences.getInstance();
    await Future.wait([
      sp.setString(_kCoverColor, color.id),
      sp.remove(_kCoverImage),
      sp.setInt(_kCoverUpdatedAt, _coverUpdatedAtMs),
    ]);
    await cleanupOrphanMedia();
  }

  Future<void> setCoverImage(String? path) async {
    if (path == _coverImagePath) return;
    _coverImagePath = path;
    _coverUpdatedAtMs = DateTime.now().millisecondsSinceEpoch;
    notifyListeners();
    final sp = await SharedPreferences.getInstance();
    await Future.wait([
      if (path == null)
        sp.remove(_kCoverImage)
      else
        sp.setString(_kCoverImage, path),
      sp.setInt(_kCoverUpdatedAt, _coverUpdatedAtMs),
    ]);
    await cleanupOrphanMedia();
  }

  /// 设置/清除集章册封面图标（null = 恢复品牌邮戳默认图标）。
  Future<void> setCoverEmblem(String? path) async {
    if (path == _coverEmblemPath) return;
    _coverEmblemPath = path;
    _coverUpdatedAtMs = DateTime.now().millisecondsSinceEpoch;
    notifyListeners();
    final sp = await SharedPreferences.getInstance();
    await Future.wait([
      if (path == null)
        sp.remove(_kCoverEmblem)
      else
        sp.setString(_kCoverEmblem, path),
      sp.setInt(_kCoverUpdatedAt, _coverUpdatedAtMs),
    ]);
    await cleanupOrphanMedia();
  }

  /// 打卡：新增一枚印章 + 一张明信片，插到最前，并持久化。
  Future<void> addCheckin({
    required String city,
    required StampMark mark,
    required String note,
    List<MediaItem> media = const [],
    double? lat,
    double? lng,
    String trip = '',
    String? customMarkPath,
    int? customColor,
  }) async {
    final now = DateTime.now();
    final rot = -12 + (now.microsecondsSinceEpoch % 2400) / 100;
    final items = media.where((e) => e.path.isNotEmpty).toList();
    final mediaLabel = mediaCountLabel(items);
    final checkinId = genSyncId();
    final tripName = trip.trim().isEmpty ? city : trip.trim();
    _stamps = [
      Stamp(
        id: genSyncId(),
        updatedAtMs: now.millisecondsSinceEpoch,
        city: city,
        year: now.year,
        month: now.month,
        day: now.day,
        mark: mark,
        rot: rot,
        note: note,
        lat: lat,
        lng: lng,
        trip: tripName,
        checkinId: checkinId,
        customMarkPath: customMarkPath,
        customColor: customColor,
      ),
      ..._stamps,
    ];
    _memories = [
      Memory(
        id: genSyncId(),
        updatedAtMs: now.millisecondsSinceEpoch,
        title: '$city · 刚刚到过',
        tag: '新鲜打卡',
        meta: '${now.year} 年 ${now.month} 月 · $mediaLabel',
        note: note,
        icon: MemoryIcon.values[now.millisecondsSinceEpoch % 3],
        media: items,
        trip: tripName,
        checkinId: checkinId,
      ),
      ..._memories,
    ];
    notifyListeners();
    final sp = await SharedPreferences.getInstance();
    await Future.wait([
      sp.setString(
        _kStamps,
        jsonEncode(_stamps.map((e) => e.toJson()).toList()),
      ),
      sp.setString(
        _kMemories,
        jsonEncode(_memories.map((e) => e.toJson()).toList()),
      ),
    ]);
  }

  /// 判断一组印章与明信片是否来自同一次打卡（优先 checkinId；
  /// 旧数据无 checkinId 时按同城 + 同更新时间/年月兜底）。
  bool _isLinked(Stamp s, Memory m) {
    if (s.checkinId.isNotEmpty && m.checkinId.isNotEmpty) {
      return s.checkinId == m.checkinId;
    }
    if (_cityOf(m).trim() != s.city.trim()) return false;
    if (m.updatedAtMs == s.updatedAtMs) return true;
    final match = RegExp(r'(\d{4})\s*年\s*(\d{1,2})\s*月').firstMatch(m.meta);
    if (match == null) return false;
    return int.tryParse(match.group(1)!) == s.year &&
        int.tryParse(match.group(2)!) == s.month;
  }

  List<Memory> _linkedMemoriesFor(Stamp s) =>
      _memories.where((m) => _isLinked(s, m)).toList();

  List<Stamp> _linkedStampsFor(Memory m) =>
      _stamps.where((s) => _isLinked(s, m)).toList();

  /// 给旧数据补 checkinId：城市 + 时间/年月相同的章与明信片配成一对。
  Future<void> _migrateCheckinLinks() async {
    final memories = [..._memories];
    var changed = false;
    final now = DateTime.now().millisecondsSinceEpoch;
    for (var i = 0; i < _stamps.length; i++) {
      final s = _stamps[i];
      if (s.checkinId.isNotEmpty) continue;
      final idx = memories.indexWhere(
        (m) => m.checkinId.isEmpty && _isLinked(s, m),
      );
      if (idx < 0) continue;
      final cid = 'legacy-${s.id}';
      _stamps[i] = s.copyWith(checkinId: cid, updatedAtMs: now);
      memories[idx] = memories[idx].copyWith(checkinId: cid, updatedAtMs: now);
      changed = true;
    }
    if (!changed) return;
    _memories = memories;
    await _persistStamps();
    await _persistMemories();
  }

  /// 更新一枚印章（按 id 覆盖，改城市/备注/这一趟）。
  Future<void> updateStamp(Stamp updated) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final idx = _stamps.indexWhere((s) => s.id == updated.id);
    if (idx < 0) return;
    final old = _stamps[idx];
    final city = updated.city.trim().isEmpty ? old.city : updated.city;
    final tripName = updated.trip.trim().isEmpty ? city : updated.trip.trim();
    final year = updated.year;
    final month = updated.month.clamp(1, 12);
    final day = updated.day.clamp(1, 31);
    final cityChanged = city != old.city;
    final dateChanged =
        year != old.year || month != old.month || day != old.day;
    final linked = _linkedMemoriesFor(old).map((m) => m.id).toSet();
    _stamps = [
      for (final s in _stamps)
        s.id == updated.id
            ? s.copyWith(
                updatedAtMs: now,
                city: city,
                year: year,
                month: month,
                day: day,
                note: updated.note,
                trip: tripName,
              )
            : s,
    ];
    if (linked.isNotEmpty) {
      _memories = [
        for (final m in _memories)
          linked.contains(m.id)
              ? m.copyWith(
                  updatedAtMs: now,
                  trip: tripName,
                  title: cityChanged
                      ? retitleMemory(m.title, old.city, city)
                      : m.title,
                  meta: dateChanged
                      ? rewriteMemoryMeta(m.meta, year, month)
                      : m.meta,
                )
              : m,
      ];
    }
    notifyListeners();
    await _persistStamps();
    if (linked.isNotEmpty) await _persistMemories();
    await cleanupOrphanMedia();
  }

  /// 删除一枚印章（整条删掉：连同同一次打卡的明信片）。
  Future<void> deleteStamp(String id) async {
    final idx = _stamps.indexWhere((s) => s.id == id);
    if (idx < 0) return;
    final stamp = _stamps[idx];
    final linked = _linkedMemoriesFor(stamp).map((m) => m.id).toSet();
    final removedIds = <String>{id};
    removedIds.addAll(linked);
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final rid in removedIds) {
      _deleted[rid] = now;
    }
    _stamps = _stamps.where((s) => s.id != id).toList();
    _memories = _memories.where((m) => !linked.contains(m.id)).toList();
    notifyListeners();
    final sp = await SharedPreferences.getInstance();
    await Future.wait([
      sp.setString(
        _kStamps,
        jsonEncode(_stamps.map((e) => e.toJson()).toList()),
      ),
      sp.setString(
        _kMemories,
        jsonEncode(_memories.map((e) => e.toJson()).toList()),
      ),
      sp.setString(_kDeleted, jsonEncode(_deleted)),
    ]);
    await cleanupOrphanMedia();
  }

  /// 更新一张明信片（按 id 覆盖，改标题/备注/媒体/这一趟）。
  Future<void> updateMemory(Memory updated) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final idx = _memories.indexWhere((m) => m.id == updated.id);
    if (idx < 0) return;
    final old = _memories[idx];
    final linked = _linkedStampsFor(old).toList();
    final fallbackCity = (linked.isNotEmpty ? linked.first.city : _cityOf(old))
        .trim();
    final tripName = updated.trip.trim().isEmpty
        ? fallbackCity
        : updated.trip.trim();
    _memories = [
      for (final m in _memories)
        m.id == updated.id
            ? m.copyWith(
                updatedAtMs: now,
                title: updated.title,
                note: updated.note,
                media: updated.media,
                trip: tripName,
              )
            : m,
    ];
    if (linked.isNotEmpty) {
      final linkedIds = linked.map((s) => s.id).toSet();
      _stamps = [
        for (final s in _stamps)
          linkedIds.contains(s.id)
              ? s.copyWith(updatedAtMs: now, trip: tripName)
              : s,
      ];
    }
    notifyListeners();
    await _persistMemories();
    if (linked.isNotEmpty) await _persistStamps();
    await cleanupOrphanMedia();
  }

  /// 删除一张明信片（整条删掉：连同同一次打卡的印章）。
  Future<void> deleteMemory(String id) async {
    final idx = _memories.indexWhere((m) => m.id == id);
    if (idx < 0) return;
    final memory = _memories[idx];
    final linked = _linkedStampsFor(memory).map((s) => s.id).toSet();
    final removedIds = <String>{id};
    removedIds.addAll(linked);
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final rid in removedIds) {
      _deleted[rid] = now;
    }
    _memories = _memories.where((m) => m.id != id).toList();
    _stamps = _stamps.where((s) => !linked.contains(s.id)).toList();
    notifyListeners();
    final sp = await SharedPreferences.getInstance();
    await Future.wait([
      sp.setString(
        _kMemories,
        jsonEncode(_memories.map((e) => e.toJson()).toList()),
      ),
      sp.setString(
        _kStamps,
        jsonEncode(_stamps.map((e) => e.toJson()).toList()),
      ),
      sp.setString(_kDeleted, jsonEncode(_deleted)),
    ]);
    await cleanupOrphanMedia();
  }

  Future<void> _persistStamps() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(
      _kStamps,
      jsonEncode(_stamps.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _persistMemories() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(
      _kMemories,
      jsonEncode(_memories.map((e) => e.toJson()).toList()),
    );
  }

  /// 导出当前状态为同步快照（= 上传给服务端的 payload）。
  SyncSnapshot toSnapshot() => SyncSnapshot(
    deviceId: _deviceId,
    exportedAt: DateTime.now().millisecondsSinceEpoch,
    stamps: _stamps,
    memories: _memories,
    coverColorId: _coverColor.id,
    coverImagePath: _coverImagePath,
    coverEmblemPath: _coverEmblemPath,
    coverUpdatedAtMs: _coverUpdatedAtMs,
    deletedAt: Map.of(_deleted),
    wishlist: List.of(_wishlist),
    collections: List.of(_collections),
    receipts: List.of(_receipts),
    trips: List.of(_trips),
    profileName: _name,
    profileSignature: _signature,
    avatarPath: _avatarPath,
    profileUpdatedAtMs: _profileUpdatedAtMs,
  );

  /// 用合并后的快照覆盖本地状态并持久化。
  Future<void> applySnapshot(SyncSnapshot s) async {
    _stamps = List.of(s.stamps);
    _memories = List.of(s.memories);
    _coverColor = Seed.coverColors.firstWhere(
      (c) => c.id == s.coverColorId,
      orElse: () => Seed.coverColors.first,
    );
    _coverImagePath = s.coverImagePath;
    _coverEmblemPath = s.coverEmblemPath;
    _coverUpdatedAtMs = s.coverUpdatedAtMs;
    _wishlist = List.of(s.wishlist);
    _collections = List.of(s.collections);
    _receipts = List.of(s.receipts);
    _trips = List.of(s.trips);
    _name = s.profileName;
    _signature = s.profileSignature;
    _avatarPath = s.avatarPath;
    _profileUpdatedAtMs = s.profileUpdatedAtMs;
    _deleted
      ..clear()
      ..addAll(s.deletedAt);
    notifyListeners();
    final sp = await SharedPreferences.getInstance();
    await Future.wait([
      sp.setString(
        _kStamps,
        jsonEncode(_stamps.map((e) => e.toJson()).toList()),
      ),
      sp.setString(
        _kMemories,
        jsonEncode(_memories.map((e) => e.toJson()).toList()),
      ),
      sp.setString(_kCoverColor, _coverColor.id),
      if (_coverImagePath == null)
        sp.remove(_kCoverImage)
      else
        sp.setString(_kCoverImage, _coverImagePath!),
      if (_coverEmblemPath == null)
        sp.remove(_kCoverEmblem)
      else
        sp.setString(_kCoverEmblem, _coverEmblemPath!),
      sp.setInt(_kCoverUpdatedAt, _coverUpdatedAtMs),
      sp.setString(_kDeleted, jsonEncode(_deleted)),
      sp.setString(
        _kWishlist,
        jsonEncode(_wishlist.map((e) => e.toJson()).toList()),
      ),
      sp.setString(
        _kCollections,
        jsonEncode(_collections.map((e) => e.toJson()).toList()),
      ),
      sp.setString(
        _kReceipts,
        jsonEncode(_receipts.map((e) => e.toJson()).toList()),
      ),
      sp.setString(_kTrips, jsonEncode(_trips.map((e) => e.toJson()).toList())),
      sp.setString(_kName, _name),
      sp.setString(_kSignature, _signature),
      sp.setInt(_kProfileUpdatedAt, _profileUpdatedAtMs),
      if (_avatarPath == null)
        sp.remove(_kAvatar)
      else
        sp.setString(_kAvatar, _avatarPath!),
    ]);
    await _migrateCheckinLinks();
  }

  /// 记录一次成功同步的时间戳。
  Future<void> markSynced(int tsMs) async {
    _lastSyncAtMs = tsMs;
    notifyListeners();
    final sp = await SharedPreferences.getInstance();
    await sp.setInt(_kLastSyncAt, tsMs);
  }

  /// 整本备份：导出所有可持久化数据（媒体路径保持原样，由备份服务负责打包）。
  Map<String, dynamic> exportBundle() => {
    'stamps': _stamps.map((e) => e.toJson()).toList(),
    'memories': _memories.map((e) => e.toJson()).toList(),
    'coverColorId': _coverColor.id,
    'coverImagePath': _coverImagePath,
    'coverEmblemPath': _coverEmblemPath,
    'name': _name,
    'signature': _signature,
    'avatarPath': _avatarPath,
    'wishlist': _wishlist.map((e) => e.toJson()).toList(),
    'collections': _collections.map((e) => e.toJson()).toList(),
    'receipts': _receipts.map((e) => e.toJson()).toList(),
    'trips': _trips.map((e) => e.toJson()).toList(),
    'deleted': _deleted,
  };

  /// 整本恢复：用备份覆盖全部状态并持久化（媒体路径应已由备份服务改写到本机）。
  Future<void> importBundle(Map<String, dynamic> b) async {
    _stamps = ((b['stamps'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => Stamp.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    _memories = ((b['memories'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => Memory.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final cid = (b['coverColorId'] as String?) ?? '';
    _coverColor = Seed.coverColors.firstWhere(
      (c) => c.id == cid,
      orElse: () => Seed.coverColors.first,
    );
    _coverImagePath = b['coverImagePath'] as String?;
    _coverEmblemPath = b['coverEmblemPath'] as String?;
    _name = (b['name'] as String?) ?? '旅行者';
    _signature = (b['signature'] as String?) ?? '';
    _avatarPath = b['avatarPath'] as String?;
    _profileUpdatedAtMs = (b['profileUpdatedAtMs'] as num?)?.toInt() ?? 0;
    _wishlist = ((b['wishlist'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => WishItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    _collections = ((b['collections'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => ThemeCollection.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    _receipts = ((b['receipts'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => Receipt.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    _trips = ((b['trips'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => TripInfo.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final deletedRaw = b['deleted'];
    _deleted.clear();
    if (deletedRaw is Map) {
      deletedRaw.forEach((k, v) {
        _deleted[k.toString()] = (v as num?)?.toInt() ?? 0;
      });
    }
    await _migrateCheckinLinks();
    notifyListeners();
    final sp = await SharedPreferences.getInstance();
    await Future.wait([
      sp.setString(
        _kStamps,
        jsonEncode(_stamps.map((e) => e.toJson()).toList()),
      ),
      sp.setString(
        _kMemories,
        jsonEncode(_memories.map((e) => e.toJson()).toList()),
      ),
      sp.setString(_kCoverColor, _coverColor.id),
      sp.setString(_kName, _name),
      sp.setString(_kSignature, _signature),
      sp.setInt(_kProfileUpdatedAt, _profileUpdatedAtMs),
      sp.setString(
        _kWishlist,
        jsonEncode(_wishlist.map((e) => e.toJson()).toList()),
      ),
      sp.setString(
        _kCollections,
        jsonEncode(_collections.map((e) => e.toJson()).toList()),
      ),
      sp.setString(
        _kReceipts,
        jsonEncode(_receipts.map((e) => e.toJson()).toList()),
      ),
      sp.setString(_kTrips, jsonEncode(_trips.map((e) => e.toJson()).toList())),
      sp.setString(_kDeleted, jsonEncode(_deleted)),
    ]);
    if (_coverImagePath == null) {
      await sp.remove(_kCoverImage);
    } else {
      await sp.setString(_kCoverImage, _coverImagePath!);
    }
    if (_coverEmblemPath == null) {
      await sp.remove(_kCoverEmblem);
    } else {
      await sp.setString(_kCoverEmblem, _coverEmblemPath!);
    }
    if (_avatarPath == null) {
      await sp.remove(_kAvatar);
    } else {
      await sp.setString(_kAvatar, _avatarPath!);
    }
    await cleanupOrphanMedia();
  }

  /// 清理不再被任何数据引用的媒体文件（删除明信片、换封面/头像、改自定义章图后调用）。
  Future<void> cleanupOrphanMedia() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      if (!dir.existsSync()) return;
      final refs = await _referencedMediaPaths();
      for (final f in dir.listSync(recursive: false).whereType<File>()) {
        if (!f.uri.pathSegments.last.startsWith('media_')) continue;
        if (!refs.contains(f.path)) {
          try {
            await f.delete();
          } catch (_) {}
        }
      }
      final restored = Directory(
        '${dir.path}${Platform.pathSeparator}restored',
      );
      if (restored.existsSync()) {
        for (final f in restored.listSync(recursive: false).whereType<File>()) {
          if (!refs.contains(f.path)) {
            try {
              await f.delete();
            } catch (_) {}
          }
        }
      }
    } catch (_) {
      // 清理失败不影响主流程。
    }
  }

  Future<Set<String>> _referencedMediaPaths() async {
    final refs = <String>{};
    void add(String? p) {
      if (p != null && p.isNotEmpty) refs.add(p);
    }

    for (final m in _memories) {
      for (final item in m.media) {
        add(item.path);
        add(item.thumbPath);
      }
    }
    for (final s in _stamps) {
      add(s.customMarkPath);
    }
    for (final r in _receipts) {
      add(r.imagePath);
    }
    add(_coverImagePath);
    add(_coverEmblemPath);
    add(_avatarPath);
    try {
      final sp = await SharedPreferences.getInstance();
      for (final d in _loadDraftsRaw(sp)) {
        for (final item in d.media) {
          add(item.path);
          add(item.thumbPath);
        }
        add(d.customMarkPath);
      }
    } catch (_) {}
    return refs;
  }

  /// 保存/更新一条草稿（按 id 做 upsert；无 id 时生成新 id，插入最前）。
  /// 返回该草稿的 id，供调用方记住「正在编辑哪条」。
  Future<String> saveDraft(CheckinDraft draft) async {
    final sp = await SharedPreferences.getInstance();
    final list = _loadDraftsRaw(sp);
    final id = draft.id.isEmpty ? genSyncId() : draft.id;
    final updated = CheckinDraft(
      id: id,
      savedAtMs: draft.savedAtMs > 0
          ? draft.savedAtMs
          : DateTime.now().millisecondsSinceEpoch,
      loc: draft.loc,
      note: draft.note,
      mark: draft.mark,
      lat: draft.lat,
      lng: draft.lng,
      trip: draft.trip,
      media: draft.media,
      customMarkPath: draft.customMarkPath,
      customColor: draft.customColor,
    );
    final idx = list.indexWhere((e) => e.id == id);
    if (idx >= 0) {
      list[idx] = updated;
    } else {
      list.insert(0, updated);
    }
    await sp.setString(
      _kDrafts,
      jsonEncode(list.map((e) => e.toJson()).toList()),
    );
    await cleanupOrphanMedia();
    return id;
  }

  /// 读取全部草稿（新→旧）。
  Future<List<CheckinDraft>> loadDrafts() async {
    final sp = await SharedPreferences.getInstance();
    return _loadDraftsRaw(sp);
  }

  /// 删除一条草稿。
  Future<void> deleteDraft(String id) async {
    final sp = await SharedPreferences.getInstance();
    final list = _loadDraftsRaw(sp)..removeWhere((e) => e.id == id);
    await sp.setString(
      _kDrafts,
      jsonEncode(list.map((e) => e.toJson()).toList()),
    );
    await cleanupOrphanMedia();
  }

  List<CheckinDraft> _loadDraftsRaw(SharedPreferences sp) {
    final raw = sp.getString(_kDrafts);
    if (raw == null) return [];
    try {
      final arr = jsonDecode(raw) as List;
      return arr
          .whereType<Map>()
          .map((e) => CheckinDraft.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// 新增心愿单条目（插到最前）。
  Future<void> addWishItem(WishItem item) async {
    final w = item.id.isEmpty
        ? WishItem(
            id: genSyncId(),
            title: item.title,
            tag: item.tag,
            desc: item.desc,
            updatedAtMs: DateTime.now().millisecondsSinceEpoch,
          )
        : item;
    _wishlist = [w, ..._wishlist];
    notifyListeners();
    await _persistWishlist();
  }

  /// 删除一条心愿。
  Future<void> deleteWishItem(String id) async {
    _wishlist = _wishlist.where((e) => e.id != id).toList();
    _deleted[id] = DateTime.now().millisecondsSinceEpoch;
    notifyListeners();
    await Future.wait([_persistWishlist(), _persistDeleted()]);
  }

  /// 更新一条心愿（含本地行程规划）。
  Future<void> updateWishItem(WishItem updated) async {
    _wishlist = [
      for (final w in _wishlist)
        w.id == updated.id
            ? updated.normalized().copyWith(
                updatedAtMs: DateTime.now().millisecondsSinceEpoch,
              )
            : w,
    ];
    notifyListeners();
    await _persistWishlist();
  }

  /// 新增一张票据（插到最前）。
  Future<void> addReceipt(Receipt receipt) async {
    final r = receipt.id.isEmpty
        ? Receipt(
            id: genSyncId(),
            updatedAtMs: DateTime.now().millisecondsSinceEpoch,
            title: receipt.title,
            category: receipt.category,
            date: receipt.date,
            note: receipt.note,
            imagePath: receipt.imagePath,
            amount: receipt.amount,
            trip: receipt.trip,
          )
        : receipt;
    _receipts = [r, ..._receipts];
    notifyListeners();
    await _persistReceipts();
    await cleanupOrphanMedia();
  }

  /// 更新一张票据。
  Future<void> updateReceipt(Receipt updated) async {
    _receipts = [
      for (final r in _receipts)
        r.id == updated.id
            ? updated.copyWith(
                updatedAtMs: DateTime.now().millisecondsSinceEpoch,
              )
            : r,
    ];
    notifyListeners();
    await _persistReceipts();
    await cleanupOrphanMedia();
  }

  /// 删除一张票据。
  Future<void> deleteReceipt(String id) async {
    _receipts = _receipts.where((r) => r.id != id).toList();
    _deleted[id] = DateTime.now().millisecondsSinceEpoch;
    notifyListeners();
    await Future.wait([_persistReceipts(), _persistDeleted()]);
    await cleanupOrphanMedia();
  }

  /// 新增主题清单（插到最前）。
  Future<void> addCollection(ThemeCollection c) async {
    final col = c.id.isEmpty
        ? ThemeCollection(
            id: genSyncId(),
            title: c.title,
            desc: c.desc,
            places: c.places,
            updatedAtMs: DateTime.now().millisecondsSinceEpoch,
          )
        : c;
    _collections = [col, ..._collections];
    notifyListeners();
    await _persistCollections();
  }

  /// 删除一个主题清单。
  Future<void> deleteCollection(String id) async {
    _collections = _collections.where((e) => e.id != id).toList();
    _deleted[id] = DateTime.now().millisecondsSinceEpoch;
    notifyListeners();
    await Future.wait([_persistCollections(), _persistDeleted()]);
  }

  /// 更新昵称 + 个签。
  Future<void> updateProfile({
    required String name,
    required String signature,
  }) async {
    _name = name.trim().isEmpty ? '旅行者' : name.trim();
    _signature = signature.trim();
    _profileUpdatedAtMs = DateTime.now().millisecondsSinceEpoch;
    notifyListeners();
    final sp = await SharedPreferences.getInstance();
    await Future.wait([
      sp.setString(_kName, _name),
      sp.setString(_kSignature, _signature),
      sp.setInt(_kProfileUpdatedAt, _profileUpdatedAtMs),
    ]);
  }

  /// 更新头像（传 null 恢复默认）。
  Future<void> setAvatar(String? path) async {
    _avatarPath = path;
    _profileUpdatedAtMs = DateTime.now().millisecondsSinceEpoch;
    notifyListeners();
    final sp = await SharedPreferences.getInstance();
    await Future.wait([
      if (path == null) sp.remove(_kAvatar) else sp.setString(_kAvatar, path),
      sp.setInt(_kProfileUpdatedAt, _profileUpdatedAtMs),
    ]);
    await cleanupOrphanMedia();
  }

  /// 更新云同步服务器地址（空则清除）。
  Future<void> setServerUrl(String url) async {
    _serverUrl = url.trim();
    notifyListeners();
    final sp = await SharedPreferences.getInstance();
    if (_serverUrl.isEmpty) {
      await sp.remove(_kServerUrl);
    } else {
      await sp.setString(_kServerUrl, _serverUrl);
    }
  }

  /// 更新云同步口令（空则清除）。
  Future<void> setServerToken(String token) async {
    _serverToken = token.trim();
    notifyListeners();
    final sp = await SharedPreferences.getInstance();
    if (_serverToken.isEmpty) {
      await sp.remove(_kServerToken);
    } else {
      await sp.setString(_kServerToken, _serverToken);
    }
  }

  Future<void> _persistWishlist() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(
      _kWishlist,
      jsonEncode(_wishlist.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _persistCollections() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(
      _kCollections,
      jsonEncode(_collections.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _persistReceipts() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(
      _kReceipts,
      jsonEncode(_receipts.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _persistTrips() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(
      _kTrips,
      jsonEncode(_trips.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _persistDeleted() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_kDeleted, jsonEncode(_deleted));
  }
}
