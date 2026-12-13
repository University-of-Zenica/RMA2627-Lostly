import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lostly/services/lostly_api_service.dart';

import 'support/memory_local_state_storage.dart';

void main() {
  test('report lists fall back to the last local copy when offline', () async {
    var offline = false;
    final storage = MemoryLocalStateStorage();
    final api = LostlyApiService(
      localStateStorage: storage,
      client: MockClient((_) async {
        if (offline) throw const SocketException('No connection');
        return http.Response(
          jsonEncode({
            'reports': [
              {
                'id': 'report-1',
                'title': 'Crni novčanik',
                'type': 'LOST',
                'category': 'Novčanici i torbe',
                'createdAt': '2026-03-01T10:00:00Z',
                'reporter': 'Amra',
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final online = await api.getReports();
    expect(online.single.title, 'Crni novčanik');
    offline = true;

    final cached = await api.getReports();
    expect(cached.single.id, online.single.id);
    expect(api.offlineStatus.value, isTrue);
    expect(api.cachedReportsSyncedAt.value, isNotNull);
  });

  test('report drafts can be saved, read, and cleared', () async {
    final api = LostlyApiService(localStateStorage: MemoryLocalStateStorage());
    final draft = {
      'title': 'Ključevi',
      'photos': ['AQID'],
    };

    await api.saveReportDraft(draft);
    expect(await api.getSavedReportDraft(), draft);
    await api.clearSavedReportDraft();
    expect(await api.getSavedReportDraft(), isNull);
  });
}
