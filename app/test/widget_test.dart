import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zuji/main.dart';

void main() {
  testWidgets('足迹 App 启动冒烟测试', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ZujiApp());
    // 等 AppState.restore() 完成后触发 setState(_ready=true) 再渲染首页
    await tester.pump();
    await tester.pump();

    // 首页应显示品牌标题「足迹」
    expect(find.text('足迹'), findsOneWidget);
  });
}
