import 'package:flutter_test/flutter_test.dart';
import 'package:lostly/app/app.dart';

void main() {
  testWidgets('Lostly app displays welcome message', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const LostlyApp());

    expect(find.text('Welcome to Lostly'), findsOneWidget);
  });
}
