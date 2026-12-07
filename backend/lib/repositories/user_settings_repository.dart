import 'package:postgres/postgres.dart';

import '../models/user_settings.dart';

class UserSettingsRepository {
  UserSettingsRepository(this._database);

  final Connection _database;

  Future<void> updateNearbyLocation(
    String userId,
    double latitude,
    double longitude,
  ) async {
    await _database.execute(
      'UPDATE user_settings SET nearby_location = ARRAY[ROUND(\$2::text::numeric, 3), ROUND(\$3::text::numeric, 3)] '
      'WHERE user_id = \$1 AND location_mode = \'while_using\' AND notify_nearby_items',
      parameters: [userId, latitude.toString(), longitude.toString()],
    );
  }

  Future<UserSettings> get(String userId) async {
    await _database.execute(
      'INSERT INTO user_settings (user_id) VALUES (\$1) '
      'ON CONFLICT (user_id) DO NOTHING',
      parameters: [userId],
    );
    final result = await _database.execute(
      'SELECT notify_matches, notify_messages, notify_request_status, '
      'notify_nearby_items, location_mode, theme_mode, language '
      'FROM user_settings WHERE user_id = \$1',
      parameters: [userId],
    );
    return UserSettings.fromRow(result.first);
  }

  Future<UserSettings> update(String userId, UserSettings settings) async {
    await _database.execute(
      'INSERT INTO user_settings (user_id, notify_matches, notify_messages, '
      'notify_request_status, notify_nearby_items, location_mode, theme_mode, '
      'language) VALUES (\$1, \$2, \$3, \$4, \$5, \$6, \$7, \$8) '
      'ON CONFLICT (user_id) DO UPDATE SET '
      'notify_matches = EXCLUDED.notify_matches, '
      'notify_messages = EXCLUDED.notify_messages, '
      'notify_request_status = EXCLUDED.notify_request_status, '
      'notify_nearby_items = EXCLUDED.notify_nearby_items, '
      'nearby_location = CASE WHEN EXCLUDED.notify_nearby_items AND EXCLUDED.location_mode = \'while_using\' THEN user_settings.nearby_location END, '
      'location_mode = EXCLUDED.location_mode, '
      'theme_mode = EXCLUDED.theme_mode, language = EXCLUDED.language',
      parameters: [
        userId,
        settings.notifyMatches,
        settings.notifyMessages,
        settings.notifyRequestStatus,
        settings.notifyNearbyItems,
        settings.locationMode,
        settings.themeMode,
        settings.language,
      ],
    );
    return settings;
  }
}
