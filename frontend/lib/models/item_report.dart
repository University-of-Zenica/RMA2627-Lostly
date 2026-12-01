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

  bool get isFound => type == 'FOUND';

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
  );
}
