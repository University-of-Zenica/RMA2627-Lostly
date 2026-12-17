import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lostly/app/language.dart';
import 'package:lostly/models/community.dart';
import 'package:lostly/models/lostly_user.dart';
import 'package:lostly/screens/communities_screen.dart';
import 'package:lostly/screens/community_detail_screen.dart';
import 'package:lostly/services/lostly_api_service.dart';
import 'package:lostly/theme/theme.dart';

void main() {
  for (final (language, dark, width) in [
    ('bs', false, 320.0),
    ('bs', true, 800.0),
    ('en', false, 800.0),
    ('en', true, 320.0),
  ]) {
    testWidgets('joins and leaves a community in $language at width $width', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var isMember = false;
      final calls = <String>[];
      final api = LostlyApiService(
        client: MockClient((request) async {
          final route = '${request.method} ${request.url.path}';
          calls.add(route);
          switch (route) {
            case 'GET /api/communities/one':
              return http.Response(
                jsonEncode({
                  'community': {
                    'id': 'one',
                    'code': 'ZAJ-ONE',
                    'name': 'Community for lost and found items',
                    'category': 'university',
                    'visibility': 'public',
                    'membershipRole': isMember ? 'admin' : null,
                  },
                }),
                200,
              );
            case 'POST /api/communities/join':
              expect(jsonDecode(request.body), {'community_id': 'one'});
              isMember = true;
              return http.Response('{"communityId":"one"}', 200);
            case 'DELETE /api/communities/one/membership':
              isMember = false;
              return http.Response('', 204);
          }
          throw StateError('Unexpected request $route');
        }),
      );
      await tester.pumpWidget(
        LostlyLanguageScope(
          language: language,
          child: MaterialApp(
            theme: dark ? LostlyTheme.dark : LostlyTheme.light,
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => CommunityDetailScreen(
                        communityId: 'one',
                        api: api,
                        user: const LostlyUser(
                          id: 'me',
                          name: 'User',
                          email: '',
                        ),
                      ),
                    ),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(language == 'en' ? 'Join' : 'Pridruži se'));
      await tester.pumpAndSettle();
      expect(
        find.text(language == 'en' ? 'Report in group' : 'Prijavi u grupi'),
        findsOneWidget,
      );
      final inviteLabel = find
          .text(language == 'en' ? 'Invite' : 'Pozovi')
          .last;
      expect(tester.widget<Text>(inviteLabel).maxLines, 1);
      expect(inviteLabel.hitTestable(), findsOneWidget);
      await tester.tap(find.byType(PopupMenuButton<String>));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(language == 'en' ? 'Leave community' : 'Napusti zajednicu'),
      );
      await tester.pumpAndSettle();

      expect(isMember, isFalse);
      expect(find.text('Open'), findsOneWidget);
      expect(calls, contains('DELETE /api/communities/one/membership'));
      expect(tester.takeException(), isNull);
    });
  }

  for (final (width, height, textScale) in [
    (320.0, 560.0, 1.8),
    (1200.0, 680.0, 1.0),
  ]) {
    testWidgets('community list and forms fit a ${width.toInt()}px viewport', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, height);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final api = LostlyApiService(
        client: MockClient(
          (request) async => http.Response(
            jsonEncode(switch (request.url.path) {
              '/api/communities/my' => {
                'communities': [
                  {
                    'id': 'one',
                    'code': 'ZAJ-ONE',
                    'name': 'Community for lost and found items',
                    'category': 'university',
                    'visibility': 'private',
                    'activeItemCount': 12,
                    'matchCount': 1,
                  },
                ],
              },
              '/api/conversations/unread' => {'count': 0},
              _ => throw StateError('Unexpected request ${request.url.path}'),
            }),
            200,
          ),
        ),
      );
      await tester.pumpWidget(
        LostlyLanguageScope(
          language: 'en',
          child: MaterialApp(
            theme: LostlyTheme.dark,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
            home: CommunitiesScreen(
              api: api,
              user: const LostlyUser(id: 'me', name: 'User', email: ''),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final card = find.byType(CommunityPassCard);
      expect(card, findsOneWidget);
      expect(tester.getSize(card).width, lessThanOrEqualTo(720));
      expect(tester.getCenter(card).dx, closeTo(width / 2, 1));

      await tester.tap(find.text('New community'));
      await tester.pumpAndSettle();
      expect(find.text('Create community').hitTestable(), findsOneWidget);
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Enter code or scan QR'));
      await tester.pumpAndSettle();
      expect(find.text('Scan QR code').hitTestable(), findsOneWidget);
    });
  }

  testWidgets('community event uses a side-by-side landscape layout', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 360);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      LostlyLanguageScope(
        language: 'en',
        child: MaterialApp(
          home: CommunityLiveEventScreen(
            community: const CommunitySummary(
              id: 'one',
              code: 'ZAJ-ONE',
              name: 'Community',
              category: 'university',
              visibility: 'public',
            ),
            event: CommunityEvent(
              id: 'event',
              title: 'Community event',
              startsAt: DateTime(2026, 12, 18),
              endsAt: DateTime(2026, 12, 19),
            ),
            api: LostlyApiService(),
            canReport: true,
          ),
        ),
      ),
    );
    await tester.pump();
    final map = tester.getRect(find.byType(FlutterMap));
    final title = tester.getRect(find.text('Community event'));
    expect(map.right, lessThan(title.left));
    expect(find.text('Report at event').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
