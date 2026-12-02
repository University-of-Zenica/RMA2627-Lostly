import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lostly/models/lostly_user.dart';
import 'package:lostly/screens/home_screen.dart';
import 'package:lostly/screens/login_screen.dart';
import 'package:lostly/screens/register_screen.dart';
import 'package:lostly/services/lostly_api_service.dart';

void main() {
  test('search filters are sent to the reports API', () async {
    late Uri requestUri;
    final api = LostlyApiService(
      client: MockClient((request) async {
        requestUri = request.url;
        return _jsonResponse(200, {'reports': [], 'count': 0});
      }),
    );

    await api.getReports(
      query: 'crni novčanik',
      status: 'LOST',
      category: 'Novčanici i torbe',
      daysBack: 7,
      group: 'FER 2026',
      radiusKm: 2,
    );

    expect(requestUri.path, '/api/reports');
    expect(requestUri.queryParameters, {
      'query': 'crni novčanik',
      'status': 'LOST',
      'category': 'Novčanici i torbe',
      'days_back': '7',
      'group': 'FER 2026',
      'radius_km': '2.0',
      'latitude': '43.8563',
      'longitude': '18.413',
    });
  });

  testWidgets('home search has no border and the search icon submits query', (
    tester,
  ) async {
    Uri? submittedUri;
    final api = LostlyApiService(
      client: MockClient((request) async {
        switch (request.url.path) {
          case '/api/reports':
            if (request.url.queryParameters.containsKey('query')) {
              submittedUri = request.url;
            }
            return _jsonResponse(200, {'reports': [], 'count': 0});
          case '/api/matches/summary':
            return _jsonResponse(200, {'count': 0, 'group': ''});
          default:
            return _jsonResponse(404, {'message': 'Not found'});
        }
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          user: const LostlyUser(
            id: 'user-id',
            name: 'Alden Camdzic',
            email: 'alden@example.test',
          ),
          apiService: api,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final searchField = find.byType(TextField);
    final decoration = tester.widget<TextField>(searchField).decoration!;
    expect(decoration.border, InputBorder.none);
    expect(decoration.enabledBorder, InputBorder.none);
    expect(decoration.focusedBorder, InputBorder.none);

    await tester.enterText(searchField, 'crni novčanik');
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();

    expect(submittedUri?.queryParameters['query'], 'crni novčanik');
    expect(find.byType(SearchResultsScreen), findsOneWidget);
  });

  testWidgets('a successful login replaces auth with the database home feed', (
    tester,
  ) async {
    final api = LostlyApiService(
      client: MockClient((request) async {
        switch (request.url.path) {
          case '/api/auth/login':
            return _jsonResponse(200, {
              'user': {
                'id': 'user-id',
                'name': 'Alden Camdzic',
                'email': 'alden@example.test',
              },
            });
          case '/api/reports':
            return _jsonResponse(200, {'reports': [], 'count': 0});
          case '/api/matches/summary':
            return _jsonResponse(200, {'count': 0, 'group': ''});
          default:
            return _jsonResponse(404, {'message': 'Not found'});
        }
      }),
    );

    await tester.pumpWidget(MaterialApp(home: LoginScreen(apiService: api)));
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'alden@example.test',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'password123');
    await tester.tap(find.text('Prijavi se'));
    await tester.pumpAndSettle();

    expect(find.text('Izgubljeno i pronađeno'), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
  });

  testWidgets('register screen requires accepting terms before sending data', (
    tester,
  ) async {
    var requestSent = false;
    final api = LostlyApiService(
      client: MockClient((request) async {
        requestSent = true;
        return _jsonResponse(201, {
          'user': {
            'id': 'user-id',
            'name': 'Alden Camdzic',
            'email': 'alden@example.test',
          },
        });
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                await Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => RegisterScreen(apiService: api),
                  ),
                );
              },
              child: const Text('Open register'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open register'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kreiraj račun'));
    await tester.pump();

    expect(requestSent, isFalse);
    expect(
      find.text('Za nastavak prihvatite uslove korištenja.'),
      findsOneWidget,
    );
  });

  testWidgets('a successful registration opens the home feed', (tester) async {
    final api = LostlyApiService(
      client: MockClient((request) async {
        switch (request.url.path) {
          case '/api/auth/register':
            return _jsonResponse(201, {
              'user': {
                'id': 'new-user-id',
                'name': 'Alden Camdzic',
                'email': 'alden@example.test',
              },
            });
          case '/api/reports':
            return _jsonResponse(200, {'reports': [], 'count': 0});
          case '/api/matches/summary':
            return _jsonResponse(200, {'count': 0, 'group': ''});
          default:
            return _jsonResponse(404, {'message': 'Not found'});
        }
      }),
    );

    await tester.pumpWidget(MaterialApp(home: RegisterScreen(apiService: api)));
    await tester.enterText(find.byType(TextFormField).at(0), 'Alden Camdzic');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'alden@example.test',
    );
    await tester.enterText(find.byType(TextFormField).at(2), 'password123');
    await tester.tap(find.byType(CheckboxListTile));
    await tester.tap(find.text('Kreiraj račun'));
    await tester.pumpAndSettle();

    expect(find.text('Izgubljeno i pronađeno'), findsOneWidget);
    expect(find.byType(RegisterScreen), findsNothing);
  });

  testWidgets('search filters load their categories and communities', (
    tester,
  ) async {
    final api = LostlyApiService(
      client: MockClient((request) async {
        switch (request.url.path) {
          case '/api/reports':
            return _jsonResponse(200, {'reports': [], 'count': 0});
          case '/api/categories':
            return _jsonResponse(200, {
              'categories': ['Novčanici i torbe', 'Ključevi'],
            });
          case '/api/groups':
            return _jsonResponse(200, {
              'groups': ['FER 2026'],
            });
          default:
            return _jsonResponse(404, {'message': 'Not found'});
        }
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: SearchResultsScreen(
          api: api,
          user: const LostlyUser(
            id: 'user-id',
            name: 'Alden Camdzic',
            email: 'alden@example.test',
          ),
          query: 'novčanik',
          filters: const SearchFilters(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.tune).first);
    await tester.pumpAndSettle();

    expect(find.text('Filteri'), findsOneWidget);
    expect(find.text('Datum'), findsOneWidget);
    expect(find.text('Zajednica'), findsOneWidget);
    expect(find.text('Novčanici i torbe'), findsOneWidget);
    expect(find.text('FER 2026'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('search filters can clear the selected report status', (
    tester,
  ) async {
    final reportRequests = <Uri>[];
    final api = LostlyApiService(
      client: MockClient((request) async {
        switch (request.url.path) {
          case '/api/reports':
            reportRequests.add(request.url);
            return _jsonResponse(200, {'reports': [], 'count': 0});
          case '/api/categories':
            return _jsonResponse(200, {'categories': []});
          case '/api/groups':
            return _jsonResponse(200, {'groups': []});
          default:
            return _jsonResponse(404, {'message': 'Not found'});
        }
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: SearchResultsScreen(
          api: api,
          user: const LostlyUser(
            id: 'user-id',
            name: 'Alden Camdzic',
            email: 'alden@example.test',
          ),
          query: '',
          filters: const SearchFilters(status: 'LOST'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(reportRequests.last.queryParameters['status'], 'LOST');

    await tester.tap(find.byIcon(Icons.tune).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sve'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Prikaži 0 rezultata'));
    await tester.pumpAndSettle();

    expect(reportRequests.last.queryParameters.containsKey('status'), isFalse);
  });
}

http.Response _jsonResponse(int statusCode, Map<String, Object?> body) =>
    http.Response(
      jsonEncode(body),
      statusCode,
      headers: {'content-type': 'application/json'},
    );
