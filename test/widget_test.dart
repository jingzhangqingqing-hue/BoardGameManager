import 'package:flutter_test/flutter_test.dart';
import 'package:boardgame_shop/app.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const App());
    expect(find.text('桌游店'), findsWidgets);
  });
}
