import 'package:shelf/shelf.dart';

import '../repositories/report_repository.dart';
import 'controller_helpers.dart';

class ReportController {
  ReportController(this._repository);

  final ReportRepository _repository;

  Future<Response> list(Request request) async {
    final query = request.url.queryParameters['query']?.trim();
    final status = request.url.queryParameters['status']?.toUpperCase();
    final category = request.url.queryParameters['category']?.trim();
    final rawDaysBack = request.url.queryParameters['days_back'];
    final daysBack = rawDaysBack == null ? null : int.tryParse(rawDaysBack);
    final group = request.url.queryParameters['group']?.trim();
    final rawRadiusKm = request.url.queryParameters['radius_km'];
    final radiusKm = rawRadiusKm == null ? null : double.tryParse(rawRadiusKm);
    final latitude = double.tryParse(
      request.url.queryParameters['latitude'] ?? '43.8563',
    );
    final longitude = double.tryParse(
      request.url.queryParameters['longitude'] ?? '18.4130',
    );
    if (status != null && !{'LOST', 'FOUND'}.contains(status)) {
      return jsonResponse(400, {'message': 'Nepoznata vrsta prijave.'});
    }
    if (rawDaysBack != null &&
        (daysBack == null || !{1, 7, 30}.contains(daysBack))) {
      return jsonResponse(400, {'message': 'Nepoznat vremenski period.'});
    }
    if (rawRadiusKm != null &&
        (radiusKm == null ||
            !radiusKm.isFinite ||
            radiusKm < 0.5 ||
            radiusKm > 50)) {
      return jsonResponse(400, {
        'message': 'Poluprečnik mora biti između 0.5 i 50 km.',
      });
    }
    if (latitude == null ||
        longitude == null ||
        !latitude.isFinite ||
        !longitude.isFinite ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      return jsonResponse(400, {'message': 'Lokacija pretrage nije ispravna.'});
    }

    final reports = await _repository.searchReports(
      query: query == null || query.isEmpty ? null : query,
      status: status,
      category: category,
      daysBack: daysBack,
      group: group == null || group.isEmpty ? null : group,
      radiusKm: radiusKm,
      latitude: latitude,
      longitude: longitude,
    );
    return jsonResponse(200, {'reports': reports, 'count': reports.length});
  }
}
