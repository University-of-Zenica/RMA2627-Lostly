import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lostly/app/language.dart';
import 'package:lostly/models/lostly_user.dart';
import 'package:lostly/screens/admin_report_detail.dart';
import 'package:lostly/screens/admin_screen.dart';
import 'package:lostly/services/lostly_api_service.dart';
import 'package:lostly/theme/theme.dart';

void main() {
  for (final language in ['bs', 'en']) {
    for (final dark in [false, true]) {
      testWidgets('admin queues fit phone in $language, dark=$dark', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(360, 800);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final stamp = DateTime.now().toIso8601String();
        final api = LostlyApiService(
          client: MockClient((request) async {
            final data = switch (request.url.path.split('/').last) {
              'moderation' => {
                'reports': [
                  {
                    'id': 'report',
                    'title': 'Flagged wallet',
                    'type': 'FOUND',
                    'status': 'OPEN',
                    'author': 'Test user',
                    'createdAt': stamp,
                    'reportCount': 2,
                    'reasons': [
                      {'reason': 'PERSONAL_DATA', 'count': 2},
                    ],
                  },
                ],
              },
              'incidents' => {
                'incidents': [
                  {
                    'id': 'incident',
                    'title': 'Safety fixture',
                    'type': 'POTENTIAL_THEFT',
                    'status': 'OPEN',
                    'createdAt': stamp,
                    'photoCount': 0,
                  },
                ],
              },
              'users' => {
                'users': [
                  {
                    'id': 'user',
                    'name': 'Test user',
                    'email': 'test@example.com',
                    'role': 'user',
                    'status': 'WARNED',
                    'postCount': 3,
                    'warningCount': 1,
                    'reportCount': 2,
                  },
                ],
              },
              _ => <String, Object?>{},
            };
            return http.Response(
              jsonEncode(data),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }),
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: dark ? LostlyTheme.dark : LostlyTheme.light,
            builder: (_, child) =>
                LostlyLanguageScope(language: language, child: child!),
            home: AdminScreen(
              user: const LostlyUser(
                id: 'admin',
                name: 'Admin',
                email: 'admin@example.com',
                role: 'admin',
              ),
              api: api,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Flagged wallet'), findsOneWidget);
        await tester.tap(find.byType(NavigationDestination).at(1));
        await tester.pumpAndSettle();
        expect(find.text('Safety fixture'), findsOneWidget);
        await tester.tap(find.byType(NavigationDestination).at(2));
        await tester.pumpAndSettle();
        expect(find.text('Test user'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('admin message dialog closes without using a disposed field', (
    tester,
  ) async {
    String? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showAdminReasonDialog(
                context,
                title: 'Request information',
                fieldLabel: 'Message to the user',
                required: true,
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final confirm = find.widgetWithText(FilledButton, 'Potvrdi');
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);

    await tester.enterText(find.byType(TextField), '  Send a receipt photo  ');
    await tester.pump();
    await tester.tap(confirm);
    // Step through the closing animation frame by frame.
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pumpAndSettle();

    expect(result, 'Send a receipt photo');
    expect(tester.takeException(), isNull);
  });
}
