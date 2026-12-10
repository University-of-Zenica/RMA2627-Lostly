class LostlyNotification {
  LostlyNotification.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      kind = json['kind'] as String,
      reportId = json['reportId'] as String?,
      incidentId = json['incidentId'] as String?,
      title = json['title'] as String,
      body = json['body'] as String,
      createdAt = DateTime.parse(json['createdAt'] as String),
      unread = json['unread'] as bool;

  final String id;
  final String kind;
  final String? reportId;
  final String? incidentId;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool unread;
}
