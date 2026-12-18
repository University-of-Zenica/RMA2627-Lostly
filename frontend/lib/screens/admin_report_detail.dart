import 'package:flutter/material.dart';

import '../app/language.dart';
import '../components/profile_surface.dart';
import '../components/report_photo.dart';
import '../services/lostly_api_service.dart';

Future<void> openAdminReport(
  BuildContext context,
  LostlyApiService api,
  String id,
) => Navigator.push<void>(
  context,
  MaterialPageRoute(
    builder: (_) => _AdminReport(api: api, id: id),
  ),
);

class _AdminReport extends StatefulWidget {
  const _AdminReport({required this.api, required this.id});
  final LostlyApiService api;
  final String id;
  @override
  State<_AdminReport> createState() => _AdminReportState();
}

class _AdminReportState extends State<_AdminReport> {
  late Future<Map<String, dynamic>> report = widget.api.adminRequest(
    'GET',
    '/admin/reports/${widget.id}',
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: profileAppBar(context.tr('Objava', 'Post')),
    body: FutureBuilder(
      future: report,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: TextButton(
              onPressed: () => setState(
                () => report = widget.api.adminRequest(
                  'GET',
                  '/admin/reports/${widget.id}',
                ),
              ),
              child: const LocalizedText('Pokušaj ponovo', 'Try again'),
            ),
          );
        }
        final data = snapshot.data;
        if (data == null) {
          return const Center(child: CircularProgressIndicator());
        }
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              data['title'] as String,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              [
                data['author'],
                data['location'],
              ].whereType<String>().join(' · '),
            ),
            if (data['description'] != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(data['description'] as String),
              ),
            for (final photo in (data['photos'] as List).whereType<String>())
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: ReportPhoto(
                      url: photo,
                      placeholder: const Icon(
                        Icons.image_not_supported_outlined,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}
