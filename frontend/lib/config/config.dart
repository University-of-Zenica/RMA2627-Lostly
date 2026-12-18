class AppConfig {
  static const String appName = 'Lostly';

  static const String apiBaseUrl = String.fromEnvironment(
    'LOSTLY_API_URL',
    defaultValue: 'https://lostlybackend.vercel.app/api',
  );

  static const double searchLatitude = 43.8563;
  static const double searchLongitude = 18.4130;
}
