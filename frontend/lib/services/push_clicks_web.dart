import 'dart:convert';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// The data of the notification that opened this page, if any. The service
/// worker passes it as the `push` query parameter.
Map<String, dynamic>? pushLaunchData() {
  final data = Uri.base.queryParameters['push'];
  if (data == null) return null;
  // Remove it so that reloading the page does not open it again.
  web.window.history.replaceState(null, '', web.window.location.pathname);
  return _decode(data);
}

/// Calls [onClick] with the data of each notification tapped while the app
/// is open: the service worker posts it to this tab.
void listenToPushClicks(void Function(Map<String, dynamic>) onClick) {
  web.window.navigator.serviceWorker.addEventListener(
    'message',
    (web.MessageEvent event) {
      final message = event.data.dartify();
      final data = message is Map ? _decode(message['lostlyPush']) : null;
      if (data != null) onClick(data);
    }.toJS,
  );
}

Map<String, dynamic>? _decode(Object? json) {
  try {
    return (jsonDecode(json as String) as Map).cast<String, dynamic>();
  } catch (_) {
    return null;
  }
}
