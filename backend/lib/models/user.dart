import 'package:postgres/postgres.dart';

class User {
  const User({required this.id, required this.name, required this.email});

  final String id;
  final String name;
  final String email;

  factory User.fromRow(ResultRow row) => User(
    id: row[0].toString(),
    name: row[1]! as String,
    email: row[2]! as String,
  );

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'email': email};
}

class UserCredentials {
  const UserCredentials({required this.user, required this.passwordHash});

  final User user;
  final String passwordHash;
}
