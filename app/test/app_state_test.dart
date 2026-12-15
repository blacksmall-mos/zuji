import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zuji/models/models.dart';
import 'package:zuji/state/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppState> freshState() async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.restore();
    return state;
  }

  group('打卡关联（印章 ↔ 明信片）', () {
    test('addCheckin 生成同一 checkinId 的章和明信片，且带 trip', () async {
      final state = await freshState();
      final beforeStamps = state.stamps.length;
      final beforeMemories = state.memories.length;
      await state.addCheckin(
        city: '大理',
        mark: StampMark.mountain,
        note: '风花雪月',
        trip: '云南之旅',
      );
      expect(state.stamps.length, beforeStamps + 1);
      expect(state.memories.length, beforeMemories + 1);
      final s = state.stamps.first;
      final m = state.memories.first;
      expect(s.checkinId, isNotEmpty);
      expect(s.checkinId, m.checkinId);
      expect(s.trip, '云南之旅');
      expect(m.trip, '云南之旅');
    });

    test('deleteStamp 联动删除同 checkinId 的明信片', () async {
      final state = await freshState();
      await state.addCheckin(city: '大理', mark: StampMark.mountain, note: 'x');
      final stamp = state.stamps.first;
      final memCount = state.memories.length;
      await state.deleteStamp(stamp.id);
      expect(state.stamps.where((s) => s.id == stamp.id), isEmpty);
      expect(state.memories.length, memCount - 1);
      expect(
        state.memories.where((m) => m.checkinId == stamp.checkinId),
        isEmpty,
      );
    });

    test('deleteMemory 联动删除同 checkinId 的印章', () async {
      final state = await freshState();
      await state.addCheckin(city: '大理', mark: StampMark.mountain, note: 'x');
      final memory = state.memories.first;
      final stampCount = state.stamps.length;
      await state.deleteMemory(memory.id);
      expect(state.memories.where((m) => m.id == memory.id), isEmpty);
      expect(state.stamps.length, stampCount - 1);
    });

    test('updateStamp 保留 checkinId 与明信片联动', () async {
      final state = await freshState();
      await state.addCheckin(city: '大理', mark: StampMark.mountain, note: 'x');
      final stamp = state.stamps.first;
      await state.updateStamp(Stamp(
        id: stamp.id,
        updatedAtMs: 0,
        city: '大理（改）',
        year: stamp.year,
        month: stamp.month,
        mark: stamp.mark,
        note: '改了',
        trip: '云南之旅',
      ));
      final s2 = state.stamps.firstWhere((s) => s.id == stamp.id);
      expect(s2.city, '大理（改）');
      expect(s2.checkinId, stamp.checkinId);
      expect(s2.trip, '云南之旅');
      expect(state.memories.first.title, '大理（改） · 刚刚到过');
    });

    test('updateStamp 改日期后路书不再停在旧日', () async {
      final state = await freshState();
      await state.addCheckin(city: '大理', mark: StampMark.mountain, note: 'x');
      final stamp = state.stamps.first;
      await state.updateStamp(stamp.copyWith(year: 2024, month: 8, day: 16));
      final saved = state.stamps.firstWhere((s) => s.id == stamp.id);
      expect(saved.day, 16);
      expect(saved.month, 8);
      expect(state.memories.first.meta, contains('2024 年 8 月'));
    });
  });

  group('回忆页按 trip 分组', () {
    test('tripGroups 按 trip 聚合', () async {
      final state = await freshState();
      await state.addCheckin(
        city: '大理',
        mark: StampMark.mountain,
        note: '',
        trip: '云南之旅',
      );
      await state.addCheckin(
        city: '丽江',
        mark: StampMark.town,
        note: '',
        trip: '云南之旅',
      );
      final yunnan = state.tripGroups.firstWhere((e) => e.key == '云南之旅');
      expect(yunnan.value.length, 2);
    });
  });

  group('整本备份', () {
    test('exportBundle/importBundle 往返一致', () async {
      final state = await freshState();
      await state.addCheckin(
        city: '大理',
        mark: StampMark.mountain,
        note: 'x',
        trip: '云南',
      );
      final bundle = state.exportBundle();
      final state2 = await freshState();
      await state2.importBundle(bundle);
      expect(state2.stamps.length, state.stamps.length);
      expect(state2.memories.length, state.memories.length);
      expect(state2.stamps.first.trip, '云南');
      expect(state2.memories.first.checkinId, state.memories.first.checkinId);
    });
  });

  group('模型序列化（新字段）', () {
    test('CheckinDraft trip 往返', () {
      final d = CheckinDraft(
        id: 'd1',
        savedAtMs: 100,
        loc: '大理',
        note: '',
        mark: StampMark.mountain,
        trip: '云南',
      );
      final r = CheckinDraft.fromJson(d.toJson());
      expect(r.id, 'd1');
      expect(r.trip, '云南');
    });

    test('StampMark 共 9 种（含自定义）', () {
      expect(StampMark.values.length, 9);
    });

    test('自定义印章 customMarkPath 往返', () {
      final s = Stamp(
        id: 's1',
        updatedAtMs: 100,
        city: '大理',
        year: 2026,
        month: 12,
        mark: StampMark.custom,
        customMarkPath: '/data/custom.png',
      );
      final r = Stamp.fromJson(s.toJson());
      expect(r.mark, StampMark.custom);
      expect(r.customMarkPath, '/data/custom.png');
    });

    test('CheckinDraft customMarkPath 往返', () {
      final d = CheckinDraft(
        id: 'd1',
        mark: StampMark.custom,
        customMarkPath: '/data/custom.png',
      );
      final r = CheckinDraft.fromJson(d.toJson());
      expect(r.mark, StampMark.custom);
      expect(r.customMarkPath, '/data/custom.png');
    });

    test('自定义章色 customColor 往返', () {
      final s = Stamp(
        id: 's2',
        updatedAtMs: 100,
        city: '大理',
        year: 2026,
        month: 12,
        mark: StampMark.mountain,
        customColor: 0xFF1E4D7B,
      );
      final r = Stamp.fromJson(s.toJson());
      expect(r.customColor, 0xFF1E4D7B);
    });

    test('CheckinDraft customColor 往返', () {
      final d = CheckinDraft(
        id: 'd2',
        mark: StampMark.city,
        customColor: 0xFF8E3428,
      );
      final r = CheckinDraft.fromJson(d.toJson());
      expect(r.customColor, 0xFF8E3428);
    });
  });

  group('同步与数据一致性修复', () {
    test('预置章与明信片配对：删任意一侧会联动删另一侧', () async {
      final state = await freshState();
      await state.deleteStamp('seed-stamp-1');
      expect(state.memories.where((m) => m.id == 'seed-memory-1'), isEmpty);

      final state2 = await freshState();
      await state2.deleteMemory('seed-memory-2');
      expect(state2.stamps.where((s) => s.id == 'seed-stamp-4'), isEmpty);
    });

    test('旧数据没有 checkinId 时自动迁移并联动删除', () async {
      final stamp = Stamp(
        id: 'old-s1',
        updatedAtMs: 1000,
        city: '苏州',
        year: 2025,
        month: 4,
        mark: StampMark.water,
      );
      final memory = Memory(
        id: 'old-m1',
        updatedAtMs: 1000,
        title: '苏州 · 平江路',
        tag: '古镇',
        meta: '2025 年 4 月 · 1 张照片',
        note: '夜雨',
        icon: MemoryIcon.postcard,
      );
      SharedPreferences.setMockInitialValues({
        'zuji.stamps': jsonEncode([stamp.toJson()]),
        'zuji.memories': jsonEncode([memory.toJson()]),
      });
      final state = AppState();
      await state.restore();
      expect(state.stamps.first.checkinId, isNotEmpty);
      expect(state.stamps.first.checkinId, state.memories.first.checkinId);
      await state.deleteStamp('old-s1');
      expect(state.stamps, isEmpty);
      expect(state.memories, isEmpty);
    });

    test('清空「这一趟」时章与明信片同步回退到城市名', () async {
      final state = await freshState();
      await state.addCheckin(
        city: '大理',
        mark: StampMark.mountain,
        note: 'x',
        trip: '云南之旅',
      );
      final m = state.memories.first;
      await state.updateMemory(m.copyWith(trip: ''));
      final s = state.stamps.first;
      expect(s.trip, isNotEmpty);
      expect(state.memories.first.trip, s.trip);

      await state.updateStamp(s.copyWith(trip: ''));
      expect(state.memories.first.trip, state.stamps.first.trip);
    });

    test('城市不在省份对照表也会点亮省份', () async {
      final state = await freshState();
      await state.addCheckin(
        city: '大阪',
        mark: StampMark.city,
        note: '关西之旅',
      );
      expect(state.provinces, contains('大阪'));
    });

    test('同步快照包含心愿/票据/资料并可往返', () async {
      final state = await freshState();
      await state.updateProfile(name: '小黑', signature: '在路上');
      await state.addReceipt(Receipt(
        id: 'r1',
        updatedAtMs: 1,
        title: '高铁票',
        category: ReceiptCategory.train,
        date: '2026-12-01',
      ));
      final snap = state.toSnapshot();
      final restored = await freshState();
      await restored.applySnapshot(snap);
      expect(restored.name, '小黑');
      expect(restored.signature, '在路上');
      expect(restored.profileUpdatedAtMs, state.profileUpdatedAtMs);
      expect(restored.receipts.length, state.receipts.length);
      expect(restored.wishlist.length, state.wishlist.length);
    });
  });
}
