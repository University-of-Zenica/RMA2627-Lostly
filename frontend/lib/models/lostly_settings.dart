class LostlySettings {
  const LostlySettings({
    this.notifyMatches = true,
    this.notifyMessages = true,
    this.notifyRequestStatus = true,
    this.notifyNearbyItems = false,
    this.locationMode = 'while_using',
    this.themeMode = 'system',
    this.language = 'bs',
  });

  final bool notifyMatches;
  final bool notifyMessages;
  final bool notifyRequestStatus;
  final bool notifyNearbyItems;
  final String locationMode;
  final String themeMode;
  final String language;

  factory LostlySettings.fromJson(Map<String, dynamic> json) => LostlySettings(
    notifyMatches: json['notifyMatches'] as bool,
    notifyMessages: json['notifyMessages'] as bool,
    notifyRequestStatus: json['notifyRequestStatus'] as bool,
    notifyNearbyItems: json['notifyNearbyItems'] as bool,
    locationMode: json['locationMode'] as String,
    themeMode: json['themeMode'] as String,
    language: json['language'] as String,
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

  LostlySettings copyWith({
    bool? notifyMatches,
    bool? notifyMessages,
    bool? notifyRequestStatus,
    bool? notifyNearbyItems,
    String? locationMode,
    String? themeMode,
    String? language,
  }) => LostlySettings(
    notifyMatches: notifyMatches ?? this.notifyMatches,
    notifyMessages: notifyMessages ?? this.notifyMessages,
    notifyRequestStatus: notifyRequestStatus ?? this.notifyRequestStatus,
    notifyNearbyItems: notifyNearbyItems ?? this.notifyNearbyItems,
    locationMode: locationMode ?? this.locationMode,
    themeMode: themeMode ?? this.themeMode,
    language: language ?? this.language,
  );
}
