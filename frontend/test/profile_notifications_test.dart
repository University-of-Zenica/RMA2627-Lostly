import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lostly/screens/home_screen.dart';
import 'package:lostly/services/lostly_api_service.dart';
import 'package:lostly/theme/theme.dart';

import 'helpers/memory_auth_storage.dart';

void main() {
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
