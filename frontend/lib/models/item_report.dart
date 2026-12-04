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
    this.status = 'OPEN',
    this.closedReason,
  });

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

  bool get isFound => type == 'FOUND';
  bool get isClosed => status == 'CLOSED';

  ItemReport copyWith({
    String? title,
    String? description,
    String? location,
    bool clearDescription = false,
    bool clearLocation = false,
  }) => ItemReport(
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
  );

  factory ItemReport.fromJson(Map<String, dynamic> json) => ItemReport(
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
  );
}
