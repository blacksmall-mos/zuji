import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zuji/config/app_config.dart';
import 'package:zuji/screens/profile_screen.dart';
import 'package:zuji/state/app_state.dart';

void main() {
  testWidgets('本地版默认隐藏云同步入口', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    expect(kCloudSyncEnabled, isFalse);

    final state = AppState();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfileScreen(
            state: state,
            onOpenCover: () {},
            onSync: () async => throw UnimplementedError(),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('数据存储'), findsOneWidget);
    expect(find.text('本地版 · 数据仅保存在本机'), findsOneWidget);
    expect(find.text('云同步'), findsNothing);
    expect(find.text('服务器地址'), findsNothing);
    expect(find.text('同步口令'), findsNothing);
  });
}
