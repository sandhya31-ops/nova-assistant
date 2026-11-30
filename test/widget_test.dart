// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.


import 'package:flutter_test/flutter_test.dart';
import 'package:nova/main.dart';

void main() {
  testWidgets('NOVA app loads successfully', (tester) async {
    await tester.pumpWidget(const NovaApp());

    expect(find.text('N O V A'), findsOneWidget);
    expect(find.text('YOUR PERSONAL AI ASSISTANT'), findsOneWidget);
  });
}
