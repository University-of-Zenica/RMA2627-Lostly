import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lostly/app/language.dart';
import 'package:lostly/models/lostly_user.dart';
import 'package:lostly/screens/chat_screen.dart';
import 'package:lostly/screens/home_screen.dart';
import 'package:lostly/services/lostly_api_service.dart';
import 'package:lostly/theme/theme.dart';

void main() {
  testWidgets('Home opens personal matches and chats with the selected match', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 920);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    var matchRequests = 0;
    var summaryRequests = 0;
    final conversations = <Object?>[];
    final api = LostlyApiService(
      client: MockClient((request) async {
        if (request.url.path == '/api/matches' && ++matchRequests == 1) {
          return http.Response('{"error":"Unavailable"}', 503);
        }
        if (request.url.path == '/api/matches/summary' &&
            ++summaryRequests == 2) {
          return http.Response('{"error":"Unavailable"}', 503);
        }
        final data = switch (request.url.path) {
          '/api/reports' => {'reports': []},
          '/api/conversations/unread' => {'count': 0},
          '/api/matches/summary' => {'count': 1, 'group': ''},
          '/api/matches' => {
            'matches': [
              {
                'id': 'match-1',
                'ownedReportTitle': 'My lost keys',
                'title': 'Keys found at the library',
                'candidateReportType': 'FOUND',
                'score': .83,
              },
            ],
          },
          '/api/conversations' => () {
            expect(request.method, 'POST');
            conversations.add(jsonDecode(request.body));
            return {
              'conversation': {
                'id': 'conversation-1',
                'name': 'Amra',
                'itemTitle': 'Keys found at the library',
                'isFound': true,
                'unread': 0,
              },
            };
          }(),
          '/api/conversations/conversation-1/messages' => {'messages': []},
          _ => throw StateError('Unexpected request: ${request.url}'),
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
        theme: LostlyTheme.dark,
        builder: (_, child) =>
            LostlyLanguageScope(language: 'en', child: child!),
        home: HomeScreen(
          user: const LostlyUser(
            id: 'me',
            name: 'Me',
            email: 'me@example.test',
          ),
          apiService: api,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 possible match'));
    await tester.pumpAndSettle();

    expect(find.text('My matches'), findsOneWidget);
    expect(find.text('Matches are unavailable.'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('My lost keys'), findsOneWidget);
    expect(find.text('Keys found at the library'), findsOneWidget);
    expect(find.text('83% estimated similarity'), findsOneWidget);
    await tester.tap(find.text('Open conversation'));
    await tester.pumpAndSettle();

    expect(conversations, [
      {'matchId': 'match-1'},
    ]);
    expect(find.byType(ChatScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(summaryRequests, 2);
    expect(find.text('Matches are unavailable.'), findsOneWidget);
    await tester.tap(find.text('Possible matches'));
    await tester.pumpAndSettle();
    expect(find.text('My matches'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
