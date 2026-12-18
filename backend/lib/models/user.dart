import 'package:postgres/postgres.dart';

class User {
  const User({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.city,
    this.avatar,
    this.emailVerified = false,
    this.role = 'user',
    required this.createdAt,
  });

  final String id;
  final String name;
  final String email;
  final String? phone;
  final String? city;
  final String? avatar;
  final bool emailVerified;
  final String role;
  final DateTime createdAt;

  factory User.fromRow(ResultRow row) => User(
    id: row[0].toString(),
    name: row[1]! as String,
    email: row[2]! as String,
    phone: row[3] as String?,
    city: row[4] as String?,
    createdAt: row[5]! as DateTime,
    avatar: row[6] as String?,
    emailVerified: row[7]! as bool,
    role: row[8]! as String,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
    'city': city,
    'avatar': avatar,
    'emailVerified': emailVerified,
    'role': role,
    'createdAt': createdAt.toIso8601String(),
  };
}

class UserCredentials {
  const UserCredentials({required this.user, required this.passwordHash});

  final User user;
  final String passwordHash;
}
