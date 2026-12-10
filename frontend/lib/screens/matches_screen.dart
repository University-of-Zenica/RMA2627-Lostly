import 'package:flutter/material.dart';

import '../app/language.dart';
import '../components/profile_surface.dart';
import '../services/lostly_api_service.dart';
import 'chat_screen.dart';

class MatchesScreen extends StatefulWidget {
  const MatchesScreen({super.key, required this.api});

  final LostlyApiService api;

  @override
  State<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends State<MatchesScreen> {
  late Future<List<PersonalMatch>> _matches = widget.api.getPersonalMatches();
  String? _openingChat;

  void _reload() => setState(() {
    _matches = widget.api.getPersonalMatches();
  });

  Future<void> _openChat(PersonalMatch match) async {
    if (_openingChat != null) return;
    setState(() => _openingChat = match.id);
    try {
      final chat = await widget.api.openChat(match.id);
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => ChatScreen(chat: chat, apiService: widget.api),
        ),
      );
    } on LostlyApiException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: LocalizedText(
            'Razgovor trenutno nije dostupan.',
            'The conversation is unavailable right now.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _openingChat = null);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: profileAppBar(context.tr('Moja poklapanja', 'My matches')),
    backgroundColor: context.pageCanvas,
    body: FutureBuilder<List<PersonalMatch>>(
      future: _matches,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const LocalizedText(
                'Poklapanja trenutno nisu dostupna.',
                'Matches are unavailable.',
              ),
              TextButton(
                onPressed: _reload,
                child: const LocalizedText('Pokušaj ponovo', 'Try again'),
              ),
            ],
          );
        }
        final matches = snapshot.requireData;
        if (matches.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: LocalizedText(
                'Trenutno nema mogućih poklapanja.',
                'There are no possible matches right now.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: matches.length + 1,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            if (index == 0) {
              return LocalizedText(
                'Procjena sličnosti pokazuje koliko su prijave slične. Provjerite detalje prije dogovora o preuzimanju.',
                'Estimated similarity shows how closely the reports resemble each other. Check the details before arranging pickup.',
                style: TextStyle(color: context.panelMuted),
              );
            }
            final match = matches[index - 1];
            return _MatchCard(
              match: match,
              openingChat: _openingChat == match.id,
              onMessage: _openingChat == null ? () => _openChat(match) : null,
            );
          },
        );
      },
    ),
  );
}

class _MatchCard extends StatelessWidget {
  const _MatchCard({
    required this.match,
    required this.openingChat,
    required this.onMessage,
  });

  final PersonalMatch match;
  final bool openingChat;
  final VoidCallback? onMessage;

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleMedium;
    final labelStyle = TextStyle(color: context.panelMuted);
    final score = match.score;
    return ProfileSurface(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LocalizedText('Moja prijava', 'My report', style: labelStyle),
            Text(match.ownedReportTitle, style: titleStyle),
            const SizedBox(height: 12),
            if (match.candidateType == 'FOUND')
              LocalizedText(
                'Pronađeni predmet',
                'Found item',
                style: labelStyle,
              )
            else
              LocalizedText(
                'Izgubljeni predmet',
                'Lost item',
                style: labelStyle,
              ),
            Text(match.candidateTitle, style: titleStyle),
            if (match.location case final location? when location.isNotEmpty)
              Text(location, style: labelStyle),
            if (score != null) ...[
              const SizedBox(height: 12),
              Text(
                context.tr(
                  'Procjena sličnosti ${(score * 100).round()}%',
                  '${(score * 100).round()}% estimated similarity',
                ),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: onMessage,
              icon: openingChat
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.chat_bubble_outline),
              label: const LocalizedText(
                'Otvori razgovor',
                'Open conversation',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
