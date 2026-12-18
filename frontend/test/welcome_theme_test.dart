import 'package:flutter/material.dart';
import 'package:lostly/app/language.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lostly/screens/welcome_screen.dart';
import 'package:lostly/theme/theme.dart';
import 'package:lostly/theme/colors.dart';
import 'package:lostly/models/lostly_settings.dart';

void main() {
  test('initial signed-out theme is light', () {
    expect(const LostlySettings().themeMode, 'light');
  });
  testWidgets('welcome background and lettering follow the active theme', (
    tester,
  ) async {
    for (final dark in [false, true]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: LostlyTheme.light,
          darkTheme: LostlyTheme.dark,
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          home: const WelcomeScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        dark ? Colors.black : Colors.white,
      );
      final pageInk = dark ? Colors.white : Colors.black;
      final primary = tester
          .widget<ElevatedButton>(find.byType(ElevatedButton))
          .style!;
      final secondary = tester
          .widget<OutlinedButton>(find.byType(OutlinedButton))
          .style!;
      expect(primary.backgroundColor!.resolve({}), LostlyColors.signal);
      expect(primary.foregroundColor!.resolve({}), Colors.black);
      expect(secondary.backgroundColor!.resolve({}), Colors.transparent);
      expect(secondary.side!.resolve({})!.color, pageInk);
      expect(tester.widget<Text>(find.text('Lostly')).style!.color, pageInk);
      for (final (label, badgeColor) in [
        ('IZGUBLJENO', LostlyColors.lost),
        ('PRONAĐENO', LostlyColors.found),
      ]) {
        final status = find.text(label);
        expect(tester.widget<Text>(status).style!.color, Colors.white);
        final fills = tester
            .widgetList<Container>(
              find.ancestor(of: status, matching: find.byType(Container)),
            )
            .map((container) => container.decoration)
            .whereType<BoxDecoration>()
            .map((d) => d.color);
        expect(fills, containsAll([badgeColor, Colors.white]));
      }
      expect(
        tester.widget<Text>(find.text('Crni kožni novčanik')).style!.color,
        LostlyColors.graphite,
      );
    }
  });
  testWidgets('welcome fits compact screens in both languages and themes', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final language in ['bs', 'en']) {
      for (final dark in [false, true]) {
        await tester.pumpWidget(
          LostlyLanguageScope(
            language: language,
            child: MaterialApp(
              theme: LostlyTheme.light,
              darkTheme: LostlyTheme.dark,
              themeMode: dark ? ThemeMode.dark : ThemeMode.light,
              home: const WelcomeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(Scrollable), findsNothing);
        expect(
          find.text(language == 'en' ? 'LOST' : 'IZGUBLJENO'),
          findsOneWidget,
        );
        expect(
          find.text(
            language == 'en'
                ? 'Lost something?\nFound something?'
                : 'Nešto ste izgubili?\nNešto ste pronašli?',
          ),
          findsOneWidget,
        );
        expect(
          tester.getBottomRight(find.byType(OutlinedButton)).dy,
          lessThanOrEqualTo(568),
        );
        expect(find.byType(ElevatedButton).hitTestable(), findsOneWidget);
        expect(find.byType(OutlinedButton).hitTestable(), findsOneWidget);
      }
    }
  });
}
