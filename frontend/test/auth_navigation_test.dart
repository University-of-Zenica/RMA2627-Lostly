import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lostly/models/lostly_user.dart';
import 'package:lostly/app/language.dart';
import 'package:lostly/theme/theme.dart';
import 'package:lostly/screens/edit_profile_screen.dart';
import 'package:lostly/screens/home_screen.dart';
import 'package:lostly/screens/login_screen.dart';
import 'package:lostly/screens/register_screen.dart';
import 'package:lostly/screens/settings_screen.dart';
import 'package:lostly/services/lostly_api_service.dart';

import 'helpers/memory_auth_storage.dart';
import 'support/memory_local_state_storage.dart';

void main() {
  test('authenticated profile and report requests include the JWT', () async {
    final requests = <http.Request>[];
    final api = LostlyApiService(
      authStorage: MemoryAuthStorage(),
      client: MockClient((request) async {
        requests.add(request);
        switch (request.url.path) {
          case '/api/auth/login':
            return _jsonResponse(200, {
              'token': 'signed.jwt.token',
              'user': {
                'id': 'user-id',
                'name': 'Alden Camdzic',
                'email': 'alden@example.test',
              },
            });
          case '/api/users/me/reports':
            return _jsonResponse(200, {'reports': []});
          case '/api/users/me/summary':
            return _jsonResponse(200, {
              'communities': 2,
              'incidents': 1,
              'returned': 1,
            });
          case '/api/reports/report-id/matches':
            return _jsonResponse(200, {'matches': []});
          case '/api/users/me':
            return _jsonResponse(200, {
              'user': {
                'id': 'user-id',
                'name': 'Updated Name',
                'email': 'alden@example.test',
              },
            });
          default:
            return _jsonResponse(200, {'updated': true});
        }
      }),
    );

    await api.login(email: 'alden@example.test', password: 'password123');
    await api.getMyReports();
    await api.getProfileSummary();
    await api.getReportMatches('report-id');
    await api.updateProfile(name: 'Updated Name', phone: null, city: null);
    await api.closeReport(reportId: 'report-id', reason: 'FOUND_MYSELF');
    await api.flagPotentialTheft('report-id');
    await api.updateReport(
      reportId: 'report-id',
      title: 'Updated report',
      description: null,
      location: null,
    );

    expect(requests.first.headers['authorization'], isNull);
    expect(
      requests
          .skip(1)
          .every(
            (request) =>
                request.headers['authorization'] == 'Bearer signed.jwt.token',
          ),
      isTrue,
    );
    expect(requests[5].url.path, '/api/reports/report-id/close');
    expect(jsonDecode(requests[5].body), {'reason': 'FOUND_MYSELF'});
    expect(requests[7].method, 'PATCH');
  });

  test('profile, password, and settings updates use authenticated endpoints', () async {
    final storage = MemoryAuthStorage()
      ..value =
          '{"token":"session-token","user":{"id":"user-id","name":"Alden Camdzic","email":"alden@example.test"}}';
    final requests = <http.Request>[];
    final settings = <String, Object?>{
      'notifyMatches': true,
      'notifyMessages': false,
      'notifyRequestStatus': true,
      'notifyNearbyItems': false,
      'locationMode': 'while_using',
      'themeMode': 'system',
      'language': 'bs',
    };
    final api = LostlyApiService(
      authStorage: storage,
      client: MockClient((request) async {
        requests.add(request);
        if (request.url.path == '/api/users/me') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          return _jsonResponse(200, {
            'user': {
              'id': 'user-id',
              'name': body['name'],
              'email': 'alden@example.test',
              'phone': body['phone'],
              'city': body['city'],
            },
          });
        }
        if (request.url.path == '/api/users/me/settings') {
          if (request.method == 'PATCH') {
            settings.addAll(jsonDecode(request.body) as Map<String, Object?>);
          }
          return _jsonResponse(200, {'settings': settings});
        }
        return _jsonResponse(200, {'message': 'Updated'});
      }),
    );
    await api.restoreSession();

    final user = await api.updateProfile(
      name: 'Updated Name',
      phone: '+387 61 234 567',
      city: 'Zenica',
    );
    final loadedSettings = await api.getSettings();
    await api.updateSettings(loadedSettings.copyWith(notifyMessages: true));
    await api.changePassword(
      currentPassword: 'old-password',
      newPassword: 'new-password',
    );

    expect(user.phone, '+387 61 234 567');
    expect(user.city, 'Zenica');
    expect(jsonDecode(requests[0].body), {
      'name': 'Updated Name',
      'phone': '+387 61 234 567',
      'city': 'Zenica',
    });
    expect(requests[0].headers['authorization'], 'Bearer session-token');
    expect(requests[2].url.path, '/api/users/me/settings');
    expect(
      (jsonDecode(requests[2].body) as Map<String, dynamic>)['notifyMessages'],
      isTrue,
    );
    expect(requests[3].url.path, '/api/users/me/password');
  });

  test('logout clears the saved session and in-memory token', () async {
    final storage = MemoryAuthStorage()
      ..value =
          '{"token":"session-token","user":{"id":"user-id","name":"Alden Camdzic","email":"alden@example.test"}}';
    final requests = <http.Request>[];
    final api = LostlyApiService(
      authStorage: storage,
      client: MockClient((request) async {
        requests.add(request);
        return _jsonResponse(200, {'reports': []});
      }),
    );
    await api.restoreSession();

    await api.logout();
    await api.getMyReports();

    expect(await storage.read(), isNull);
    expect(requests.single.headers['authorization'], isNull);
  });

  test('a rejected password change does not clear an authenticated session', () async {
    final storage = MemoryAuthStorage()
      ..value =
          '{"token":"session-token","user":{"id":"user-id","name":"Alden Camdzic","email":"alden@example.test"}}';
    final requests = <http.Request>[];
    final api = LostlyApiService(
      authStorage: storage,
      client: MockClient((request) async {
        requests.add(request);
        if (request.url.path == '/api/users/me/password') {
          return _jsonResponse(422, {
            'message': 'Trenutna lozinka nije ispravna.',
          });
        }
        return _jsonResponse(200, {'reports': []});
      }),
    );
    await api.restoreSession();

    await expectLater(
      api.changePassword(
        currentPassword: 'wrong-password',
        newPassword: 'new-password',
      ),
      throwsA(isA<LostlyApiException>()),
    );
    await api.getMyReports();

    expect(await storage.read(), isNotNull);
    expect(requests.last.headers['authorization'], 'Bearer session-token');
  });

  test('search filters are sent to the reports API', () async {
    late Uri requestUri;
    final api = LostlyApiService(
      localStateStorage: MemoryLocalStateStorage(),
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

  test('community filter sends the selected membership id', () async {
    late Uri requestUri;
    final api = LostlyApiService(
      localStateStorage: MemoryLocalStateStorage(),
      client: MockClient((request) async {
        requestUri = request.url;
        return _jsonResponse(200, {'reports': []});
      }),
    );
    const filters = SearchFilters(
      communityId: 'c0ffee00-0000-4000-8000-000000000001',
      communityName: 'FER 2026',
      radiusKm: null,
    );
    await filters.search(api, '');

    expect(requestUri.queryParameters, {
      'community_id': 'c0ffee00-0000-4000-8000-000000000001',
    });
    expect(filters.copyWith(clearCommunity: true).communityId, isNull);
  });

  test('custom date and membership filters use the same request for count and results', () async {
    final requests = <Uri>[];
    final api = LostlyApiService(
      localStateStorage: MemoryLocalStateStorage(),
      client: MockClient((request) async {
        requests.add(request.url);
        return _jsonResponse(200, {'reports': []});
      }),
    );
    final range = DateTimeRange(
      start: DateTime(2026, 11, 28),
      end: DateTime(2026, 11, 30),
    );
    final filters = const SearchFilters(
      daysBack: 7,
      myGroups: true,
    ).copyWith(dates: range, clearRadius: true);
    await filters.search(api, 'wallet');
    await filters.search(api, 'wallet', oldest: true);
    final expected = {
      'query': 'wallet',
      'my_groups': 'true',
      'from': range.start.toUtc().toIso8601String(),
      'until': DateTime(2026, 12, 1).toUtc().toIso8601String(),
    };
    expect(requests.first.queryParameters, expected);
    expect(requests.last.queryParameters, {...expected, 'sort': 'oldest'});
  });

  for (final english in [false, true]) {
    for (final dark in [false, true]) {
      testWidgets(
        'a home card opens item details (English: $english, dark: $dark)',
        (tester) async {
          final api = LostlyApiService(
            localStateStorage: MemoryLocalStateStorage(),
            client: MockClient((request) async {
              return switch (request.url.path) {
                '/api/reports' => _jsonResponse(200, {
                  'reports': [
                    {
                      'id': 'wallet',
                      'title': 'Test wallet',
                      'type': 'FOUND',
                      'createdAt': '2026-12-07T10:00:00Z',
                      'category': 'Novčanici i torbe',
                      'reporter': 'Tarik',
                      'description': 'Leather with stitching',
                    },
                  ],
                }),
                '/api/reports/wallet' => _jsonResponse(200, {
                  'photos': [],
                  'colors': ['brown'],
                  'isMine': false,
                  'memberSince': 2025,
                  'returned': 5,
                  'hasPrivateDetail': true,
                }),
                '/api/matches/summary' => _jsonResponse(200, {
                  'count': 0,
                  'group': '',
                }),
                _ => _jsonResponse(200, {'count': 0, 'notifications': []}),
              };
            }),
          );
          await tester.pumpWidget(
            MaterialApp(
              theme: dark ? LostlyTheme.dark : LostlyTheme.light,
              builder: (_, child) => LostlyLanguageScope(
                language: english ? 'en' : 'bs',
                child: child!,
              ),
              home: HomeScreen(
                user: const LostlyUser(
                  id: 'viewer',
                  name: 'Viewer',
                  email: 'viewer@example.test',
                ),
                apiService: api,
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Test wallet'));
          await tester.tap(find.text('Test wallet'));
          await tester.pumpAndSettle();
          expect(
            find.text(english ? 'This is mine' : 'Ovo je moje'),
            findsOneWidget,
          );
          expect(find.text(english ? 'Brown' : 'Smeđa'), findsOneWidget);
          expect(
            find.byTooltip(english ? 'Share report' : 'Podijeli prijavu'),
            findsOneWidget,
          );
          await tester.tap(find.byIcon(Icons.more_vert));
          await tester.pumpAndSettle();
          expect(
            find.text(english ? 'Copy report code' : 'Kopiraj šifru'),
            findsOneWidget,
          );
          await tester.tap(
            find.text(english ? 'Report a problem' : 'Prijavi problem'),
          );
          await tester.pumpAndSettle();
          expect(
            find.text(english ? 'Suspected theft' : 'Sumnja na krađu'),
            findsOneWidget,
          );
          await tester.tapAt(const Offset(10, 10));
          await tester.pumpAndSettle();
          expect(
            find.text(english ? 'Member since 2025' : 'Član od 2025.'),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
  testWidgets('home search has no border and the search icon submits query', (
    tester,
  ) async {
    Uri? submittedUri;
    final api = LostlyApiService(
      localStateStorage: MemoryLocalStateStorage(),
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

  testWidgets('the centralized profile destination opens the profile screen', (
    tester,
  ) async {
    final api = LostlyApiService(
      localStateStorage: MemoryLocalStateStorage(),
      client: MockClient((request) async {
        switch (request.url.path) {
          case '/api/reports':
            return _jsonResponse(200, {'reports': [], 'count': 0});
          case '/api/matches/summary':
            return _jsonResponse(200, {'count': 0, 'group': ''});
          case '/api/users/me/reports':
            return _jsonResponse(200, {'reports': []});
          case '/api/users/me/summary':
            return _jsonResponse(200, {
              'communities': 0,
              'incidents': 0,
              'returned': 0,
            });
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
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();

    expect(find.text('Alden Camdzic'), findsOneWidget);
    expect(find.text('Uredi profil'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('edit profile saves name, phone, and city', (tester) async {
    late Map<String, dynamic> savedProfile;
    final api = LostlyApiService(
      client: MockClient((request) async {
        savedProfile = jsonDecode(request.body) as Map<String, dynamic>;
        return _jsonResponse(200, {
          'user': {
            'id': 'user-id',
            'name': savedProfile['name'],
            'email': 'alden@example.test',
            'phone': savedProfile['phone'],
            'city': savedProfile['city'],
          },
        });
      }),
    );
    const user = LostlyUser(
      id: 'user-id',
      name: 'Alden Camdzic',
      email: 'alden@example.test',
      city: 'Sarajevo',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        EditProfileScreen(user: user, apiService: api),
                  ),
                ),
                child: const Text('Open profile editor'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open profile editor'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Amra Hodžić');
    await tester.enterText(find.byType(TextField).last, '+387 61 234 567');
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Sačuvaj promjene'));
    await tester.tap(find.text('Sačuvaj promjene'));
    await tester.pumpAndSettle();

    expect(savedProfile, {
      'name': 'Amra Hodžić',
      'phone': '+387 61 234 567',
      'city': 'Sarajevo',
    });
    expect(find.text('Open profile editor'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('settings persist switches and logout returns to welcome', (
    tester,
  ) async {
    final storage = MemoryAuthStorage()
      ..value =
          '{"token":"session-token","user":{"id":"user-id","name":"Alden Camdzic","email":"alden@example.test"}}';
    final settings = <String, Object?>{
      'notifyMatches': true,
      'notifyMessages': true,
      'notifyRequestStatus': true,
      'notifyNearbyItems': false,
      'locationMode': 'while_using',
      'themeMode': 'system',
      'language': 'bs',
    };
    final requests = <http.Request>[];
    final api = LostlyApiService(
      authStorage: storage,
      client: MockClient((request) async {
        requests.add(request);
        if (request.url.path == '/api/users/me/settings') {
          if (request.method == 'PATCH') {
            settings
              ..clear()
              ..addAll(jsonDecode(request.body) as Map<String, Object?>);
          }
          return _jsonResponse(200, {'settings': settings});
        }
        return _jsonResponse(200, {'reports': []});
      }),
    );
    await api.restoreSession();

    await tester.pumpWidget(MaterialApp(home: SettingsScreen(apiService: api)));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(settings['notifyMatches'], isFalse);

    await tester.drag(find.byType(ListView), const Offset(0, -650));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Odjavi se').first);
    await tester.tap(find.text('Odjavi se'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Odjavi se').last);
    await tester.pumpAndSettle();

    expect(await storage.read(), isNull);
    expect(find.text('Kreiraj račun'), findsOneWidget);
    expect(
      requests.where((request) => request.method == 'PATCH'),
      hasLength(1),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a profile report can be closed and moves to closed history', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var closed = false;
    String? closeReason;
    final api = LostlyApiService(
      localStateStorage: MemoryLocalStateStorage(),
      client: MockClient((request) async {
        switch (request.url.path) {
          case '/api/reports':
            return _jsonResponse(200, {'reports': [], 'count': 0});
          case '/api/matches/summary':
            return _jsonResponse(200, {'count': 0, 'group': ''});
          case '/api/users/me/reports':
            return _jsonResponse(200, {
              'reports': [
                {
                  'id': '00000000-0000-4000-8000-000000000401',
                  'title': 'Crni kožni novčanik',
                  'description': 'Opis predmeta',
                  'type': 'LOST',
                  'createdAt': DateTime.now().toIso8601String(),
                  'location': 'Baščaršija',
                  'category': 'Novčanici i torbe',
                  'group': null,
                  'reporter': 'Alden Camdzic',
                  'photoUrl': null,
                  'status': closed ? 'CLOSED' : 'OPEN',
                  'closedReason': closed ? closeReason : null,
                },
              ],
            });
          case '/api/users/me/summary':
            return _jsonResponse(200, {
              'communities': 0,
              'incidents': 0,
              'returned': closed && closeReason == 'RETURNED_THROUGH_LOSTLY'
                  ? 1
                  : 0,
            });
          case '/api/reports/00000000-0000-4000-8000-000000000401/matches':
            return _jsonResponse(200, {'matches': []});
          case '/api/reports/00000000-0000-4000-8000-000000000401/close':
            closed = true;
            closeReason = jsonDecode(request.body)['reason'] as String;
            return _jsonResponse(200, {
              'status': 'CLOSED',
              'closedReason': closeReason,
            });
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
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Crni kožni novčanik'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Zatvori prijavu').first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Pronašao/la sam ga sam/a'));
    await tester.tap(find.text('Zatvori prijavu').last);
    await tester.pumpAndSettle();

    expect(find.text('Zatvorene 1'), findsOneWidget);
    expect(find.text('Vraćen'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a successful login replaces auth with the database home feed', (
    tester,
  ) async {
    final api = LostlyApiService(
      authStorage: MemoryAuthStorage(),
      localStateStorage: MemoryLocalStateStorage(),
      client: MockClient((request) async {
        switch (request.url.path) {
          case '/api/auth/login':
            return _jsonResponse(200, {
              'token': 'test.jwt.token',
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
    expect(
      ModalRoute.of(tester.element(find.byType(HomeScreen)))!.settings.name,
      isNull,
    );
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

  test(
    'a saved login can be restored and reused for authenticated requests',
    () async {
      final storage = MemoryAuthStorage();
      final requests = <http.Request>[];
      final api = LostlyApiService(
        authStorage: storage,
        client: MockClient((request) async {
          requests.add(request);
          if (request.url.path == '/api/auth/login') {
            return _jsonResponse(200, {
              'token': 'saved.jwt.token',
              'user': {
                'id': 'user-id',
                'name': 'Alden Camdzic',
                'email': 'alden@example.test',
              },
            });
          }
          return _jsonResponse(200, {'reports': []});
        }),
      );

      await api.login(email: 'alden@example.test', password: 'password123');

      final restoredApi = LostlyApiService(
        authStorage: storage,
        client: MockClient((request) async {
          requests.add(request);
          return _jsonResponse(200, {'reports': []});
        }),
      );
      final user = await restoredApi.restoreSession();
      await restoredApi.getMyReports();

      expect(user?.name, 'Alden Camdzic');
      expect(requests.last.headers['authorization'], 'Bearer saved.jwt.token');
    },
  );

  test('an expired session is cleared when the API rejects its token', () async {
    final storage = MemoryAuthStorage()
      ..value =
          '{"token":"expired.jwt.token","user":{"id":"user-id","name":"Alden Camdzic","email":"alden@example.test"}}';
    final api = LostlyApiService(
      authStorage: storage,
      client: MockClient(
        (_) async => _jsonResponse(401, {'message': 'Unauthorized'}),
      ),
    );

    await api.restoreSession();
    await expectLater(api.getMyReports(), throwsA(isA<LostlyApiException>()));

    expect(await storage.read(), isNull);
  });

  testWidgets('a successful registration opens the home feed', (tester) async {
    final api = LostlyApiService(
      authStorage: MemoryAuthStorage(),
      localStateStorage: MemoryLocalStateStorage(),
      client: MockClient((request) async {
        switch (request.url.path) {
          case '/api/auth/register':
            return _jsonResponse(201, {
              'token': 'test.jwt.token',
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

  for (final dark in [false, true]) {
    testWidgets('selected search filter contrast (dark: $dark)', (
      tester,
    ) async {
      final api = LostlyApiService(
        authStorage: MemoryAuthStorage(),
        localStateStorage: MemoryLocalStateStorage(),
        client: MockClient((request) async {
          switch (request.url.path) {
            case '/api/reports':
              return _jsonResponse(200, {'reports': [], 'count': 0});
            case '/api/categories':
              return _jsonResponse(200, {
                'categories': ['Novčanici i torbe', 'Ključevi'],
              });
            case '/api/communities/my':
              return _jsonResponse(200, {
                'communities': [
                  {
                    'id': 'c0ffee00-0000-4000-8000-000000000001',
                    'code': 'FER2026',
                    'name': 'FER 2026',
                    'category': 'university',
                    'visibility': 'private',
                    'membershipRole': 'member',
                  },
                ],
              });
            default:
              return _jsonResponse(404, {'message': 'Not found'});
          }
        }),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: dark ? LostlyTheme.dark : LostlyTheme.light,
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
      final fill = dark ? Colors.white : Colors.black;
      final ink = dark ? Colors.black : Colors.white;
      final sheet = find.byType(BottomSheet);
      final segmented = tester.widget<SegmentedButton<String?>>(
        find.byType(SegmentedButton<String?>),
      );
      expect(
        segmented.style!.backgroundColor!.resolve({WidgetState.selected}),
        fill,
      );
      expect(
        ChipTheme.of(tester.element(find.byType(FilterChip).first))
            .selectedColor,
        fill,
      );
      for (final label in ['Izgubljeno', 'Novčanici i torbe', 'Danas']) {
        final choice = find.descendant(of: sheet, matching: find.text(label));
        await tester.ensureVisible(choice);
        await tester.tap(choice);
        await tester.pumpAndSettle();
        final rendered = find.descendant(
          of: choice,
          matching: find.byType(RichText),
        );
        expect(
          tester.widget<RichText>(rendered).text.style?.color,
          ink,
          reason: label,
        );
      }
      await tester.scrollUntilVisible(
        find.text('FER 2026'),
        100,
        scrollable: find
            .descendant(
              of: find.byType(BottomSheet),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('FER 2026'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('search filters can clear the selected report status', (
    tester,
  ) async {
    final reportRequests = <Uri>[];
    final api = LostlyApiService(
      localStateStorage: MemoryLocalStateStorage(),
      client: MockClient((request) async {
        switch (request.url.path) {
          case '/api/reports':
            reportRequests.add(request.url);
            return _jsonResponse(200, {'reports': [], 'count': 0});
          case '/api/categories':
            return _jsonResponse(200, {'categories': []});
          case '/api/communities/my':
            return _jsonResponse(200, {'communities': []});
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
    await tester.tap(find.text('2 km'));
    await tester.pumpAndSettle();
    expect(
      reportRequests.last.queryParameters.containsKey('radius_km'),
      isFalse,
    );
    expect(
      reportRequests.last.queryParameters.containsKey('latitude'),
      isFalse,
    );
  });
}

http.Response _jsonResponse(int statusCode, Map<String, Object?> body) =>
    http.Response(
      jsonEncode(body),
      statusCode,
      headers: {'content-type': 'application/json'},
    );
