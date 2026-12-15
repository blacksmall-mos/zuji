import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:zuji/models/models.dart';
import 'package:zuji/sync/sync_models.dart';
import 'package:zuji/utils/share_export.dart';

void main() {
  group('Stamp 序列化', () {
    test('toJson/fromJson 往返一致（含 lat/lng）', () {
      final s = Stamp(
        id: 's1',
        updatedAtMs: 1000,
        city: '杭州',
        year: 2026,
        month: 5,
        mark: StampMark.water,
        rot: -5.0,
        note: '西湖边',
        lat: 30.25,
        lng: 120.16,
      );
      final r = Stamp.fromJson(s.toJson());
      expect(r.id, 's1');
      expect(r.updatedAtMs, 1000);
      expect(r.city, '杭州');
      expect(r.year, 2026);
      expect(r.month, 5);
      expect(r.mark, StampMark.water);
      expect(r.rot, -5.0);
      expect(r.note, '西湖边');
      expect(r.lat, 30.25);
      expect(r.lng, 120.16);
    });

    test('fromJson 缺 id/updatedAtMs 时自动补齐', () {
      final r = Stamp.fromJson({
        'city': '成都',
        'year': 2025,
        'month': 10,
        'mark': 'city',
        'rot': 3.0,
      });
      expect(r.id, isNotEmpty);
      expect(r.updatedAtMs, greaterThan(0));
      expect(r.mark, StampMark.city);
    });
  });

  group('Memory 序列化', () {
    test('toJson/fromJson 往返一致（含照片与视频）', () {
      final m = Memory(
        id: 'm1',
        updatedAtMs: 2000,
        title: '西湖日落',
        tag: '杭州',
        meta: '2026 · 春',
        note: '很美',
        icon: MemoryIcon.postcard,
        media: const [
          MediaItem(path: '/data/a.jpg', kind: MediaKind.image, byteSize: 10),
          MediaItem(path: '/data/b.mp4', kind: MediaKind.video, byteSize: 20),
        ],
      );
      final r = Memory.fromJson(m.toJson());
      expect(r.id, 'm1');
      expect(r.updatedAtMs, 2000);
      expect(r.title, '西湖日落');
      expect(r.icon, MemoryIcon.postcard);
      expect(r.media.length, 2);
      expect(r.media[0].kind, MediaKind.image);
      expect(r.media[1].kind, MediaKind.video);
      expect(r.photoPaths, ['/data/a.jpg']);
      expect(r.photoPath, '/data/a.jpg');
      expect(r.videoCount, 1);
    });

    test('兼容旧字段 photo / photos', () {
      final single = Memory.fromJson({
        'id': 'm2',
        'updatedAtMs': 1,
        'title': '旧数据',
        'tag': 't',
        'meta': 'm',
        'note': 'n',
        'icon': 'postcard',
        'photo': '/legacy.jpg',
      });
      expect(single.photoPaths, ['/legacy.jpg']);
      expect(single.photoPath, '/legacy.jpg');

      final multi = Memory.fromJson({
        'id': 'm3',
        'updatedAtMs': 1,
        'title': '旧多图',
        'tag': 't',
        'meta': 'm',
        'note': 'n',
        'icon': 'postcard',
        'photos': ['/a.jpg', '/b.jpg'],
      });
      expect(multi.photoPaths, ['/a.jpg', '/b.jpg']);
    });
  });

  group('SyncSnapshot 合并（last-write-wins）', () {
    test('同 id 取 updatedAtMs 更大者', () {
      final a = SyncSnapshot(
        deviceId: 'a',
        exportedAt: 0,
        stamps: [
          Stamp(
            id: 's1',
            updatedAtMs: 100,
            city: '杭州',
            year: 2026,
            month: 1,
            mark: StampMark.water,
          ),
        ],
        memories: const [],
        coverColorId: 'navy',
        coverImagePath: null,
        coverUpdatedAtMs: 100,
      );
      final b = SyncSnapshot(
        deviceId: 'b',
        exportedAt: 0,
        stamps: [
          Stamp(
            id: 's1',
            updatedAtMs: 200,
            city: '杭州（改）',
            year: 2026,
            month: 2,
            mark: StampMark.water,
          ),
        ],
        memories: const [],
        coverColorId: 'navy',
        coverImagePath: null,
        coverUpdatedAtMs: 100,
      );
      final m = SyncSnapshot.merge(a, b);
      expect(m.stamps.length, 1);
      expect(m.stamps.first.city, '杭州（改）');
      expect(m.stamps.first.updatedAtMs, 200);
    });

    test('不同 id 取并集，且按时间倒序', () {
      final a = SyncSnapshot(
        deviceId: 'a',
        exportedAt: 0,
        stamps: [
          Stamp(
            id: 's1',
            updatedAtMs: 100,
            city: '杭州',
            year: 2026,
            month: 1,
            mark: StampMark.water,
          ),
        ],
        memories: const [],
        coverColorId: 'navy',
        coverImagePath: null,
        coverUpdatedAtMs: 100,
      );
      final b = SyncSnapshot(
        deviceId: 'b',
        exportedAt: 0,
        stamps: [
          Stamp(
            id: 's2',
            updatedAtMs: 300,
            city: '成都',
            year: 2026,
            month: 2,
            mark: StampMark.city,
          ),
          Stamp(
            id: 's3',
            updatedAtMs: 200,
            city: '北京',
            year: 2025,
            month: 6,
            mark: StampMark.city,
          ),
        ],
        memories: const [],
        coverColorId: 'navy',
        coverImagePath: null,
        coverUpdatedAtMs: 100,
      );
      final m = SyncSnapshot.merge(a, b);
      expect(m.stamps.length, 3);
      expect(m.stamps.first.city, '成都'); // 300 最新
      expect(m.stamps.last.city, '杭州'); // 100 最旧
    });

    test('封面 LWW：取 coverUpdatedAtMs 更大者', () {
      final a = SyncSnapshot(
        deviceId: 'a',
        exportedAt: 0,
        stamps: const [],
        memories: const [],
        coverColorId: 'navy',
        coverImagePath: null,
        coverUpdatedAtMs: 100,
      );
      final b = SyncSnapshot(
        deviceId: 'b',
        exportedAt: 0,
        stamps: const [],
        memories: const [],
        coverColorId: 'wine',
        coverImagePath: '/img/c.jpg',
        coverUpdatedAtMs: 300,
      );
      final m = SyncSnapshot.merge(a, b);
      expect(m.coverColorId, 'wine');
      expect(m.coverImagePath, '/img/c.jpg');
      expect(m.coverUpdatedAtMs, 300);
    });

    test('快照 toJson/fromJson 往返', () {
      final s = SyncSnapshot(
        deviceId: 'dev1',
        exportedAt: 42,
        stamps: [
          Stamp(
            id: 's1',
            updatedAtMs: 100,
            city: '杭州',
            year: 2026,
            month: 1,
            mark: StampMark.water,
            lat: 30.25,
            lng: 120.16,
          ),
        ],
        memories: [
          Memory(
            id: 'm1',
            updatedAtMs: 200,
            title: '西湖',
            tag: '杭州',
            meta: 'x',
            note: 'n',
            icon: MemoryIcon.postcard,
          ),
        ],
        coverColorId: 'navy',
        coverImagePath: null,
        coverUpdatedAtMs: 300,
      );
      final r = SyncSnapshot.fromJson(s.toJson());
      expect(r.deviceId, 'dev1');
      expect(r.exportedAt, 42);
      expect(r.stamps.length, 1);
      expect(r.memories.length, 1);
      expect(r.coverColorId, 'navy');
      expect(r.coverUpdatedAtMs, 300);
    });

    test('墓碑：合并后删除较旧的条目，较新写入保留', () {
      final a = SyncSnapshot(
        deviceId: 'a',
        exportedAt: 0,
        stamps: [
          Stamp(
            id: 's1',
            updatedAtMs: 100,
            city: '杭州',
            year: 2026,
            month: 1,
            mark: StampMark.water,
          ),
          Stamp(
            id: 's2',
            updatedAtMs: 400,
            city: '成都',
            year: 2026,
            month: 2,
            mark: StampMark.city,
          ),
        ],
        memories: const [],
        coverColorId: 'navy',
        coverImagePath: null,
        coverUpdatedAtMs: 100,
        deletedAt: const {'s1': 200, 's2': 300},
      );
      final b = SyncSnapshot(
        deviceId: 'b',
        exportedAt: 0,
        stamps: const [],
        memories: const [],
        coverColorId: 'navy',
        coverImagePath: null,
        coverUpdatedAtMs: 100,
      );
      final m = SyncSnapshot.merge(a, b);
      expect(m.stamps.map((s) => s.id), ['s2']);
      expect(m.deletedAt['s1'], 200);
    });

    test('墓碑：较旧的删除不压过较新的编辑', () {
      final a = SyncSnapshot(
        deviceId: 'a',
        exportedAt: 0,
        stamps: [
          Stamp(
            id: 's1',
            updatedAtMs: 500,
            city: '杭州（新）',
            year: 2026,
            month: 1,
            mark: StampMark.water,
          ),
        ],
        memories: const [],
        coverColorId: 'navy',
        coverImagePath: null,
        coverUpdatedAtMs: 100,
        deletedAt: const {'s1': 300},
      );
      final b = SyncSnapshot(
        deviceId: 'b',
        exportedAt: 0,
        stamps: const [],
        memories: const [],
        coverColorId: 'navy',
        coverImagePath: null,
        coverUpdatedAtMs: 100,
      );
      final m = SyncSnapshot.merge(a, b);
      expect(m.stamps.length, 1);
      expect(m.stamps.first.city, '杭州（新）');
    });

    test('墓碑：toJson/fromJson 往返保留 deleted', () {
      final s = SyncSnapshot(
        deviceId: 'd',
        exportedAt: 1,
        stamps: const [],
        memories: const [],
        coverColorId: 'navy',
        coverImagePath: null,
        coverUpdatedAtMs: 0,
        deletedAt: const {'x': 123},
      );
      final r = SyncSnapshot.fromJson(s.toJson());
      expect(r.deletedAt['x'], 123);
    });

    test('心愿/票据/资料也参与 LWW 合并与墓碑删除', () {
      final a = SyncSnapshot(
        deviceId: 'a',
        exportedAt: 0,
        stamps: const [],
        memories: const [],
        coverColorId: 'navy',
        coverImagePath: null,
        coverUpdatedAtMs: 0,
        wishlist: const [
          WishItem(
            id: 'w1',
            title: '苏州 · 拙政园',
            tag: '古镇',
            desc: '旧',
            updatedAtMs: 100,
          ),
          WishItem(
            id: 'w2',
            title: '敦煌 · 莫高窟',
            tag: '人文',
            desc: '要去',
            updatedAtMs: 100,
          ),
        ],
        receipts: const [
          Receipt(
            id: 'r1',
            updatedAtMs: 100,
            title: '旧票据',
            category: ReceiptCategory.ticket,
          ),
        ],
        profileName: 'A',
        profileSignature: 'sig-a',
        profileUpdatedAtMs: 100,
        deletedAt: const {'w2': 200, 'r1': 200},
      );
      final b = SyncSnapshot(
        deviceId: 'b',
        exportedAt: 0,
        stamps: const [],
        memories: const [],
        coverColorId: 'navy',
        coverImagePath: null,
        coverUpdatedAtMs: 0,
        wishlist: const [
          WishItem(
            id: 'w1',
            title: '苏州 · 拙政园',
            tag: '古镇',
            desc: '新',
            updatedAtMs: 300,
          ),
        ],
        profileName: 'B',
        profileSignature: 'sig-b',
        profileUpdatedAtMs: 300,
      );
      final m = SyncSnapshot.merge(a, b);
      expect(m.wishlist.length, 1);
      expect(m.wishlist.first.desc, '新');
      expect(m.receipts, isEmpty);
      expect(m.profileName, 'B');
      expect(m.profileSignature, 'sig-b');
      expect(m.profileUpdatedAtMs, 300);
    });
  });

  test('limitQrText 限制超长备注', () {
    final long = '很长的备注' * 100;
    final limited = limitQrText(long);
    expect(utf8.encode(limited).length, lessThanOrEqualTo(80));
    expect(limited.endsWith('…'), isTrue);
  });
}
