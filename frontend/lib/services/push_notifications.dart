import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'lostly_api_service.dart';
import 'push_clicks.dart' if (dart.library.js_interop) 'push_clicks_web.dart';

class PushNotifications {
  PushNotifications(this.api, {required this.onMessage, required this.onOpen});

  final LostlyApiService api;
  final void Function(RemoteMessage) onMessage;
  final void Function(RemoteMessage) onOpen;
  final _subscriptions = <StreamSubscription<dynamic>>[];
  bool _disposed = false;
  FirebaseMessaging? _messaging;
  Future<void> _sync = Future.value();
  int _sessionVersion = 0;
  Map<String, dynamic>? _launchData = kIsWeb ? pushLaunchData() : null;

  Future<void> initialize() async {
    if (!kIsWeb && defaultTargetPlatform != TargetPlatform.android) return;
    try {
      if (kIsWeb) {
        const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
        const appId = String.fromEnvironment('FIREBASE_APP_ID');
        const senderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
        const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
        if ([
          apiKey,
          appId,
          senderId,
          projectId,
        ].any((value) => value.isEmpty)) {
          return;
        }
        await Firebase.initializeApp(
          options: const FirebaseOptions(
            apiKey: apiKey,
            appId: appId,
            messagingSenderId: senderId,
            projectId: projectId,
          ),
        );
      } else {
        await Firebase.initializeApp();
      }
      if (_disposed) return;
      _messaging = FirebaseMessaging.instance;
      if (!await _messaging!.isSupported() || _disposed) return;
      _subscriptions.addAll([
        FirebaseMessaging.onMessage.listen((message) {
          if (api.signedIn.value) onMessage(message);
        }),
        FirebaseMessaging.onMessageOpenedApp.listen((message) {
          if (api.signedIn.value) onOpen(message);
        }),
        // The backend sends using FCM registration tokens (HTTP v1).
        // ignore: deprecated_member_use
        _messaging!.onTokenRefresh.listen((token) {
          if (api.signedIn.value) _queueSync(token);
        }),
      ]);
      listenToPushClicks((data) {
        if (api.signedIn.value) onOpen(RemoteMessage(data: data));
      });
      api.signedIn.addListener(_sessionChanged);
      if (api.signedIn.value) _sessionChanged();
    } catch (error) {
      debugPrint('Push notifications unavailable: $error');
    }
  }

  void _sessionChanged() {
    _sessionVersion++;
    _queueSync();
  }

  void _queueSync([String? token]) {
    final version = _sessionVersion;
    final signedIn = api.signedIn.value;
    _sync = _sync.then((_) => _syncToken(token, version, signedIn));
  }

  Future<void> _syncToken(String? token, int version, bool signedIn) async {
    final messaging = _messaging;
    if (_disposed || messaging == null) return;
    try {
      if (!signedIn) {
        // ignore: deprecated_member_use
        await messaging.deleteToken();
        return;
      }
      if (version != _sessionVersion) return;
      final launch = _launchData;
      _launchData = null;
      final initial =
          await messaging.getInitialMessage() ??
          (launch == null ? null : RemoteMessage(data: launch));
      if (!_disposed && api.signedIn.value && initial != null) onOpen(initial);
      final permission = await messaging.requestPermission();
      if (permission.authorizationStatus == AuthorizationStatus.denied) return;
      const vapidKey = String.fromEnvironment('FIREBASE_VAPID_KEY');
      if (kIsWeb && vapidKey.isEmpty) return;
      final currentToken =
          token ??
          // ignore: deprecated_member_use
          await messaging.getToken(vapidKey: kIsWeb ? vapidKey : null);
      if (_disposed || version != _sessionVersion || currentToken == null) {
        return;
      }
      await api.registerPushToken(currentToken);
    } catch (error) {
      debugPrint('Push notification registration unavailable: $error');
    }
  }

  void dispose() {
    _disposed = true;
    api.signedIn.removeListener(_sessionChanged);
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
  }
}
