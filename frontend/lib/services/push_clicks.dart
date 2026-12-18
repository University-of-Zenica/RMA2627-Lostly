// Notification taps reported by the web service worker. Android reports
// them through FirebaseMessaging, so there is nothing to do here.

/// The data of the notification that opened this page, if any.
Map<String, dynamic>? pushLaunchData() => null;

/// Calls [onClick] with the data of each notification tapped while the app
/// is open in a browser tab.
void listenToPushClicks(void Function(Map<String, dynamic>) onClick) {}
