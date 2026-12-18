import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/database_connection.dart';

class EmailService {
  Future<void> sendPasswordReset(String email, String link) async {
    final response = await http.post(
      Uri.parse('https://api.resend.com/emails'),
      headers: {
        'authorization': 'Bearer ${environmentValue('RESEND_API_KEY', '')}',
        'content-type': 'application/json',
      },
      body: jsonEncode({
        'from': 'Lostly <onboarding@resend.dev>',
        'to': [email],
        'subject': 'Nova lozinka za Lostly',
        'html':
            '<p><a href="${htmlEscape.convert(link)}">Postavite novu lozinku</a></p>'
            '<p>Link važi 15 minuta.</p>',
      }),
    );
    if (response.statusCode != 200) {
      stderr.writeln('Resend greška: ${response.body}');
    }
  }
}
