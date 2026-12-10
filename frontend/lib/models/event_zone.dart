/// Događaj koji se na mapi crta kao kružna zona.
class EventZone {
  const EventZone({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.radius,
  });

  final String id;
  final String name;
  final double latitude;
  final double longitude;

  /// Poluprečnik zone u metrima.
  final int radius;

  factory EventZone.fromJson(Map<String, dynamic> json) => EventZone(
    id: json['id'] as String,
    name: json['name'] as String,
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
    radius: json['radius'] as int,
  );
}
