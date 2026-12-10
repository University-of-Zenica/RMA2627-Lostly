import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as image;

class ReportMatchEvidence {
  const ReportMatchEvidence({
    required this.title,
    this.description,
    this.location,
    this.latitude,
    this.longitude,
    this.radius,
    this.date,
    this.time,
    this.photos = const [],
  });

  final String title;
  final String? description;
  final String? location;
  final double? latitude;
  final double? longitude;
  final int? radius;
  final DateTime? date;
  final String? time;
  final List<Uint8List> photos;
}

const matchScoreThreshold = .60;
const _photoSize = 8;
const _fingerprintLength = _photoSize * _photoSize * 3;

String? photoMatchFingerprint(Uint8List bytes) {
  if (bytes.length > 262500) return null;
  try {
    final jpeg = bytes.length >= 2 && bytes[0] == 0xff && bytes[1] == 0xd8;
    final image.Decoder decoder = jpeg
        ? image.JpegDecoder()
        : image.PngDecoder();
    final info = decoder.startDecode(bytes);
    if (info == null ||
        info.width < 1 ||
        info.height < 1 ||
        info.width * info.height > 1000000) {
      return null;
    }
    final original = decoder.decodeFrame(0);
    if (original == null) return null;
    final sample = image.copyResize(
      original,
      width: _photoSize,
      height: _photoSize,
      interpolation: image.Interpolation.average,
    );
    final fingerprint = Uint8List(_fingerprintLength);
    var index = 0;
    for (final pixel in sample) {
      final alpha = pixel.aNormalized;
      for (final channel in [
        pixel.rNormalized,
        pixel.gNormalized,
        pixel.bNormalized,
      ]) {
        fingerprint[index++] = (255 * (1 - alpha + alpha * channel)).round();
      }
    }
    for (var channel = 0; channel < 3; channel++) {
      var minimum = 255;
      var maximum = 0;
      for (var index = channel; index < fingerprint.length; index += 3) {
        minimum = min(minimum, fingerprint[index]);
        maximum = max(maximum, fingerprint[index]);
      }
      if (maximum - minimum >= 24) return base64Encode(fingerprint);
    }
    return null;
  } on Exception {
    return null;
  } on RangeError {
    return null;
  } on StateError {
    return null;
  }
}

Uint8List? decodeMatchFingerprint(String value) {
  if (value.length != _fingerprintLength * 4 ~/ 3) return null;
  try {
    return base64Decode(value);
  } on FormatException {
    return null;
  }
}

double reportMatchScore(ReportMatchEvidence left, ReportMatchEvidence right) {
  final text = _textSimilarity(left, right);
  final photos = _photoSimilarity(left.photos, right.photos);
  if (text < .25 && (photos ?? 0) < .90) return 0;
  final location = _locationSimilarity(left, right);
  if (location == 0 &&
      left.latitude != null &&
      left.longitude != null &&
      right.latitude != null &&
      right.longitude != null) {
    return 0;
  }
  final time = _timeSimilarity(left, right);

  // Renormalize when a pair has no comparable evidence for an optional field.
  final signals = <(double, double)>[
    (text, .30),
    if (time != null) (time, .25),
    if (location != null) (location, .30),
    if (photos != null) (photos, .15),
  ];
  var weight = 0.0;
  var score = 0.0;
  for (final (similarity, share) in signals) {
    weight += share;
    score += similarity * share;
  }
  // A single field cannot create a match by itself.
  return signals.length < 2 ? 0 : (score / weight).clamp(0.0, 1.0);
}

double _textSimilarity(ReportMatchEvidence left, ReportMatchEvidence right) {
  final leftTitle = _tokens(left.title);
  final rightTitle = _tokens(right.title);
  final titles = _overlap(leftTitle, rightTitle);
  final leftDescription = _tokens(left.description);
  final rightDescription = _tokens(right.description);
  if (leftDescription.isEmpty && rightDescription.isEmpty) return titles;
  final combined = _overlap(
    {...leftTitle, ...leftDescription},
    {...rightTitle, ...rightDescription},
  );
  return .65 * titles + .35 * combined;
}

final _word = RegExp(r'[\p{L}\p{N}]+', unicode: true);
const _commonWords = {
  'the',
  'and',
  'for',
  'with',
  'was',
  'that',
  'lost',
  'found',
  'sam',
  'ili',
  'koji',
  'koja',
  'bilo',
  'izgubljen',
  'izgubljeno',
  'pronađen',
  'pronađeno',
  'pronadjen',
  'pronadjeno',
};

Set<String> _tokens(String? text) => {
  for (final match in _word.allMatches(text?.toLowerCase() ?? ''))
    if (match[0]!.length > 1 && !_commonWords.contains(match[0])) match[0]!,
};

double _overlap(Set<String> left, Set<String> right) {
  final union = left.union(right);
  return union.isEmpty ? 0 : left.intersection(right).length / union.length;
}

double? _locationSimilarity(
  ReportMatchEvidence left,
  ReportMatchEvidence right,
) {
  final leftLat = left.latitude;
  final leftLng = left.longitude;
  final rightLat = right.latitude;
  final rightLng = right.longitude;
  if (leftLat != null &&
      leftLng != null &&
      rightLat != null &&
      rightLng != null) {
    double radians(double degrees) => degrees * pi / 180;
    final latitudeGap = sin(radians(rightLat - leftLat) / 2);
    final longitudeGap = sin(radians(rightLng - leftLng) / 2);
    final haversine =
        latitudeGap * latitudeGap +
        cos(radians(leftLat)) *
            cos(radians(rightLat)) *
            longitudeGap *
            longitudeGap;
    final distance = 12742000 * asin(sqrt(haversine.clamp(0.0, 1.0)));
    final overlap = (left.radius ?? 200) + (right.radius ?? 200);
    // Give nearby areas full credit and decay past their combined radii.
    return (1 - max(0, distance - overlap) / 5000).clamp(0.0, 1.0);
  }
  final leftPlace = _tokens(left.location);
  final rightPlace = _tokens(right.location);
  if (leftPlace.isEmpty || rightPlace.isEmpty) return null;
  return _overlap(leftPlace, rightPlace) * .8;
}

double? _timeSimilarity(ReportMatchEvidence left, ReportMatchEvidence right) {
  final leftDate = left.date;
  final rightDate = right.date;
  if (leftDate == null || rightDate == null) return null;
  final days = leftDate.difference(rightDate).inDays.abs();
  final dateScore = (1 - days / 30).clamp(0.0, 1.0);
  final leftMinutes = _minutes(left.time);
  final rightMinutes = _minutes(right.time);
  if (days != 0 || leftMinutes == null || rightMinutes == null) {
    return dateScore;
  }
  final hoursApart = (leftMinutes - rightMinutes).abs() / 60;
  return .8 * dateScore + .2 * (1 - hoursApart / 12).clamp(0.0, 1.0);
}

int? _minutes(String? time) {
  if (time == 'morning') return 9 * 60;
  if (time == null || !RegExp(r'^\d{2}:\d{2}$').hasMatch(time)) return null;
  return int.parse(time.substring(0, 2)) * 60 + int.parse(time.substring(3));
}

double? _photoSimilarity(List<Uint8List> left, List<Uint8List> right) {
  if (left.isEmpty || right.isEmpty) return null;
  var best = 0.0;
  for (final first in left) {
    for (final second in right) {
      var difference = 0;
      for (var index = 0; index < _fingerprintLength; index++) {
        difference += (first[index] - second[index]).abs();
      }
      final normalized = difference / (_fingerprintLength * 255);
      best = max(best, (1 - normalized * 2.5).clamp(0.0, 1.0));
    }
  }
  return best;
}
