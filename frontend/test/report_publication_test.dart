import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:lostly/app/language.dart';
import 'package:lostly/screens/report_item_screen.dart';
import 'package:lostly/services/lostly_api_service.dart';
import 'package:lostly/theme/theme.dart';

void main() {
  testWidgets('report wizard validates, edits review, and publishes once', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 920);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final publications = <Map<String, dynamic>>[];
    var locationRequests = 0;
    final api = LostlyApiService(
      deviceLocation: ({required allowed, requestPermission = false}) async {
        expect(allowed, isTrue);
        expect(requestPermission, isTrue);
        locationRequests++;
        return const LatLng(43.85, 18.42);
      },
      client: MockClient((request) async {
        final data = switch (request.url.path) {
          '/api/categories' => {
            'categories': ['Ključevi'],
          },
          '/api/reports/publication-options' => {'destinations': []},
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
        home: ReportItemScreen(api: api),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('What happened?'), findsOneWidget);
    await tester.tap(find.text('I found something'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a name and select a category.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Car keys');
    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ključevi').hitTestable().last);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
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
    await tester.pumpAndSettle();
    expect(find.text('Report published'), findsOneWidget);
    expect(publications.single['type'], 'FOUND');
    expect(publications.single['title'], 'Car keys');
    expect(publications.single['location'], 'Baščaršija');
    expect(publications.single['latitude'], closeTo(43.85, .00001));
    expect(publications.single['longitude'], closeTo(18.42, .00001));
    expect(locationRequests, 1);
  });
}
