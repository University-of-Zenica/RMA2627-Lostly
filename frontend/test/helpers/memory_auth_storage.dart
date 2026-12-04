import 'package:lostly/services/lostly_api_service.dart';

class MemoryAuthStorage implements AuthStorage {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String value) async => this.value = value;

  @override
  Future<void> clear() async => value = null;
}
