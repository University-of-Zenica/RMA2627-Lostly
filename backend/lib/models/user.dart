import 'package:postgres/postgres.dart';

class User {
  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String email;
  final DateTime createdAt;

  factory User.fromRow(ResultRow row, {int createdAtIndex = 3}) => User(
    id: row[0].toString(),
    name: row[1]! as String,
    email: row[2]! as String,
    createdAt: row[createdAtIndex]! as DateTime,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'createdAt': createdAt.toIso8601String(),
  };
}

class UserCredentials {
  const UserCredentials({required this.user, required this.passwordHash});

  final User user;
  final String passwordHash;
}
