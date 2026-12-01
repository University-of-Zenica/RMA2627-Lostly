class LostlyUser {
  const LostlyUser({required this.id, required this.name, required this.email});

  final String id;
  final String name;
  final String email;

  factory LostlyUser.fromJson(Map<String, dynamic> json) => LostlyUser(
    id: json['id'] as String,
    name: json['name'] as String,
    email: json['email'] as String,
  );
}
