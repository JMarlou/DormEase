import 'package:flutter_test/flutter_test.dart';

import 'package:dormease/app.dart';

void main() {
  testWidgets('DormEase home screen loads', (WidgetTester tester) async {
    await tester.pumpWidget(const DormEaseApp());
    expect(find.text('DormEase'), findsOneWidget);
  });
}