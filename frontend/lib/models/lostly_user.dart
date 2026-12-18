class LostlyUser {
  const LostlyUser({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.city,
    this.avatar,
    this.emailVerified = false,
    this.createdAt,
    this.role = 'user',
  });

  final String id;
  final String name;
  final String email;
  final String? phone;
  final String? city;
  final String? avatar;
  final bool emailVerified;
  final DateTime? createdAt;
  final String role;
  bool get isAdmin => role == 'admin';

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
    'city': city,
    'avatar': avatar,
    'emailVerified': emailVerified,
    'createdAt': createdAt?.toIso8601String(),
    'role': role,
  };

  factory LostlyUser.fromJson(Map<String, dynamic> json) => LostlyUser(
    id: json['id'] as String,
    name: json['name'] as String,
    email: json['email'] as String,
    phone: json['phone'] as String?,
    city: json['city'] as String?,
    avatar: json['avatar'] as String?,
    emailVerified: json['emailVerified'] as bool? ?? false,
    role: json['role'] as String? ?? 'user',
    createdAt: (json['createdAt'] as String?) == null
        ? null
        : DateTime.parse(json['createdAt'] as String),
  );
}
