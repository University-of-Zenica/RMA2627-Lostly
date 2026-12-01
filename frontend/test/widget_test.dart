import 'dart:ui' show Size;

import 'package:flutter/widgets.dart' show ValueKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:lostly/app/app.dart';

void main() {
  testWidgets('Lostly shows splash before its welcome screen', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(393, 832);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const LostlyApp());

    final loader = find.byKey(const ValueKey('splash-loader-fill'));
    expect(tester.getSize(loader).width, 0);
    expect(find.text('Lostly'), findsOneWidget);
    expect(find.text('Nešto ste izgubili?\nNešto ste pronašli?'), findsNothing);

    await tester.pump(const Duration(milliseconds: 1250));
    expect(tester.getSize(loader).width, closeTo(40, 1));

    await tester.pump(const Duration(milliseconds: 1249));
    expect(tester.getSize(loader).width, closeTo(80, 1));
    expect(find.text('Nešto ste izgubili?\nNešto ste pronašli?'), findsNothing);

    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpAndSettle();

    expect(
      find.text('Nešto ste izgubili?\nNešto ste pronašli?'),
      findsOneWidget,
    );
    expect(find.text('Kreiraj račun'), findsOneWidget);
  });

  testWidgets('Lostly welcome screen fits narrow browser widths', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(240, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const LostlyApp());
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
