import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../config/config.dart';
import '../models/chat_message.dart';
import '../models/chat_preview.dart';
import '../models/community.dart';
import '../models/item_report.dart';
import '../models/lostly_notification.dart';
import '../models/lostly_settings.dart';
import '../models/lostly_user.dart';
import '../models/event_zone.dart';
import 'device_location.dart';

class LostlyApiException implements Exception {
  const LostlyApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class MatchSummary {
  const MatchSummary({required this.count, required this.group});

  final int count;
  final String group;
}

class PersonalMatch {
  const PersonalMatch({
    required this.id,
    required this.ownedReportTitle,
    required this.candidateTitle,
    required this.candidateType,
    this.score,
    this.location,
  });

  final String id;
  final String ownedReportTitle;
  final String candidateTitle;
  final String candidateType;
  final double? score;
  final String? location;

  factory PersonalMatch.fromJson(Map<String, dynamic> json) => PersonalMatch(
    id: json['id'] as String,
    ownedReportTitle: json['ownedReportTitle'] as String,
    candidateTitle: json['title'] as String,
    candidateType: json['candidateReportType'] as String,
    score: (json['score'] as num?)?.toDouble(),
    location: json['location'] as String?,
  );
}

class ProfileSummary {
  const ProfileSummary({
    required this.communities,
    required this.incidents,
    required this.returned,
    this.communityNames = const [],
    this.incidentTitles = const [],
    this.unreadMessages = 0,
  });

  final int communities;
  final int incidents;
  final int returned;
  final List<String> communityNames;
  final List<String> incidentTitles;
  final int unreadMessages;
}

class ReportMatch {
  const ReportMatch({
    required this.id,
    required this.score,
    required this.title,
    required this.location,
    required this.reporter,
    required this.status,
    required this.requestStatus,
    required this.requester,
  });

  final String id;
  final double? score;
  final String title;
  final String? location;
  final String reporter;
  final String status;
  final String? requestStatus;
  final String? requester;

  factory ReportMatch.fromJson(Map<String, dynamic> json) => ReportMatch(
    id: json['id'] as String,
    score: (json['score'] as num?)?.toDouble(),
    title: json['title'] as String,
    location: json['location'] as String?,
    reporter: json['reporter'] as String,
    status: json['status'] as String,
    requestStatus: json['requestStatus'] as String?,
    requester: json['requester'] as String?,
  );
}

abstract interface class AuthStorage {
  Future<String?> read();
  Future<void> write(String value);
  Future<void> clear();
}

class _SecureAuthStorage implements AuthStorage {
  static const _key = 'lostly_session';

  final _storage = const FlutterSecureStorage();

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> write(String value) => _storage.write(key: _key, value: value);

  @override
  Future<void> clear() => _storage.delete(key: _key);
}

class LostlyApiService {
  static final shared = LostlyApiService();

  LostlyApiService({
    http.Client? client,
    AuthStorage? authStorage,
    this.deviceLocation = foregroundLocation,
  }) : _client = client ?? http.Client(),
       _baseUri = Uri.parse(AppConfig.apiBaseUrl),
       _authStorage = authStorage ?? _SecureAuthStorage();

  final http.Client _client;
  final Uri _baseUri;
  final AuthStorage _authStorage;
  final DeviceLocationReader deviceLocation;
  final reportPublicationCount = ValueNotifier<int>(0);
  String? _accessToken;
  (LatLng, DateTime)? _recentLocation;
  final preferences = ValueNotifier(const LostlySettings());
  final signedIn = ValueNotifier(false);

  LatLng? get searchLocation {
    final recent = _recentLocation;
    return preferences.value.locationMode == 'while_using' &&
            recent != null &&
            DateTime.now().difference(recent.$2) < const Duration(minutes: 30)
        ? recent.$1
        : null;
  }

  Future<LatLng?> locate({bool requestPermission = false}) async {
    final token = _accessToken;
    final point = await deviceLocation(
      allowed: preferences.value.locationMode == 'while_using',
      requestPermission: requestPermission,
    );
    if (token != _accessToken ||
        preferences.value.locationMode != 'while_using') {
      return null;
    }
    if (point != null) _recentLocation = (point, DateTime.now());
    return point;
  }

  Future<LostlyUser> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final json = await _request(
      'POST',
      '/auth/register',
      body: {'name': name, 'email': email, 'password': password},
    );
    return _acceptAuthentication(json);
  }

  Future<LostlyUser> login({
    required String email,
    required String password,
  }) async {
    final json = await _request(
      'POST',
      '/auth/login',
      body: {'email': email, 'password': password},
    );
    return _acceptAuthentication(json);
  }

  Future<String> forgotPassword(String email) async {
    final json = await _request(
      'POST',
      '/auth/forgot-password',
      body: {'email': email},
    );
    return json['message'] as String;
  }

  Future<LostlyUser> updateProfile({
    required String name,
    required String? phone,
    required String? city,
    String? avatar,
  }) async {
    final json = await _request(
      'PATCH',
      '/users/me',
      body: {'name': name, 'phone': phone, 'city': city, 'avatar': ?avatar},
    );
    final user = LostlyUser.fromJson(json['user'] as Map<String, dynamic>);
    final token = _accessToken;
    if (token != null) await _saveSession(token, user);
    return user;
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _request(
      'PATCH',
      '/users/me/password',
      body: {'currentPassword': currentPassword, 'newPassword': newPassword},
    );
  }

  Future<LostlySettings> getSettings() async {
    final token = _accessToken;
    final json = await _request('GET', '/users/me/settings');
    final settings = LostlySettings.fromJson(
      json['settings'] as Map<String, dynamic>,
    );
    if (token == _accessToken) preferences.value = settings;
    return settings;
  }

  Future<LostlySettings> updateSettings(LostlySettings settings) async {
    final token = _accessToken;
    final json = await _request(
      'PATCH',
      '/users/me/settings',
      body: settings.toJson(),
    );
    final saved = LostlySettings.fromJson(
      json['settings'] as Map<String, dynamic>,
    );
    if (token == _accessToken) {
      if (saved.locationMode == 'never') _recentLocation = null;
      preferences.value = saved;
    }
    return saved;
  }

  Future<void> logout() => _clearSession();

  Future<void> deleteAccount(String password) async {
    await _request('DELETE', '/users/me', body: {'password': password});
    await logout();
  }

  Future<List<LostlyNotification>> getNotifications() async {
    try {
      await refreshNearbyLocation();
    } on LostlyApiException {
      // The inbox is still useful when refreshing the nearby area fails.
    }
    final json = await _request('GET', '/users/me/notifications');
    return [
      for (final item in json['notifications'] as List<dynamic>)
        LostlyNotification.fromJson(item as Map<String, dynamic>),
    ];
  }

  Future<void> refreshNearbyLocation({bool requestPermission = false}) async {
    final settings = preferences.value;
    if (!settings.notifyNearbyItems || settings.locationMode != 'while_using') {
      return;
    }
    final token = _accessToken;
    final point = await locate(requestPermission: requestPermission);
    if (point == null ||
        token != _accessToken ||
        !preferences.value.notifyNearbyItems ||
        preferences.value.locationMode != 'while_using') {
      return;
    }
    await _request(
      'PATCH',
      '/users/me/nearby-location',
      body: {
        'latitude': double.parse(point.latitude.toStringAsFixed(3)),
        'longitude': double.parse(point.longitude.toStringAsFixed(3)),
      },
    );
  }

  Future<void> markNotificationsRead(List<String> ids) async {
    await _request('PATCH', '/users/me/notifications', body: {'ids': ids});
  }

  Future<LostlyUser?> restoreSession() async {
    final saved = await _authStorage.read();
    if (saved == null) return null;

    try {
      final session = jsonDecode(saved);
      if (session is! Map<String, dynamic> ||
          session['token'] is! String ||
          (session['token'] as String).isEmpty ||
          session['user'] is! Map<String, dynamic>) {
        throw const FormatException('Invalid saved session.');
      }
      final user = LostlyUser.fromJson(session['user'] as Map<String, dynamic>);
      _accessToken = session['token'] as String;
      signedIn.value = true;
      return user;
    } on FormatException {
      await _clearSession();
      return null;
    } on TypeError {
      await _clearSession();
      return null;
    }
  }

  Future<List<String>> getCategories() async {
    final json = await _request('GET', '/categories');
    return (json['categories'] as List<dynamic>).cast<String>();
  }

  Future<List<EventZone>> getEvents() async {
    final json = await _request('GET', '/events');
    return [
      for (final event in json['events'] as List<dynamic>)
        EventZone.fromJson(event as Map<String, dynamic>),
    ];
  }

  Future<List<CommunitySummary>> getMyCommunities() async {
    final json = await _request('GET', '/communities/my');
    return [
      for (final community in json['communities'] as List<dynamic>)
        CommunitySummary.fromJson(community as Map<String, dynamic>),
    ];
  }

  Future<List<CommunitySummary>> discoverCommunities() async {
    final json = await _request('GET', '/communities/discover');
    return [
      for (final community in json['communities'] as List<dynamic>)
        CommunitySummary.fromJson(community as Map<String, dynamic>),
    ];
  }

  Future<CommunityCreationResult> createCommunity({
    required String name,
    required String category,
    required String visibility,
    Map<String, Object?>? event,
  }) async {
    final json = await _request(
      'POST',
      '/communities',
      body: {
        'name': name,
        'category': category,
        'visibility': visibility,
        if (event != null) 'event': event,
      },
    );
    return CommunityCreationResult.fromJson(json);
  }

  Future<CommunityDetails> getCommunityDetails(String id) async =>
      CommunityDetails.fromJson(await _request('GET', '/communities/$id'));

  Future<CommunityEvent> createCommunityEvent(
    String communityId,
    Map<String, Object?> event,
  ) async {
    final json = await _request(
      'POST',
      '/communities/$communityId/events',
      body: event,
    );
    return CommunityEvent.fromJson(json['event'] as Map<String, dynamic>);
  }

  Future<CommunityEvent> getCommunityEvent(String eventId) async {
    final json = await _request('GET', '/communities/events/$eventId');
    return CommunityEvent.fromJson(json['event'] as Map<String, dynamic>);
  }

  Future<CommunityInvitePreview> previewCommunityInvite(String code) async =>
      CommunityInvitePreview.fromJson(
        await _request('GET', '/communities/invites/preview/$code'),
      );

  Future<String> joinCommunity({
    String? inviteCode,
    String? communityId,
  }) async {
    final json = await _request(
      'POST',
      '/communities/join',
      body: {
        if (inviteCode != null) 'invite_code': inviteCode,
        if (communityId != null) 'community_id': communityId,
      },
    );
    return json['communityId'] as String;
  }

  Future<CommunityInvite> regenerateCommunityInvite(String communityId) async {
    final json = await _request(
      'POST',
      '/communities/$communityId/invites/regenerate',
      body: {},
    );
    return CommunityInvite.fromJson(json['invite'] as Map<String, dynamic>);
  }

  Future<List<String>> getGroups() async {
    final json = await _request('GET', '/groups');
    return (json['groups'] as List<dynamic>).cast<String>();
  }

  Future<List<ItemReport>> getReports({
    String? query,
    String? city,
    String? status,
    String? category,
    int? daysBack,
    DateTime? from,
    DateTime? until,
    bool oldest = false,
    bool myGroups = false,
    LatLng? location,
    String? group,
    double? radiusKm,
  }) async {
    final center = location ?? searchLocation;
    final uri = _uri('/reports', {
      ...?query != null && query.trim().isNotEmpty
          ? {'query': query.trim()}
          : null,
      ...?status == null ? null : {'status': status},
      ...?category == null ? null : {'category': category},
      'city': ?city,
      if (oldest) 'sort': 'oldest',
      if (myGroups) 'my_groups': 'true',
      if (from != null) 'from': from.toUtc().toIso8601String(),
      if (until != null) 'until': until.toUtc().toIso8601String(),
      ...?daysBack == null ? null : {'days_back': '$daysBack'},
      ...?group == null ? null : {'group': group},
      ...?radiusKm == null
          ? null
          : {
              'radius_km': '$radiusKm',
              'latitude': '${center?.latitude ?? AppConfig.searchLatitude}',
              'longitude': '${center?.longitude ?? AppConfig.searchLongitude}',
            },
    });
    final json = await _requestUri('GET', uri);
    return (json['reports'] as List<dynamic>)
        .map((report) => ItemReport.fromJson(report as Map<String, dynamic>))
        .toList();
  }

  Future<MatchSummary> getMatchSummary() async {
    final json = await _request('GET', '/matches/summary');
    return MatchSummary(
      count: json['count'] as int,
      group: json['group'] as String,
    );
  }

  Future<List<PersonalMatch>> getPersonalMatches() async {
    final json = await _request('GET', '/matches');
    return (json['matches'] as List<dynamic>)
        .map((match) => PersonalMatch.fromJson(match as Map<String, dynamic>))
        .toList();
  }

  Future<List<ItemReport>> getMyReports() async {
    final json = await _request('GET', '/users/me/reports');
    return (json['reports'] as List<dynamic>)
        .map((report) => ItemReport.fromJson(report as Map<String, dynamic>))
        .toList();
  }

  Future<ProfileSummary> getProfileSummary() async {
    final json = await _request('GET', '/users/me/summary');
    return ProfileSummary(
      communities: json['communities'] as int,
      incidents: json['incidents'] as int,
      returned: json['returned'] as int,
      communityNames:
          (json['communityNames'] as List?)?.cast<String>() ?? const [],
      incidentTitles:
          (json['incidentTitles'] as List?)?.cast<String>() ?? const [],
      unreadMessages: json['unreadMessages'] as int? ?? 0,
    );
  }

  Future<List<ReportMatch>> getReportMatches(String reportId) async {
    final json = await _request('GET', '/reports/$reportId/matches');
    return (json['matches'] as List<dynamic>)
        .map((match) => ReportMatch.fromJson(match as Map<String, dynamic>))
        .toList();
  }

  Future<void> closeReport({
    required String reportId,
    required String reason,
  }) async {
    await _request(
      'POST',
      '/reports/$reportId/close',
      body: {'reason': reason},
    );
  }

  Future<void> flagPotentialTheft(String reportId) async {
    await _request('POST', '/reports/$reportId/incident', body: {});
  }

  Future<Map<String, dynamic>> createIncident(
    String reportId,
    Map<String, Object?> draft,
  ) => _request('POST', '/reports/$reportId/incidents', body: draft);

  Future<List<Map<String, dynamic>>> getIncidents() async =>
      ((await _request('GET', '/incidents'))['incidents'] as List)
          .cast<Map<String, dynamic>>();

  Future<Map<String, dynamic>> getIncident(String id) =>
      _request('GET', '/incidents/$id');

  Future<void> updateReport({
    required String reportId,
    required String title,
    required String? description,
    required String? location,
    String? privateDetail,
  }) async {
    await _request(
      'PATCH',
      '/reports/$reportId',
      body: {
        'title': title,
        'description': description,
        'location': location,
        'privateDetail': ?privateDetail,
      },
    );
  }

  Future<List<ChatPreview>> getChats() async {
    final json = await _request('GET', '/conversations');
    return (json['conversations'] as List<dynamic>)
        .map((chat) => ChatPreview.fromJson(chat as Map<String, dynamic>))
        .toList();
  }

  Future<int> getUnreadCount() async {
    final json = await _request('GET', '/conversations/unread');
    return json['count'] as int? ?? 0;
  }

  Future<ChatPreview> openChat(String matchId) async {
    final json = await _request(
      'POST',
      '/conversations',
      body: {'matchId': matchId},
    );
    return ChatPreview.fromJson(json['conversation'] as Map<String, dynamic>);
  }

  Future<List<ChatMessage>> getMessages(String chatId) async {
    final json = await _request('GET', '/conversations/$chatId/messages');
    return (json['messages'] as List<dynamic>)
        .map((item) => ChatMessage.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> sendMessage(
    String chatId,
    String text, {
    Uint8List? image,
  }) async {
    await _request(
      'POST',
      '/conversations/$chatId/messages',
      body: {'text': text, if (image != null) 'image': base64Encode(image)},
    );
  }

  String messageImageUrl(String messageId) =>
      _uri('/messages/$messageId/image').toString();

  Map<String, String> get authHeaders => {
    if (_accessToken != null) 'authorization': 'Bearer $_accessToken',
  };

  Uri _uri(String path, [Map<String, String> parameters = const {}]) =>
      _baseUri.replace(
        path: '${_baseUri.path}$path',
        queryParameters: parameters.isEmpty ? null : parameters,
      );

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, Object?>? body,
  }) => _requestUri(method, _uri(path), body: body);

  Future<Map<String, dynamic>> _requestUri(
    String method,
    Uri uri, {
    Map<String, Object?>? body,
  }) async {
    try {
      final headers = <String, String>{
        if (body != null) 'content-type': 'application/json',
        if (_accessToken != null) 'authorization': 'Bearer $_accessToken',
      };
      final response = await switch (method) {
        'GET' => _client.get(uri, headers: headers),
        'PATCH' => _client.patch(uri, headers: headers, body: jsonEncode(body)),
        'DELETE' => _client.delete(
          uri,
          headers: headers,
          body: jsonEncode(body),
        ),
        _ => _client.post(uri, headers: headers, body: jsonEncode(body)),
      }.timeout(const Duration(seconds: 12));
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const LostlyApiException('Server je vratio neispravan odgovor.');
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        if (response.statusCode == 401) await _clearSession();
        throw LostlyApiException(
          decoded['message'] as String? ?? 'Zahtjev nije uspio.',
        );
      }
      return decoded;
    } on http.ClientException {
      throw const LostlyApiException(
        'Nije moguće povezati se sa serverom. Provjerite je li backend pokrenut.',
      );
    } on TimeoutException {
      throw const LostlyApiException(
        'Server trenutno ne odgovara. Pokušajte ponovo.',
      );
    } on FormatException {
      throw const LostlyApiException('Server je vratio neispravan odgovor.');
    }
  }

  Future<LostlyUser> _acceptAuthentication(Map<String, dynamic> json) async {
    final token = json['token'];
    if (token is! String || token.isEmpty) {
      throw const LostlyApiException('Server nije vratio token za prijavu.');
    }
    final user = LostlyUser.fromJson(json['user'] as Map<String, dynamic>);
    await _saveSession(token, user);
    _accessToken = token;
    signedIn.value = true;
    return user;
  }

  Future<void> _saveSession(String token, LostlyUser user) =>
      _authStorage.write(jsonEncode({'token': token, 'user': user.toJson()}));

  Future<void> _clearSession() async {
    _accessToken = null;
    _recentLocation = null;
    signedIn.value = false;
    preferences.value = const LostlySettings();
    await _authStorage.clear();
  }

  Future<List<Map<String, dynamic>>> getPublicationOptions() async {
    final json = await _request('GET', '/reports/publication-options');
    return (json['destinations'] as List).cast<Map<String, dynamic>>();
  }

  Future<ItemReport> publishReport(Map<String, Object?> draft) async {
    final json = await _request('POST', '/reports', body: draft);
    final report = ItemReport.fromJson(json['report'] as Map<String, dynamic>);
    reportPublicationCount.value++;
    return report;
  }

  Future<Map<String, dynamic>> getReportDetails(String id) =>
      _request('GET', '/reports/$id');
  Future<void> requestPickup(String id, String match, String message) async {
    await _request(
      'POST',
      '/reports/$id/pickup',
      body: {'matchId': match, 'message': message},
    );
  }
}
