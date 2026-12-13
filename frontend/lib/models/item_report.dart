class ItemReport {
  const ItemReport({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.createdAt,
    required this.location,
    required this.category,
    required this.group,
    required this.reporter,
    required this.photoUrl,
    this.latitude,
    this.longitude,
    this.status = 'OPEN',
    this.closedReason,
    this.matchCount = 0,
    this.requestStatus,
    this.privateDetail,
    this.occurredOn,
    this.occurredTime,
  });

  final double? latitude, longitude;
  final String id;
  final String title;
  final String? description;
  final String type;
  final DateTime createdAt;
  final String? location;
  final String category;
  final String? group;
  final String reporter;
  final String? photoUrl;
  final String status;
  final String? closedReason;
  final int matchCount;
  final String? requestStatus;
  final String? privateDetail;
  final String? occurredOn;
  final String? occurredTime;

  String get code {
    final compact = id.replaceAll('-', '');
    final short = compact.length > 4
        ? compact.substring(compact.length - 4)
        : compact;
    return '${isFound ? 'PRN' : 'IZG'}-${short.toUpperCase()}';
  }

  bool get isFound => type == 'FOUND';
  bool get isClosed => status == 'CLOSED';

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'type': type,
    'createdAt': createdAt.toIso8601String(),
    'location': location,
    'category': category,
    'group': group,
    'reporter': reporter,
    'photoUrl': photoUrl,
    'latitude': latitude,
    'longitude': longitude,
    'status': status,
    'closedReason': closedReason,
    'matchCount': matchCount,
    'requestStatus': requestStatus,
    'privateDetail': privateDetail,
    'occurredOn': occurredOn,
    'occurredTime': occurredTime,
  };

  ItemReport copyWith({
    String? title,
    String? description,
    String? location,
    String? privateDetail,
    bool clearDescription = false,
    bool clearLocation = false,
  }) => ItemReport(
    latitude: latitude,
    longitude: longitude,
    id: id,
    title: title ?? this.title,
    description: clearDescription ? null : description ?? this.description,
    type: type,
    createdAt: createdAt,
    location: clearLocation ? null : location ?? this.location,
    category: category,
    group: group,
    reporter: reporter,
    photoUrl: photoUrl,
    status: status,
    closedReason: closedReason,
    matchCount: matchCount,
    requestStatus: requestStatus,
    privateDetail: privateDetail == ''
        ? null
        : privateDetail ?? this.privateDetail,
    occurredOn: occurredOn,
    occurredTime: occurredTime,
  );

  factory ItemReport.fromJson(Map<String, dynamic> json) => ItemReport(
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
    id: json['id'] as String,
    title: json['title'] as String,
    description: json['description'] as String?,
    type: json['type'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    location: json['location'] as String?,
    category: json['category'] as String,
    group: json['group'] as String?,
    reporter: json['reporter'] as String,
    photoUrl: json['photoUrl'] as String?,
    status: json['status'] as String? ?? 'OPEN',
    closedReason: json['closedReason'] as String?,
    matchCount: json['matchCount'] as int? ?? 0,
    requestStatus: json['requestStatus'] as String?,
    privateDetail: json['privateDetail'] as String?,
    occurredOn: json['occurredOn'] as String?,
    occurredTime: json['occurredTime'] as String?,
  );
}
