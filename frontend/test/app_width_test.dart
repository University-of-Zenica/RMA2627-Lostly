import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lostly/components/app_width.dart';

void main() {
  Future<double> screenWidth(WidgetTester tester, double window) async {
    tester.view.physicalSize = Size(window, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late double width;
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => AppWidth(child: child!),
        home: Builder(
          builder: (context) {
            width = MediaQuery.sizeOf(context).width;
            return const Scaffold(body: Text('Lostly'));
          },
        ),
      ),
    );
    expect(tester.getSize(find.byType(Scaffold)).width, width);
    return width;
  }

  testWidgets('screens keep their width on phones and are capped on desktop', (
    tester,
  ) async {
    expect(await screenWidth(tester, 390), 390);
    expect(await screenWidth(tester, 1600), 720);
  });
}
