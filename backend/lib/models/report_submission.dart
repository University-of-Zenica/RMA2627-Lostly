import 'dart:convert';

class ReportSubmission {
  const ReportSubmission(this.data);

  final Map<String, dynamic> data;

  static const palette = {
    'black',
    'brown',
    'white',
    'grey',
    'red',
    'blue',
    'green',
    'yellow',
    'orange',
    'purple',
    'pink',
  };

  static ReportSubmission? parse(Map<String, dynamic>? body) {
    if (body == null) return null;
    final id = body['id'];
    final date = body['occurredOn'];
    final time = body['occurredTime'];
    final colors = body['colors'];
    final photos = body['photos'];
    final latitude = body['latitude'];
    final longitude = body['longitude'];
    final parsedDate = date is String ? DateTime.tryParse(date) : null;
    if (!isUuid(id) ||
        !const {'LOST', 'FOUND'}.contains(body['type']) ||
        !_text(body['title'], 180, required: true) ||
        !_text(body['category'], 100, required: true) ||
        !_text(body['description'], 500) ||
        !_text(body['privateDetail'], 500) ||
        !_text(body['location'], 180, required: true) ||
        (body['groupId'] != null && !isUuid(body['groupId'])) ||
        (body['eventId'] != null &&
            (!isUuid(body['eventId']) || body['groupId'] == null)) ||
        (body['communityId'] != null && !isUuid(body['communityId'])) ||
        (body['communityEventId'] != null &&
            (!isUuid(body['communityEventId']) ||
                body['communityId'] == null)) ||
        parsedDate == null ||
        parsedDate.toIso8601String().substring(0, 10) != date ||
        parsedDate.year < 1900 ||
        parsedDate.isAfter(
          DateTime.now().toUtc().add(const Duration(days: 1)),
        ) ||
        (time != null &&
            time != 'morning' &&
            (time is! String ||
                !RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d$').hasMatch(time))) ||
        colors is! List ||
        colors.length > 3 ||
        colors.toSet().length != colors.length ||
        !colors.every(palette.contains) ||
        photos is! List ||
        photos.length > 5 ||
        !photos.every(_isPhoto) ||
        latitude is! num ||
        !latitude.isFinite ||
        latitude.abs() > 90 ||
        longitude is! num ||
        !longitude.isFinite ||
        longitude.abs() > 180 ||
        !const {200, 500, 1000}.contains(body['radius'])) {
      return null;
    }
    return ReportSubmission({
      ...body,
      for (final key in ['title', 'location', 'description', 'privateDetail'])
        key: (body[key] as String?)?.trim(),
    });
  }

  static bool isUuid(Object? value) =>
      value is String &&
      RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
        caseSensitive: false,
      ).hasMatch(value);

  static bool _text(Object? value, int max, {bool required = false}) =>
      value == null
      ? !required
      : value is String &&
            value.length <= max &&
            (!required || value.trim().isNotEmpty);

  static bool _isPhoto(Object? value) {
    if (value is! String || value.length > 350000) return false;
    try {
      final bytes = base64Decode(value);
      return bytes.length >= 8 &&
          bytes[0] == 0x89 &&
          bytes[1] == 0x50 &&
          bytes[2] == 0x4e &&
          bytes[3] == 0x47 &&
          bytes[4] == 13 &&
          bytes[5] == 10 &&
          bytes[6] == 26 &&
          bytes[7] == 10;
    } on FormatException {
      return false;
    }
  }
}
