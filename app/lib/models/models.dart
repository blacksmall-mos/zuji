import 'dart:math';

import 'package:flutter/material.dart';

/// 生成跨设备稳定 ID（时间戳微秒 + 随机后缀）。
String genSyncId() =>
    '${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// 盖章样式（印章剪影：山/水/城/海 + 塔/食/雪/镇 + 自定义图片）。
enum StampMark {
  mountain,
  water,
  city,
  sea,
  temple,
  food,
  snow,
  town,
  custom,
}

/// 一枚旅行印章。
class Stamp {
  const Stamp({
    required this.id,
    required this.updatedAtMs,
    required this.city,
    required this.year,
    required this.month,
    this.day = 1,
    required this.mark,
    this.rot = 0,
    this.note = '',
    this.lat,
    this.lng,
    this.trip = '',
    this.checkinId = '',
    this.customMarkPath,
    this.customColor,
  });

  /// 稳定 ID（云同步去重 / 合并用）。
  final String id;

  /// 最后修改时间（epoch 毫秒，last-write-wins 用）。
  final int updatedAtMs;

  final String city;
  final int year;
  final int month;

  /// 打卡日（1–31）；旧数据缺省为 1。
  final int day;
  final StampMark mark;

  /// 手盖时的自然旋转角（度），让每枚章角度略有不同。
  final double rot;

  /// 这枚章对应的回忆备注。
  final String note;

  /// 打卡时的经纬度（精确坐标仅存本地，合规）。
  final double? lat;
  final double? lng;

  /// 这趟旅行的名字（回忆页按此分组；空则回退城市）。
  final String trip;

  /// 同一次打卡生成的明信片 ID（改正/删除时联动）。
  final String checkinId;

  /// 自定义印章图片路径（mark == custom 时使用；本地文件路径）。
  final String? customMarkPath;

  /// 自定义印泥色（ARGB；null 则用章形默认色）。
  final int? customColor;

  Stamp copyWith({
    int? updatedAtMs,
    String? city,
    int? year,
    int? month,
    int? day,
    StampMark? mark,
    double? rot,
    String? note,
    double? lat,
    double? lng,
    String? trip,
    String? checkinId,
    String? customMarkPath,
    int? customColor,
  }) =>
      Stamp(
        id: id,
        updatedAtMs: updatedAtMs ?? this.updatedAtMs,
        city: city ?? this.city,
        year: year ?? this.year,
        month: month ?? this.month,
        day: day ?? this.day,
        mark: mark ?? this.mark,
        rot: rot ?? this.rot,
        note: note ?? this.note,
        lat: lat ?? this.lat,
        lng: lng ?? this.lng,
        trip: trip ?? this.trip,
        checkinId: checkinId ?? this.checkinId,
        customMarkPath: customMarkPath ?? this.customMarkPath,
        customColor: customColor ?? this.customColor,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'updatedAtMs': updatedAtMs,
        'city': city,
        'year': year,
        'month': month,
        'day': day,
        'mark': mark.name,
        'rot': rot,
        'note': note,
        'lat': lat,
        'lng': lng,
        'trip': trip,
        'checkinId': checkinId,
        'customMarkPath': customMarkPath,
        'customColor': customColor,
      };

  factory Stamp.fromJson(Map<String, dynamic> j) => Stamp(
        id: (j['id'] as String?) ?? genSyncId(),
        updatedAtMs: (j['updatedAtMs'] as num?)?.toInt() ??
            DateTime.now().millisecondsSinceEpoch,
        city: j['city'] as String,
        year: j['year'] as int,
        month: j['month'] as int,
        day: (j['day'] as num?)?.toInt() ?? 1,
        mark: StampMark.values.asNameMap()[j['mark']] ?? StampMark.mountain,
        rot: (j['rot'] as num?)?.toDouble() ?? 0,
        note: (j['note'] as String?) ?? '',
        lat: (j['lat'] as num?)?.toDouble(),
        lng: (j['lng'] as num?)?.toDouble(),
        trip: (j['trip'] as String?) ?? '',
        checkinId: (j['checkinId'] as String?) ?? '',
        customMarkPath: j['customMarkPath'] as String?,
        customColor: (j['customColor'] as num?)?.toInt(),
      );
}

/// 明信片插画类型。
enum MemoryIcon { postcard, mountain, sea }

/// 媒体类型：照片或视频。
enum MediaKind { image, video }

/// 一条本地媒体（照片 / 视频），路径在应用文档目录。
class MediaItem {
  const MediaItem({
    required this.path,
    required this.kind,
    this.byteSize = 0,
    this.thumbPath,
  });

  final String path;
  final MediaKind kind;
  final int byteSize;

  /// 视频封面帧路径（视频专用；照片为 null）。
  final String? thumbPath;

  bool get isVideo => kind == MediaKind.video;
  bool get isImage => kind == MediaKind.image;

  Map<String, dynamic> toJson() => {
        'path': path,
        'kind': kind.name,
        if (byteSize > 0) 'bytes': byteSize,
        if (thumbPath != null) 'thumb': thumbPath,
      };

  factory MediaItem.fromJson(Map<String, dynamic> j) {
    final kindName = j['kind'] as String?;
    return MediaItem(
      path: j['path'] as String? ?? '',
      kind: kindName == 'video' ? MediaKind.video : MediaKind.image,
      byteSize: (j['bytes'] as num?)?.toInt() ?? 0,
      thumbPath: j['thumb'] as String?,
    );
  }

  /// 从纯路径推断：扩展名是常见视频则视为视频。
  factory MediaItem.fromPath(String path, {int byteSize = 0}) {
    final lower = path.toLowerCase();
    final video = lower.endsWith('.mp4') ||
        lower.endsWith('.mov') ||
        lower.endsWith('.m4v') ||
        lower.endsWith('.webm') ||
        lower.endsWith('.3gp');
    return MediaItem(
      path: path,
      kind: video ? MediaKind.video : MediaKind.image,
      byteSize: byteSize,
    );
  }
}

/// 一张明信片回忆。
class Memory {
  const Memory({
    required this.id,
    required this.updatedAtMs,
    required this.title,
    required this.tag,
    required this.meta,
    required this.note,
    required this.icon,
    this.media = const [],
    this.trip = '',
    this.checkinId = '',
  });

  final String id;
  final int updatedAtMs;
  final String title;
  final String tag;
  final String meta;
  final String note;
  final MemoryIcon icon;

  /// 照片 + 视频（可多条；空则显示插画）。
  final List<MediaItem> media;

  /// 这趟旅行的名字（回忆页按此分组；空则回退城市）。
  final String trip;

  /// 同一次打卡生成的印章 ID（改正/删除时联动）。
  final String checkinId;

  Memory copyWith({
    int? updatedAtMs,
    String? title,
    String? tag,
    String? meta,
    String? note,
    MemoryIcon? icon,
    List<MediaItem>? media,
    String? trip,
    String? checkinId,
  }) =>
      Memory(
        id: id,
        updatedAtMs: updatedAtMs ?? this.updatedAtMs,
        title: title ?? this.title,
        tag: tag ?? this.tag,
        meta: meta ?? this.meta,
        note: note ?? this.note,
        icon: icon ?? this.icon,
        media: media ?? this.media,
        trip: trip ?? this.trip,
        checkinId: checkinId ?? this.checkinId,
      );

  /// 仅图片路径（兼容旧调用）。
  List<String> get photoPaths =>
      media.where((m) => m.isImage).map((m) => m.path).toList();

  /// 封面：优先第一张照片，否则第一段视频路径。
  String? get photoPath {
    for (final m in media) {
      if (m.isImage) return m.path;
    }
    return media.isEmpty ? null : media.first.path;
  }

  int get imageCount => media.where((m) => m.isImage).length;
  int get videoCount => media.where((m) => m.isVideo).length;

  Map<String, dynamic> toJson() => {
        'id': id,
        'updatedAtMs': updatedAtMs,
        'title': title,
        'tag': tag,
        'meta': meta,
        'note': note,
        'icon': icon.name,
        'media': media.map((e) => e.toJson()).toList(),
        'trip': trip,
        'checkinId': checkinId,
        // 兼容旧字段
        'photos': photoPaths,
        if (photoPath != null) 'photo': photoPath,
      };

  factory Memory.fromJson(Map<String, dynamic> j) {
    final mediaRaw = j['media'];
    late final List<MediaItem> items;
    if (mediaRaw is List && mediaRaw.isNotEmpty) {
      items = mediaRaw
          .whereType<Map>()
          .map((e) => MediaItem.fromJson(Map<String, dynamic>.from(e)))
          .where((e) => e.path.isNotEmpty)
          .toList();
    } else {
      final raw = j['photos'];
      final List<String> paths;
      if (raw is List) {
        paths = raw.whereType<String>().where((e) => e.isNotEmpty).toList();
      } else {
        final single = j['photo'] as String?;
        paths = (single != null && single.isNotEmpty) ? [single] : const [];
      }
      items = paths.map(MediaItem.fromPath).toList();
    }
    return Memory(
      id: (j['id'] as String?) ?? genSyncId(),
      updatedAtMs: (j['updatedAtMs'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch,
      title: j['title'] as String,
      tag: j['tag'] as String,
      meta: j['meta'] as String,
      note: j['note'] as String,
      icon: MemoryIcon.values.asNameMap()[j['icon']] ?? MemoryIcon.postcard,
      media: items,
      trip: (j['trip'] as String?) ?? '',
      checkinId: (j['checkinId'] as String?) ?? '',
    );
  }
}

/// 打卡草稿：写到一半先存进草稿箱，可增删改查。
class CheckinDraft {
  const CheckinDraft({
    this.id = '',
    this.savedAtMs = 0,
    this.loc = '',
    this.note = '',
    this.mark = StampMark.mountain,
    this.lat,
    this.lng,
    this.trip = '',
    this.media = const [],
    this.customMarkPath,
    this.customColor,
  });

  final String id;
  final int savedAtMs;
  final String loc;
  final String note;
  final StampMark mark;
  final double? lat;
  final double? lng;
  final String trip;
  final List<MediaItem> media;
  final String? customMarkPath;

  /// 自定义印泥色（ARGB；null 则用章形默认色）。
  final int? customColor;

  bool get isEmpty =>
      loc.trim().isEmpty &&
      note.trim().isEmpty &&
      lat == null &&
      lng == null &&
      media.isEmpty;

  Map<String, dynamic> toJson() => {
        'id': id,
        'savedAtMs': savedAtMs,
        'loc': loc,
        'note': note,
        'mark': mark.name,
        'lat': lat,
        'lng': lng,
        'trip': trip,
        'media': media.map((e) => e.toJson()).toList(),
        'customMarkPath': customMarkPath,
        'customColor': customColor,
      };

  factory CheckinDraft.fromJson(Map<String, dynamic> j) => CheckinDraft(
        id: (j['id'] as String?) ?? '',
        savedAtMs: (j['savedAtMs'] as num?)?.toInt() ?? 0,
        loc: (j['loc'] as String?) ?? '',
        note: (j['note'] as String?) ?? '',
        mark: StampMark.values.asNameMap()[j['mark']] ?? StampMark.mountain,
        lat: (j['lat'] as num?)?.toDouble(),
        lng: (j['lng'] as num?)?.toDouble(),
        trip: (j['trip'] as String?) ?? '',
        customMarkPath: j['customMarkPath'] as String?,
        customColor: (j['customColor'] as num?)?.toInt(),
        media: ((j['media'] as List?) ?? const [])
            .whereType<Map>()
            .map((e) => MediaItem.fromJson(Map<String, dynamic>.from(e)))
            .where((e) => e.path.isNotEmpty)
            .toList(),
      );
}

/// 图鉴主题（想去页）。
class ThemeCollection {
  const ThemeCollection({
    this.id = '',
    required this.title,
    required this.desc,
    required this.places,
    this.updatedAtMs = 0,
  });

  final String id;
  final String title;
  final String desc;
  final List<String> places;
  final int updatedAtMs;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'desc': desc,
        'places': places,
        'updatedAtMs': updatedAtMs,
      };

  factory ThemeCollection.fromJson(Map<String, dynamic> j) => ThemeCollection(
        id: (j['id'] as String?) ?? '',
        title: (j['title'] as String?) ?? '',
        desc: (j['desc'] as String?) ?? '',
        places: ((j['places'] as List?) ?? const [])
            .whereType<String>()
            .toList(),
        updatedAtMs: (j['updatedAtMs'] as num?)?.toInt() ?? 0,
      );
}

/// 心愿单目的地。
class WishItem {
  const WishItem({
    this.id = '',
    required this.title,
    required this.tag,
    required this.desc,
    this.updatedAtMs = 0,
    this.planStart = '',
    this.planEnd = '',
    this.itinerary = const [],
  });

  final String id;
  final String title;
  final String tag;
  final String desc;
  final int updatedAtMs;

  /// 行程开始 / 结束日期（YYYY-MM-DD；空则未设置）。
  final String planStart;
  final String planEnd;

  /// 本地行程安排（日期 + 事项）。
  final List<ItineraryItem> itinerary;

  bool get hasPlan =>
      planStart.isNotEmpty || planEnd.isNotEmpty || itinerary.isNotEmpty;

  /// 出发不晚于返程，事项按日期升序。已经符合时返回自身。
  WishItem normalized() {
    var start = planStart;
    var end = planEnd;
    if (start.isNotEmpty && end.isNotEmpty && end.compareTo(start) < 0) {
      final swap = start;
      start = end;
      end = swap;
    }
    final items = [...itinerary]..sort((a, b) {
        if (a.date.isEmpty && b.date.isEmpty) return a.id.compareTo(b.id);
        if (a.date.isEmpty) return 1;
        if (b.date.isEmpty) return -1;
        final byDate = a.date.compareTo(b.date);
        return byDate != 0 ? byDate : a.id.compareTo(b.id);
      });
    final sameOrder = items.length == itinerary.length &&
        [
          for (var i = 0; i < items.length; i++) items[i].id == itinerary[i].id,
        ].every((ok) => ok);
    if (start == planStart && end == planEnd && sameOrder) return this;
    return copyWith(planStart: start, planEnd: end, itinerary: items);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'tag': tag,
        'desc': desc,
        'updatedAtMs': updatedAtMs,
        'planStart': planStart,
        'planEnd': planEnd,
        'itinerary': itinerary.map((e) => e.toJson()).toList(),
      };

  factory WishItem.fromJson(Map<String, dynamic> j) => WishItem(
        id: (j['id'] as String?) ?? '',
        title: (j['title'] as String?) ?? '',
        tag: (j['tag'] as String?) ?? '',
        desc: (j['desc'] as String?) ?? '',
        updatedAtMs: (j['updatedAtMs'] as num?)?.toInt() ?? 0,
        planStart: (j['planStart'] as String?) ?? '',
        planEnd: (j['planEnd'] as String?) ?? '',
        itinerary: ((j['itinerary'] as List?) ?? const [])
            .whereType<Map>()
            .map((e) => ItineraryItem.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );

  WishItem copyWith({
    String? title,
    String? tag,
    String? desc,
    int? updatedAtMs,
    String? planStart,
    String? planEnd,
    List<ItineraryItem>? itinerary,
  }) =>
      WishItem(
        id: id,
        title: title ?? this.title,
        tag: tag ?? this.tag,
        desc: desc ?? this.desc,
        updatedAtMs: updatedAtMs ?? this.updatedAtMs,
        planStart: planStart ?? this.planStart,
        planEnd: planEnd ?? this.planEnd,
        itinerary: itinerary ?? this.itinerary,
      );
}

/// 行程安排里的一条（某一天要做的事）。
class ItineraryItem {
  const ItineraryItem({
    this.id = '',
    required this.date,
    required this.title,
    this.note = '',
    this.done = false,
  });

  final String id;

  /// 日期（YYYY-MM-DD）。
  final String date;
  final String title;
  final String note;
  final bool done;

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'title': title,
        'note': note,
        'done': done,
      };

  factory ItineraryItem.fromJson(Map<String, dynamic> j) => ItineraryItem(
        id: (j['id'] as String?) ?? '',
        date: (j['date'] as String?) ?? '',
        title: (j['title'] as String?) ?? '',
        note: (j['note'] as String?) ?? '',
        done: (j['done'] as bool?) ?? false,
      );

  ItineraryItem copyWith({
    String? id,
    String? date,
    String? title,
    String? note,
    bool? done,
  }) =>
      ItineraryItem(
        id: id ?? this.id,
        date: date ?? this.date,
        title: title ?? this.title,
        note: note ?? this.note,
        done: done ?? this.done,
      );
}

/// 护照封面配色。
class CoverColor {
  const CoverColor({
    required this.id,
    required this.name,
    required this.hi,
    required this.mid,
    required this.lo,
  });

  final String id;
  final String name;
  final Color hi;
  final Color mid;
  final Color lo;
}

/// 成就徽章定义（解锁条件由 [AppState] 根据当前数据计算）。
class TravelBadge {
  const TravelBadge({
    required this.id,
    required this.title,
    required this.desc,
    required this.icon,
    required this.target,
  });

  final String id;
  final String title;
  final String desc;
  final IconData icon;

  /// 解锁所需进度（进度 >= target 即点亮）。
  final int target;
}

/// 一段旅程的补充信息（按 trip 名称关联印章 / 明信片 / 票据）。
class TripInfo {
  const TripInfo({
    required this.name,
    this.startDate = '',
    this.endDate = '',
    this.note = '',
    this.updatedAtMs = 0,
  });

  final String name;

  /// 出发 / 返程日期（YYYY-MM-DD；空则未设置）。
  final String startDate;
  final String endDate;

  /// 这一趟的一句话备注。
  final String note;
  final int updatedAtMs;

  bool get hasDates => startDate.isNotEmpty || endDate.isNotEmpty;

  /// 还没写完：缺出发/返程日期，或还没写备注。
  bool get isUnfinished =>
      startDate.isEmpty || endDate.isEmpty || note.trim().isEmpty;

  String get rangeLabel {
    if (startDate.isEmpty && endDate.isEmpty) return '日期未记录';
    if (startDate.isEmpty) return '至 $endDate';
    if (endDate.isEmpty) return '$startDate 出发';
    return '$startDate — $endDate';
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'startDate': startDate,
        'endDate': endDate,
        'note': note,
        'updatedAtMs': updatedAtMs,
      };

  factory TripInfo.fromJson(Map<String, dynamic> j) => TripInfo(
        name: (j['name'] as String?) ?? '',
        startDate: (j['startDate'] as String?) ?? '',
        endDate: (j['endDate'] as String?) ?? '',
        note: (j['note'] as String?) ?? '',
        updatedAtMs: (j['updatedAtMs'] as num?)?.toInt() ?? 0,
      );

  TripInfo copyWith({
    String? name,
    String? startDate,
    String? endDate,
    String? note,
    int? updatedAtMs,
  }) =>
      TripInfo(
        name: name ?? this.name,
        startDate: startDate ?? this.startDate,
        endDate: endDate ?? this.endDate,
        note: note ?? this.note,
        updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      );
}

/// 票据与纪念的分类。
enum ReceiptCategory { train, ticket, boarding, hotel, other }

extension ReceiptCategoryLabel on ReceiptCategory {
  String get label => switch (this) {
        ReceiptCategory.train => '车票',
        ReceiptCategory.ticket => '门票',
        ReceiptCategory.boarding => '登机牌',
        ReceiptCategory.hotel => '酒店',
        ReceiptCategory.other => '其他',
      };
}

/// 一张票据 / 纪念的拍照归档。
class Receipt {
  const Receipt({
    required this.id,
    required this.updatedAtMs,
    required this.title,
    required this.category,
    this.date = '',
    this.note = '',
    this.imagePath = '',
    this.amount,
    this.trip = '',
  });

  final String id;
  final int updatedAtMs;
  final String title;
  final ReceiptCategory category;

  /// 票据日期（YYYY-MM-DD；可空）。
  final String date;
  final String note;

  /// 照片路径（应用文档目录）。
  final String imagePath;

  /// 金额（元；null 表示没填）。
  final double? amount;

  /// 归属的旅程名（同「这一趟」；空则未归入旅程）。
  final String trip;

  String get displayTitle => title.trim().isEmpty ? category.label : title;

  String get amountLabel {
    final a = amount;
    if (a == null) return '';
    return a == a.roundToDouble() ? '¥${a.toStringAsFixed(0)}' : '¥${a.toStringAsFixed(2)}';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'updatedAtMs': updatedAtMs,
        'title': title,
        'category': category.name,
        'date': date,
        'note': note,
        'imagePath': imagePath,
        'amount': amount,
        'trip': trip,
      };

  factory Receipt.fromJson(Map<String, dynamic> j) => Receipt(
        id: (j['id'] as String?) ?? genSyncId(),
        updatedAtMs: (j['updatedAtMs'] as num?)?.toInt() ??
            DateTime.now().millisecondsSinceEpoch,
        title: (j['title'] as String?) ?? '',
        category: ReceiptCategory.values.asNameMap()[j['category']] ??
            ReceiptCategory.other,
        date: (j['date'] as String?) ?? '',
        note: (j['note'] as String?) ?? '',
        imagePath: (j['imagePath'] as String?) ?? '',
        amount: (j['amount'] as num?)?.toDouble(),
        trip: (j['trip'] as String?) ?? '',
      );

  Receipt copyWith({
    String? title,
    ReceiptCategory? category,
    String? date,
    String? note,
    String? imagePath,
    int? updatedAtMs,
    double? amount,
    String? trip,
  }) =>
      Receipt(
        id: id,
        updatedAtMs: updatedAtMs ?? this.updatedAtMs,
        title: title ?? this.title,
        category: category ?? this.category,
        date: date ?? this.date,
        note: note ?? this.note,
        imagePath: imagePath ?? this.imagePath,
        amount: amount ?? this.amount,
        trip: trip ?? this.trip,
      );
}
