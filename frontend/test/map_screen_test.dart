import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:lostly/app/language.dart';
import 'package:lostly/models/lostly_settings.dart';
import 'package:lostly/models/lostly_user.dart';
import 'package:lostly/screens/home_screen.dart';
import 'package:lostly/screens/item_details_screen.dart';
import 'package:lostly/screens/map_screen.dart';
import 'package:lostly/services/lostly_api_service.dart';

import 'support/memory_local_state_storage.dart';

void main() {
  test('Location allowed once is reused without new lookups', () async {
    final calls = <(bool, bool)>[];
    const next = LatLng(44.54, 18.67);
    final api = LostlyApiService(
      localStateStorage: MemoryLocalStateStorage(),
      deviceLocation: ({required allowed, requestPermission = false}) async {
        calls.add((allowed, requestPermission));
        return next;
      },
    );
    api.preferences.value = const LostlySettings(locationMode: 'never');

    expect(await api.locate(), isNull);
    expect(calls, isEmpty);

    expect(await api.locate(requestPermission: true), next);
    expect(api.searchLocation, next);
    // Taps within a minute reuse the position without a new lookup.
    expect(await api.locate(requestPermission: true), next);
    expect(calls, hasLength(1));
  });

  testWidgets('Home fits distant coordinate pins and opens shared reports', (
    tester,
  ) async {
    final reportQueries = <Map<String, String>>[];
    final reports = [
      for (final (id, title, type) in [
        ('1', 'Lost keys', 'LOST'),
        ('2', 'Found keys', 'FOUND'),
      ])
        {
          'id': id,
          'title': title,
          'type': type,
          'category': 'Keys',
          'createdAt': '2026-12-10T00:00:00Z',
          'reporter': 'Reporter',
          'latitude': 44.54,
          'longitude': 18.67,
        },
    ];
    final api = LostlyApiService(
      localStateStorage: MemoryLocalStateStorage(),
      deviceLocation: ({required allowed, requestPermission = false}) async =>
          const LatLng(44.54, 18.67),
      client: MockClient((request) async {
        final data = switch (request.url.path) {
          '/api/reports' => () {
            reportQueries.add(request.url.queryParameters);
            return {'reports': reports};
          }(),
          '/api/events' => {'events': []},
          '/api/matches/summary' => {'count': 0, 'group': ''},
          '/api/conversations/unread' => {'count': 0},
          '/api/reports/2' => {'report': reports[1]},
          _ => throw StateError('Unexpected request: ${request.url}'),
        };
        return http.Response(jsonEncode(data), 200);
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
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
    expect(find.text('0 possible matches'), findsOneWidget);
    await tester.tap(find.text('Map'));
    await tester.pumpAndSettle();

    expect(reportQueries, [isEmpty, isEmpty]);
    final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
    expect(
      map.mapController!.camera.visibleBounds.contains(
        const LatLng(44.54, 18.67),
      ),
      isTrue,
    );
    expect(find.byType(MapScreen), findsOneWidget);
    await tester.tap(find.byTooltip('2 reports at this location'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Found keys'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<ItemDetailsScreen>(find.byType(ItemDetailsScreen))
          .report
          .id,
      '2',
    );
  });
}
