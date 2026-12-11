// 提醒便签 App 的基础冒烟测试
// 验证首页能正常启动并显示标题（不依赖具体计数逻辑）
import 'package:flutter_test/flutter_test.dart';

import 'package:reminder_app/main.dart';

void main() {
  testWidgets('App 启动后显示首页标题', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('提醒'), findsWidgets);
  });
}
