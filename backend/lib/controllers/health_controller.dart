import 'package:shelf/shelf.dart';

import 'controller_helpers.dart';

class HealthController {
  Response health(Request request) => jsonResponse(200, {'status': 'ok'});
}
