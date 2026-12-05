import 'package:postgres/postgres.dart';

class UserSettings {
  const UserSettings({
    required this.notifyMatches,
    required this.notifyMessages,
    required this.notifyRequestStatus,
    required this.notifyNearbyItems,
    required this.locationMode,
    required this.themeMode,
    required this.language,
  });

  final bool notifyMatches;
  final bool notifyMessages;
  final bool notifyRequestStatus;
  final bool notifyNearbyItems;
  final String locationMode;
  final String themeMode;
  final String language;

  factory UserSettings.fromRow(ResultRow row) => UserSettings(
    notifyMatches: row[0]! as bool,
    notifyMessages: row[1]! as bool,
    notifyRequestStatus: row[2]! as bool,
    notifyNearbyItems: row[3]! as bool,
    locationMode: row[4]! as String,
    themeMode: row[5]! as String,
    language: row[6]! as String,
  );

  Map<String, Object?> toJson() => {
    'notifyMatches': notifyMatches,
    'notifyMessages': notifyMessages,
    'notifyRequestStatus': notifyRequestStatus,
    'notifyNearbyItems': notifyNearbyItems,
    'locationMode': locationMode,
    'themeMode': themeMode,
    'language': language,
  };
}
