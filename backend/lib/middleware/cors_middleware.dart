import 'package:shelf/shelf.dart';

Middleware corsMiddleware() => (Handler innerHandler) {
  return (Request request) async {
    if (request.method == 'OPTIONS') {
      return Response(204, headers: _corsHeaders);
    }
    return (await innerHandler(request)).change(headers: _corsHeaders);
  };
};

const _corsHeaders = {
  'access-control-allow-origin': '*',
  'access-control-allow-methods': 'GET, POST, PATCH, DELETE, OPTIONS',
  'access-control-allow-headers': 'origin, content-type, accept, authorization',
};
