import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lostly/app/language.dart';
import 'package:lostly/models/item_report.dart';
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
}
