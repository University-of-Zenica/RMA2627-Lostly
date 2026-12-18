class LostlyNotification {
  /// Reads an inbox item or the data of a push notification.
  LostlyNotification.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String? ?? '',
      kind = json['kind'] as String? ?? '',
      reportId = json['reportId'] as String?,
      incidentId = json['incidentId'] as String?,
      conversationId = json['conversationId'] as String?,
      matchId = json['matchId'] as String?,
      title = json['title'] as String? ?? '',
      body = json['body'] as String? ?? '',
      createdAt =
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      unread = json['unread'] as bool? ?? true;

  final String id;
  final String kind;
  final String? reportId;
  final String? incidentId;
  final String? conversationId;
  final String? matchId;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool unread;
}
