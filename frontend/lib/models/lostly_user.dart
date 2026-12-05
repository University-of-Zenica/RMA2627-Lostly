class LostlyUser {
  const LostlyUser({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.city,
    this.createdAt,
  });

  final String id;
  final String name;
  final String email;
  final String? phone;
  final String? city;
  final DateTime? createdAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
    'city': city,
    'createdAt': createdAt?.toIso8601String(),
  };

  factory LostlyUser.fromJson(Map<String, dynamic> json) => LostlyUser(
    id: json['id'] as String,
    name: json['name'] as String,
    email: json['email'] as String,
    phone: json['phone'] as String?,
    city: json['city'] as String?,
    createdAt: (json['createdAt'] as String?) == null
        ? null
        : DateTime.parse(json['createdAt'] as String),
  );
}
