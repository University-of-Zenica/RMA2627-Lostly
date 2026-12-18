import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:lostly/app/language.dart';
import 'package:lostly/models/lostly_user.dart';
import 'package:lostly/screens/home_screen.dart';
import 'package:lostly/services/lostly_api_service.dart';
import 'package:lostly/theme/theme.dart';

import 'support/memory_local_state_storage.dart';

void main() {
  testWidgets('report wizard validates, edits review, and publishes once', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 920);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final publications = <Map<String, dynamic>>[];
    final published = Completer<void>();
    final feedQueries = <Uri>[];
    var summaries = 0;
    var locationLookups = 0;
    final api = LostlyApiService(
      localStateStorage: MemoryLocalStateStorage(),
      deviceLocation: ({required allowed, requestPermission = false}) async {
        expect(allowed, isTrue);
        locationLookups++;
        return const LatLng(43.85, 18.42);
      },
      client: MockClient((request) async {
        if (request.method == 'POST' && request.url.path == '/api/reports') {
          await published.future;
        }
        final data = switch (request.url.path) {
          '/api/categories' => {
            'categories': ['Ključevi'],
          },
          '/api/reports/publication-options' => {
            'destinations': [
              {'groupId': 'legacy', 'group': 'Placeholder group'},
              {'communityId': 'joined', 'name': 'Joined community'},
            ],
          },
          '/api/reports/source' => {
            'photos': [],
            'colors': [],
            'isMine': false,
          },
          '/api/matches/summary' => () {
            summaries++;
            return {'count': 0, 'group': ''};
          }(),
          '/api/conversations/unread' => {'count': 0},
          '/api/reports' when request.method == 'GET' => () {
            feedQueries.add(request.url);
            return {
              'reports': [
                {
                  'id': 'source',
                  'title': 'Lost keys',
                  'type': 'LOST',
                  'createdAt': '2026-11-30T12:00:00Z',
                  'category': 'Ključevi',
                  'reporter': 'Amra',
                },
                for (final draft in publications)
                  {
                    ...draft,
                    'createdAt': '2026-12-01T12:00:00Z',
                    'reporter': 'Amra',
                  },
              ],
            };
          }(),
          '/api/reports' => () {
            final draft = jsonDecode(request.body) as Map<String, dynamic>;
            publications.add(draft);
            return {
              'report': {
                ...draft,
                'createdAt': DateTime.now().toIso8601String(),
                'reporter': 'Amra',
                'matchCount': 2,
              },
            };
          }(),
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
    await tester.ensureVisible(find.text('Lost keys'));
    await tester.tap(find.text('Lost keys'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('I found this'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Report an item'));
    await tester.pumpAndSettle();
    expect(find.text('What happened?'), findsOneWidget);
    expect(find.text('Home'), findsNothing);
    expect(find.text('Back to home'), findsNothing);
    await tester.tap(find.text('I found something'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a name and select a category.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Car keys');
    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keys').hitTestable().last);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    final destination = find.byType(DropdownButton<String>).last;
    await tester.ensureVisible(destination);
    await tester.pumpAndSettle();
    await tester.tap(destination);
    await tester.pumpAndSettle();
    expect(find.text('Placeholder group'), findsNothing);
    expect(find.text('Joined community'), findsOneWidget);
    await tester.tap(find.text('Public feed').hitTestable().last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use my location'));
    await tester.pumpAndSettle();
    expect(find.text('My location'), findsOneWidget);
    await tester.tap(find.text('Edit').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Baščaršija');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Check your tag'), findsOneWidget);
    expect(find.text('Car keys'), findsOneWidget);
    await tester.tap(find.text('Edit').first);
    await tester.pumpAndSettle();
    expect(find.text('What happened?'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Publish report'));
    await tester.pump();
    expect(find.text('Home'), findsNothing);
    expect(find.text('Back to home'), findsNothing);
    published.complete();
    await tester.pumpAndSettle();
    expect(find.text('Report published'), findsOneWidget);
    expect(publications.single['type'], 'FOUND');
    expect(publications.single['title'], 'Car keys');
    expect(publications.single, containsPair('communityId', null));
    expect(publications.single.containsKey('groupId'), isFalse);
    expect(publications.single['location'], 'Baščaršija');
    expect(publications.single['latitude'], closeTo(43.85, .00001));
    expect(publications.single['longitude'], closeTo(18.42, .00001));
    // The form reuses the position it found on opening.
    expect(locationLookups, 1);
    expect(find.widgetWithText(TextButton, 'Back to home'), findsOneWidget);
    expect(find.byIcon(Icons.home_outlined), findsNothing);
    await tester.ensureVisible(find.text('Back to home'));
    await tester.tap(find.text('Back to home'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Car keys'), findsOneWidget);
    expect(feedQueries.length, 2);
    expect(feedQueries.first.queryParameters, feedQueries.last.queryParameters);
    expect(summaries, 2);
  });
}
