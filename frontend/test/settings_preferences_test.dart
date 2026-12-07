import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lostly/app/app.dart';
import 'package:lostly/services/lostly_api_service.dart';

import 'helpers/memory_auth_storage.dart';

void main() {
  testWidgets('saving language and theme updates the running app', (
    tester,
  ) async {
    final storage = MemoryAuthStorage()
      ..value =
          '{"token":"theme-test","user":{"id":"user","name":"Amra","email":"amra@example.test"}}';
    final settings = <String, dynamic>{
      'notifyMatches': true,
      'notifyMessages': true,
      'notifyRequestStatus': true,
      'notifyNearbyItems': false,
      'locationMode': 'while_using',
      'themeMode': 'light',
      'language': 'bs',
    };
    final api = LostlyApiService(
      authStorage: storage,
      client: MockClient((request) async {
        final response = switch (request.url.path) {
          '/api/users/me/settings' => () {
            if (request.method == 'PATCH') {
              settings.addAll(jsonDecode(request.body) as Map<String, dynamic>);
            }
            return {'settings': settings};
          }(),
          '/api/users/me/summary' => {
            'communities': 0,
            'incidents': 0,
            'returned': 0,
          },
          '/api/matches/summary' => {'count': 0, 'group': ''},
          '/api/conversations/unread' => {'count': 0},
          _ => {'reports': []},
        };
        return http.Response(
          jsonEncode(response),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
    await tester.pumpWidget(LostlyApp(apiService: api));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Postavke'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tema'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tamna'));
    await tester.pumpAndSettle();
    expect(settings['themeMode'], 'dark');
    expect(
      Theme.of(tester.element(find.text('Postavke'))).brightness,
      Brightness.dark,
    );

    await tester.tap(find.text('Jezik'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(settings['language'], 'en');
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Privacy and display'), findsOneWidget);
    expect(
      Localizations.localeOf(tester.element(find.text('Settings')))
          .languageCode,
      'en',
    );
  });
}
