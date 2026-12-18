import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lostly/app/language.dart';
import 'package:lostly/screens/admin_security_screen.dart';
import 'package:lostly/screens/incident_receipt.dart';
import 'package:lostly/screens/notifications_screen.dart';
import 'package:lostly/services/lostly_api_service.dart';
import 'package:lostly/theme/theme.dart';

const _id = 'a61cb8cf-8c24-4819-a4de-799a79fe9a2c';
const _reportId = 'b61cb8cf-8c24-4819-a4de-799a79fe9a2d';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Future<void> _pump(
  WidgetTester tester,
  Widget Function(BuildContext) open,
) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    MaterialApp(
      theme: LostlyTheme.light,
      builder: (_, child) => LostlyLanguageScope(language: 'en', child: child!),
      home: Scaffold(body: Builder(builder: open)),
    ),
  );
}

void main() {
  final openers = <String, Widget Function(BuildContext, LostlyApiService)>{
    'directly': (context, api) => TextButton(
      onPressed: () => openIncidentReceipt(context, api, _id),
      child: const Text('open'),
    ),
    'from notifications': (_, api) => NotificationsScreen(apiService: api),
    'from my safety reports': (context, api) => TextButton(
      onPressed: () => openSafetyReports(context, api),
      child: const Text('open'),
    ),
  };
  for (final MapEntry(key: from, value: opener) in openers.entries) {
    testWidgets('user opens an information request $from and replies', (
      tester,
    ) async {
      await _userReplies(tester, opener);
    });
  }

  testWidgets('admin opens a security report and requests information', (
    tester,
  ) async {
    Map<String, dynamic>? action;
    final incident = {
      'id': _id,
      'title': 'Black wallet',
      'type': 'POTENTIAL_THEFT',
      'description': 'Asked for money first.',
      'location': 'Ferhadija',
      'occurredAt': '2026-12-17 09:00:00+00',
      'createdAt': '2026-12-18 10:00:00.123456+00',
      'status': 'OPEN',
      'reportId': _reportId,
      'reportType': 'FOUND',
      'category': null,
      'reporter': 'Amra',
      'city': null,
      'latitude': null,
      'longitude': null,
      'photos': <String>[],
      'author': 'Emir',
      'authorId': _reportId,
      'reportStatus': 'OPEN',
      'photoCount': 0,
      'priorCount': 1,
      'priorRejected': 0,
      'infoRequest': null,
      'infoReply': null,
      'infoRepliedAt': null,
    };
    final api = LostlyApiService(
      client: MockClient((request) async {
        if (request.method == 'POST') {
          action = jsonDecode(request.body) as Map<String, dynamic>;
          return _json({'updated': true});
        }
        return request.url.path.endsWith('/admin/incidents')
            ? _json({
                'incidents': [incident],
              })
            : _json({'incident': incident});
      }),
    );
    await _pump(tester, (_) => AdminSecurityScreen(api: api));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Black wallet'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Request information'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Which street exactly?');
    await tester.pump();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(action, {
      'action': 'request_info',
      'reason': 'Which street exactly?',
    });
  });
}

Future<void> _userReplies(
  WidgetTester tester,
  Widget Function(BuildContext, LostlyApiService) opener,
) async {
  String? reply;
  final api = LostlyApiService(
    client: MockClient((request) async {
      final path = request.url.path;
      if (path.endsWith('/users/me/notifications')) {
        return _json({
          'notifications': [
            {
              'id': 'incident:$_reportId',
              'kind': 'incident',
              'reportId': null,
              'incidentId': _id,
              'title': 'Potrebni su dodatni podaci.',
              'body': 'Which street exactly?',
              'createdAt': '2026-12-18T10:05:00.000Z',
              'unread': true,
            },
          ],
        });
      }
      if (request.method == 'POST') {
        expect(path, endsWith('/incidents/$_id/reply'));
        reply = (jsonDecode(request.body) as Map)['message'] as String;
        return _json({'replied': true});
      }
      final incident = {
        'id': _id,
        'title': 'Black wallet',
        'type': 'POTENTIAL_THEFT',
        'description': 'Asked for money first.',
        'location': 'Ferhadija',
        'occurredAt': null,
        'createdAt': '2026-12-18T10:00:00.000Z',
        'status': reply == null ? 'NEEDS_INFO' : 'OPEN',
        'reportId': _reportId,
        'reportType': 'FOUND',
        'category': null,
        'reporter': 'Amra',
        'city': null,
        'latitude': null,
        'longitude': null,
        'photos': <String>[],
        'infoRequest':
            'Which street exactly? ${'Please describe the place. ' * 60}',
        'infoReply': reply,
        'infoRepliedAt': null,
      };
      return _json(
        path.endsWith('/incidents')
            ? {
                'incidents': [incident],
              }
            : incident,
      );
    }),
  );
  await _pump(tester, (context) => opener(context, api));
  await tester.pumpAndSettle();
  if (find.text('open').evaluate().isNotEmpty) {
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }
  if (find.text('Reply').evaluate().isEmpty) {
    await tester.tap(
      find
          .textContaining(RegExp('Black wallet, PRN|information requested'))
          .first,
    );
    await tester.pumpAndSettle();
  }
  expect(tester.takeException(), isNull);
  expect(find.textContaining('Which street exactly?'), findsWidgets);

  await tester.scrollUntilVisible(find.text('Reply'), 300);
  await tester.tap(find.text('Reply'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), 'Ferhadija 12');
  await tester.pump();
  await tester.tap(find.text('Confirm'));
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
  expect(reply, 'Ferhadija 12');
  expect(find.text('Reply'), findsNothing);
}
