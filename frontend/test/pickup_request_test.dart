import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lostly/app/language.dart';
import 'package:lostly/models/item_report.dart';
import 'package:lostly/screens/notifications_screen.dart';
import 'package:lostly/models/lostly_notification.dart';
import 'package:lostly/screens/profile_screen.dart';
import 'package:lostly/services/lostly_api_service.dart';

void main() {
  testWidgets('finder reads a pickup request and declines it', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    addTearDown(tester.view.resetPhysicalSize);
    var status = 'PENDING';
    Map<String, dynamic>? answer;
    final api = LostlyApiService(
      client: MockClient((request) async {
        if (request.url.path == '/api/reports/found-1/pickup/answer') {
          answer = jsonDecode(request.body) as Map<String, dynamic>;
          status = 'REJECTED';
          return http.Response(jsonEncode({'answered': true}), 200);
        }
        expect(request.url.path, '/api/reports/found-1/matches');
        return http.Response(
          jsonEncode({
            'matches': [
              {
                'id': 'match-1',
                'score': .9,
                'title': 'Lost keys',
                'reporter': 'Ana',
                'status': 'PENDING',
                'requestStatus': status,
                'requester': 'Ana',
                'requestMessage': 'Blue keyring with my name',
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
    final report = ItemReport.fromJson({
      'id': 'found-1',
      'title': 'Keys',
      'createdAt': DateTime.now().toIso8601String(),
      'type': 'FOUND',
      'status': 'OPEN',
      'category': 'Ključevi',
      'reporter': 'Me',
    });
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) =>
            LostlyLanguageScope(language: 'en', child: child!),
        home: MyReportScreen(report: report, apiService: api),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pickup requests: 1'));
    await tester.pumpAndSettle();
    expect(find.text('„Blue keyring with my name“'), findsOneWidget);
    expect(find.text('Accept'), findsOneWidget);

    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();
    expect(answer, {'matchId': 'match-1', 'accept': false});
    expect(find.text('Request declined.'), findsOneWidget);
    expect(find.text('Accept'), findsNothing);
  });

  testWidgets('a match notification opens the match, where the owner asks '
      'for the item', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    addTearDown(tester.view.resetPhysicalSize);
    String? request;
    Map<String, dynamic>? sent;
    Map<String, dynamic> item(String id, String type, String title) => {
      'id': id,
      'type': type,
      'title': title,
    };
    final api = LostlyApiService(
      client: MockClient((http.Request call) async {
        final data = switch ('${call.method} ${call.url.path}') {
          'PATCH /api/users/me/notifications' => <String, dynamic>{},
          'GET /api/users/me/notifications' => {'notifications': []},
          'GET /api/users/me/reports' => {
            'reports': [
              {
                ...item('lost-1', 'LOST', 'Wallet'),
                'createdAt': DateTime.now().toIso8601String(),
                'status': 'OPEN',
                'category': 'Novčanici i torbe',
                'reporter': 'Me',
              },
            ],
          },
          'GET /api/matches/match-1' => {
            'match': {
              'id': 'match-1',
              'score': .9,
              'requestStatus': request,
              'lostItem': item('lost-1', 'LOST', 'Wallet'),
              'foundItem': item('found-1', 'FOUND', 'Black wallet'),
            },
          },
          'POST /api/reports/found-1/pickup' => () {
            sent = jsonDecode(call.body) as Map<String, dynamic>;
            request = 'PENDING';
            return {'sent': true};
          }(),
          _ => throw StateError('Unexpected ${call.method} ${call.url}'),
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
        builder: (_, child) =>
            LostlyLanguageScope(language: 'en', child: child!),
        home: NotificationsScreen(
          apiService: api,
          open: LostlyNotification.fromJson({
            'id': 'match:match-1',
            'kind': 'match',
            'reportId': 'lost-1',
            'matchId': 'match-1',
          }),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Possible match'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'This is mine'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Red bus ticket inside');
    await tester.pump();
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();

    expect(sent, {'matchId': 'match-1', 'message': 'Red bus ticket inside'});
    expect(find.widgetWithText(FilledButton, 'Request sent'), findsOneWidget);
    expect(find.text('Not mine, hide'), findsNothing);
  });
}
