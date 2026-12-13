import 'dart:typed_data';

import 'package:image/image.dart' as image;
import 'package:lostly_api/services/report_match_scoring.dart';
import 'package:test/test.dart';

void main() {
  ReportMatchEvidence report({
    String title = 'Black leather wallet',
    String description = 'Small wallet with a brass zipper',
    double longitude = 18.410,
    int day = 10,
    String time = '09:00',
    List<Uint8List> photos = const [],
    String? category,
    List<String> colors = const [],
    String? communityId,
    String? eventId,
  }) => ReportMatchEvidence(
    title: title,
    description: description,
    latitude: 43.856,
    longitude: longitude,
    radius: 200,
    date: DateTime.utc(2026, 12, day),
    time: time,
    photos: photos,
    category: category,
    colors: colors,
    communityId: communityId,
    eventId: eventId,
  );

  test('matches similar reports without photos', () {
    final score = reportMatchScore(report(), report(title: 'Black Wallet'));
    expect(score, greaterThan(matchScoreThreshold));
    expect(score, lessThan(1));
  });

  test('occurrence date and time each affect similarity', () {
    final original = report();
    final same = reportMatchScore(original, report());
    expect(reportMatchScore(original, report(time: '18:00')), lessThan(same));
    expect(reportMatchScore(original, report(day: 27)), lessThan(same));
  });

  test('distance uses longitude as well as latitude', () {
    final original = report();
    final nearby = reportMatchScore(original, report(longitude: 18.420));
    expect(nearby, lessThan(1));
    expect(nearby, greaterThan(matchScoreThreshold));
    expect(reportMatchScore(original, report(longitude: 21)), isZero);
  });

  test('time and place alone do not match different items', () {
    expect(
      reportMatchScore(
        report(),
        report(title: 'Plastic keys', description: 'A car fob'),
      ),
      isZero,
    );
  });

  test(
    'evaluates and exposes category, color, location and group evidence',
    () {
      final evidence = report(
        category: 'wallet',
        colors: ['black'],
        communityId: 'community-1',
        eventId: 'event-1',
      );
      final evaluation = evaluateReportMatch(evidence, evidence);
      final reasons = {
        for (final reason in evaluation.reasons) reason['criterion']: reason,
      };

      expect(evaluation.score, 1);
      expect(reasons['category']?['matched'], isTrue);
      expect(reasons['color']?['matched'], isTrue);
      expect(reasons['location']?['distanceMeters'], 0);
      expect(reasons['community']?['matched'], isTrue);
      expect(reasons['event']?['matched'], isTrue);
    },
  );

  test('category mismatch lowers score without discarding other evidence', () {
    final evidence = report(category: 'wallet');
    final matchingCategory = evaluateReportMatch(
      evidence,
      report(category: 'wallet'),
    );
    final differentCategory = evaluateReportMatch(
      evidence,
      report(category: 'keys'),
    );

    expect(differentCategory.score, greaterThan(matchScoreThreshold));
    expect(differentCategory.score, lessThan(matchingCategory.score));
    expect(
      differentCategory.reasons.firstWhere(
        (reason) => reason['criterion'] == 'category',
      )['matched'],
      isFalse,
    );
  });

  test('compares image content across encodings and finds best photo pair', () {
    final source = image.Image(width: 32, height: 32);
    image.fill(source, color: image.ColorRgb8(25, 80, 150));
    image.fillRect(
      source,
      x1: 8,
      y1: 8,
      x2: 23,
      y2: 23,
      color: image.ColorRgb8(240, 210, 180),
    );
    final different = image.Image(width: 32, height: 32);
    image.fill(different, color: image.ColorRgb8(220, 240, 190));
    image.fillRect(
      different,
      x1: 8,
      y1: 8,
      x2: 23,
      y2: 23,
      color: image.ColorRgb8(10, 40, 20),
    );

    Uint8List fingerprint(Uint8List encoded) =>
        decodeMatchFingerprint(photoMatchFingerprint(encoded)!)!;

    final png = fingerprint(image.encodePng(source));
    final jpeg = fingerprint(image.encodeJpg(source, quality: 90));
    final unrelated = fingerprint(image.encodePng(different));
    final original = report(photos: [png]);
    expect(
      reportMatchScore(
        original,
        report(title: 'Billfold', description: '', photos: [unrelated, jpeg]),
      ),
      greaterThan(matchScoreThreshold),
    );
    expect(
      reportMatchScore(
        original,
        report(title: 'Billfold', description: '', photos: [unrelated]),
      ),
      isZero,
    );
    expect(
      reportMatchScore(original, report(photos: [unrelated])),
      lessThan(reportMatchScore(original, report(photos: [jpeg]))),
    );
  });

  test('ignores invalid and uniform images', () {
    final blank = image.Image(width: 8, height: 8);
    expect(photoMatchFingerprint(image.encodePng(blank)), isNull);
    expect(
      photoMatchFingerprint(Uint8List.fromList([137, 80, 78, 71])),
      isNull,
    );
  });
}
