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
    );
    await state.addReceipt(r);
    expect(state.receipts.length, 1);
    final added = state.receipts.first;
    expect(added.id, isNotEmpty);
    expect(added.category, ReceiptCategory.train);
    await state.updateReceipt(added.copyWith(note: '改备注'));
    expect(state.receipts.first.note, '改备注');
    await state.deleteReceipt(added.id);
    expect(state.receipts, isEmpty);
  });
}
