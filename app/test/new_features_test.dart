import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zuji/data/seed.dart';
import 'package:zuji/models/models.dart';
import 'package:zuji/state/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('新增主题徽章定义齐全', () {
    final ids = Seed.badges.map((b) => b.id).toSet();
    expect(ids.containsAll(['snow', 'town', 'five_peaks', 'streak']), isTrue);
    expect(Seed.badges.length, 10);
  });

  test('同一城市按新到旧计算第几次', () {
    Stamp mk(String id) => Stamp(
          id: id,
          updatedAtMs: 0,
          city: '杭州',
          year: 2026,
          month: 1,
          day: 1,
          mark: StampMark.city,
        );
    final stamps = [mk('c'), mk('b'), mk('a')];
    expect(AppState.visitOrdinal(stamps, stamps[0]), 3);
    expect(AppState.visitOrdinal(stamps, stamps[2]), 1);
  });

  test('行程日期颠倒时按较早的一天当作出发', () {
    final wish = WishItem(
      id: 'w',
      title: '敦煌',
      tag: '历史',
      desc: '',
      planStart: '2026-12-20',
      planEnd: '2026-12-10',
      itinerary: [
        ItineraryItem(id: 'b', date: '2026-12-12', title: '后'),
        ItineraryItem(id: 'a', date: '2026-12-11', title: '先'),
      ],
    );
    final fixed = wish.normalized();
    expect(fixed.planStart, '2026-12-10');
    expect(fixed.planEnd, '2026-12-20');
    expect(fixed.itinerary.map((e) => e.id).toList(), ['a', 'b']);
  });

  test('下一站跳过已经盖过章的心愿', () {
    final state = AppState();
    expect(state.nextStop, isNotNull);
    final city = AppState.wishCity(state.nextStop!);
    expect(state.visitedCities.contains(city), isFalse);
  });

  test('连续打卡天数按自然日去重计算', () {
    Stamp mk(int month, int day) => Stamp(
          id: 's-$month-$day',
          updatedAtMs: 0,
          city: '测试',
          year: 2026,
          month: month,
          day: day,
          mark: StampMark.mountain,
        );
    expect(
      AppState.longestStreak([mk(1, 1), mk(1, 2), mk(1, 3), mk(1, 5)]),
      3,
    );
    expect(AppState.longestStreak(const []), 0);
  });

  test('心愿单行程规划可序列化往返', () {
    final w = WishItem(
      id: 'w1',
      title: '成都',
      tag: '美食',
      desc: '吃火锅',
      planStart: '2026-12-20',
      planEnd: '2026-12-23',
      itinerary: const [
        ItineraryItem(
          id: 'i1',
          date: '2026-12-20',
          title: '宽窄巷子',
          note: '下午',
        ),
      ],
    );
    final back = WishItem.fromJson(w.toJson());
    expect(back.planStart, '2026-12-20');
    expect(back.itinerary.length, 1);
    expect(back.itinerary.first.title, '宽窄巷子');
    expect(back.hasPlan, isTrue);
  });

  test('票据序列化与持久化', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.restore();
    final r = Receipt(
      id: '',
      updatedAtMs: 0,
      title: '杭州 → 苏州',
      category: ReceiptCategory.train,
      date: '2026-12-12',
      note: 'G7306',
      imagePath: '',
      amount: 128.5,
      trip: '苏州两日',
    );
    await state.addReceipt(r);
    expect(state.receipts.length, 1);
    final added = state.receipts.first;
    expect(added.id, isNotEmpty);
    expect(added.category, ReceiptCategory.train);
    expect(added.amount, 128.5);
    expect(added.trip, '苏州两日');
    await state.updateReceipt(added.copyWith(note: '改备注'));
    expect(state.receipts.first.note, '改备注');
    await state.deleteReceipt(added.id);
    expect(state.receipts, isEmpty);
  });

  test('旅程信息日期/备注可持久化，并识别未写完的旅程', () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.restore();
    const empty = TripInfo(name: '苏州两日');
    expect(empty.isUnfinished, isTrue);
    await state.saveTripInfo(const TripInfo(
      name: '苏州两日',
      startDate: '2026-12-10',
      endDate: '2026-12-12',
      note: '拙政园的叶子落了一地',
    ));
    expect(state.tripInfo('苏州两日')?.note, '拙政园的叶子落了一地');
    expect(state.tripInfo('苏州两日')?.rangeLabel, '2026-12-10 — 2026-12-12');
    expect(state.tripNames, contains('苏州两日'));
    expect(state.tripInfo('苏州两日')?.isUnfinished, isFalse);
  });
}
