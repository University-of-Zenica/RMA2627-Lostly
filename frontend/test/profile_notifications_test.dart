import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lostly/screens/home_screen.dart';
import 'package:lostly/screens/notifications_screen.dart';
import 'package:lostly/services/lostly_api_service.dart';

import 'support/memory_local_state_storage.dart';

import 'package:lostly/theme/theme.dart';

import 'helpers/memory_auth_storage.dart';

void main() {
  for (final legacy in [false, true]) {
    testWidgets(
      'incident alert opens its destination and marks it read (legacy=$legacy)',
      (tester) async {
        const id = 'a61cb8cf-8c24-4819-a4de-799a79fe9a2c';
        final seen = <String>[];
        final stamp = DateTime.now().toUtc().toIso8601String();
        final api = LostlyApiService(
          localStateStorage: MemoryLocalStateStorage(),
          client: MockClient((request) async {
            seen.add('${request.method} ${request.url.path}');
            final data = switch (request.url.path) {
              '/api/users/me/notifications' when request.method == 'PATCH' =>
                () {
                  expect(jsonDecode(request.body)['ids'], ['incident:review']);
                  return {};
                }(),
              '/api/users/me/notifications' => {
                'notifications': [
                  {
                    'id': 'incident:review',
                    'kind': 'incident',
                    if (!legacy) 'incidentId': id,
                    'title': 'Sigurnosna prijava je pregledana.',
                    'body': 'Novčanik',
                    'createdAt': stamp,
                    'unread': true,
                  },
                ],
              },
              '/api/incidents/$id' => {
                'id': id,
                'title': 'Novčanik',
                'type': 'ABUSE',
                'status': 'RESOLVED',
                'createdAt': stamp,
                'photos': [],
              },
              '/api/incidents' => {'incidents': []},
              _ => throw StateError(request.url.path),
            };
            return http.Response(
              jsonEncode(data),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }),
        );
        await tester.pumpWidget(
          MaterialApp(home: NotificationsScreen(apiService: api)),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.textContaining('Sigurnosna prijava', findRichText: true),
        );
        await tester.pumpAndSettle();
        expect(seen, [
          'GET /api/users/me/notifications',
          'PATCH /api/users/me/notifications',
          legacy ? 'GET /api/incidents' : 'GET /api/incidents/$id',
        ]);
        expect(
          find.text(legacy ? 'Moje sigurnosne prijave' : 'SIG-9A2C'),
          findsWidgets,
        );
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel('Nepročitano'), findsNothing);
      },
    );
  }
  testWidgets(
    'home inbox marks its visible notifications read and opens a report',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final today = DateTime.now().toIso8601String();
      final storage = MemoryAuthStorage()
        ..value =
            '{"token":"seed-token","user":{"id":"amra","name":"Amra Hodžić","email":"amra.h@mail.ba"}}';
      final readIds = <String>{};
      final api = LostlyApiService(
        authStorage: storage,
        localStateStorage: MemoryLocalStateStorage(),
        client: MockClient((request) async {
          final data = switch (request.url.path) {
            '/api/users/me/notifications' when request.method == 'PATCH' => () {
              expect(request.headers['authorization'], 'Bearer seed-token');
              readIds.addAll(
                (jsonDecode(request.body)['ids'] as List).cast<String>(),
              );
              return <String, Object?>{};
            }(),
            '/api/users/me/notifications' => {
              'notifications': [
                {
                  'id': 'match:wallet',
                  'kind': 'match',
                  'reportId': 'wallet',
                  'title': 'Novo poklapanje, 87%',
                  'body': 'za vašu prijavu',
                  'createdAt': today,
                  'unread': !readIds.contains('match:wallet'),
                },
              ],
            },
            '/api/users/me/reports' => {
              'reports': [
                {
                  'id': 'wallet',
                  'type': 'LOST',
                  'title': 'Crni kožni novčanik',
                  'createdAt': today,
                  'category': 'Novčanici i torbe',
                  'reporter': 'Amra',
                  'privateDetail': 'Inicijali A.H.',
                  'matchCount': 2,
                  'requestStatus': 'ACCEPTED',
                },
              ],
            },
            '/api/reports/wallet/matches' => {'matches': []},
            '/api/users/me/summary' => {
              'communities': 3,
              'incidents': 1,
              'returned': 1,
            },
            '/api/matches/summary' => {'count': 0, 'group': ''},
            _ => {'reports': []},
          };
          return http.Response(
            jsonEncode(data),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
      final user = (await api.restoreSession())!;
      await tester.pumpWidget(
        MaterialApp(
          theme: LostlyTheme.light,
          home: HomeScreen(user: user, apiService: api),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Obavijesti'));
      await tester.pumpAndSettle();
      final unreadDot = find.byWidgetPredicate(
        (widget) => widget is Icon && widget.semanticLabel == 'Nepročitano',
      );
      expect(unreadDot, findsOneWidget);
      await tester.tap(find.text('Označi sve'));
      await tester.pumpAndSettle();
      expect(readIds, {'match:wallet'});
      expect(unreadDot, findsNothing);
      await tester.tap(
        find.textContaining('Novo poklapanje', findRichText: true),
      );
      await tester.pumpAndSettle();
      expect(find.text('Moja prijava'), findsOneWidget);
      expect(find.text('Inicijali A.H.'), findsOneWidget);
      await tester.tap(find.text('Zatvori prijavu'));
      await tester.pumpAndSettle();
      expect(find.text('Zašto zatvarate prijavu?'), findsOneWidget);
      await tester.tap(find.text('Odustani'));
      await tester.pumpAndSettle();

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      expect(find.text('Crni kožni novčanik'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
