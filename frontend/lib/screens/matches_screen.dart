import 'package:flutter/material.dart';

import '../app/language.dart';
import '../components/report_photo.dart';
import '../components/profile_surface.dart';
import '../models/item_report.dart';
import '../services/lostly_api_service.dart';
import '../theme/colors.dart';
import 'chat_screen.dart';
import 'item_details_screen.dart';
import 'profile_screen.dart';

class MatchesScreen extends StatefulWidget {
  const MatchesScreen({super.key, required this.api, this.initialLostItemId});

  final LostlyApiService api;
  final String? initialLostItemId;

  @override
  State<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends State<MatchesScreen> {
  late Future<MatchList> _matches = widget.api.getMatches(
    lostItemId: widget.initialLostItemId,
  );
  String? _selectedLostItemId;

  Future<void> _refresh() async {
    final next = widget.api.getMatches(lostItemId: _selectedLostItemId);
    setState(() {
      _matches = next;
    });
    try {
      await next;
    } on LostlyApiException {
      // FutureBuilder displays the retry action.
    }
  }

  void _selectItem(String id) {
    if (_selectedLostItemId == id) return;
    setState(() {
      _selectedLostItemId = id;
      _matches = widget.api.getMatches(lostItemId: id);
    });
  }

  Future<void> _showHelp() => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const LocalizedText('Kako rade poklapanja?', 'How matches work'),
      content: const LocalizedText(
        'Procjena upoređuje kategoriju, boju, vrijeme, lokaciju, opis i zajednicu. Ona pokazuje sličnost prijava, ali ne potvrđuje vlasništvo.',
        'The estimate compares category, color, time, location, description and community. It indicates similarity between reports, but does not prove ownership.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const LocalizedText('Razumijem', 'Got it'),
        ),
      ],
    ),
  );

  Future<void> _openDetails(MatchDetails match) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => MatchDetailsScreen(api: widget.api, matchId: match.id),
      ),
    );
    if (mounted) await _refresh();
  }

  Future<void> _addDetails(MatchLostItem report) async {
    try {
      final reports = await widget.api.getMyReports();
      if (!mounted) return;
      final item = reports.where((item) => item.id == report.id).firstOrNull;
      if (item == null) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => MyReportScreen(
            report: item,
            apiService: widget.api,
            editOnOpen: true,
          ),
        ),
      );
      if (mounted) await _refresh();
    } on LostlyApiException catch (error) {
      if (mounted) _showError(error.message);
    }
  }

  Future<void> _showFoundReports(MatchLostItem report) async {
    try {
      final reports = await widget.api.getMyReports();
      if (!mounted) return;
      final lostReport = reports
          .where((item) => item.id == report.id)
          .firstOrNull;
      if (lostReport == null) return;
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => _FoundReportsScreen(
            api: widget.api,
            category: lostReport.category,
          ),
        ),
      );
    } on LostlyApiException catch (error) {
      if (mounted) _showError(error.message);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.pageCanvas,
    appBar: AppBar(
      leading: const BackButton(),
      title: const LocalizedText('Poklapanja', 'Matches'),
      actions: [
        IconButton(
          tooltip: context.tr('Kako rade poklapanja?', 'How matches work'),
          onPressed: _showHelp,
          icon: const Icon(Icons.help_outline),
        ),
      ],
    ),
    body: FutureBuilder<MatchList>(
      future: _matches,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const LocalizedText(
                  'Poklapanja trenutno nisu dostupna.',
                  'Matches are unavailable right now.',
                ),
                TextButton(
                  onPressed: _refresh,
                  child: const LocalizedText('Pokušaj ponovo', 'Try again'),
                ),
              ],
            ),
          );
        }
        final data = snapshot.requireData;
        if (data.lostItems.isEmpty) return const _NoLostReports();
        final selected =
            data.lostItems
                .where((item) => item.id == _selectedLostItemId)
                .firstOrNull ??
            data.lostItems
                .where((item) => item.id == widget.initialLostItemId)
                .firstOrNull ??
            data.lostItems.first;
        _selectedLostItemId ??= selected.id;
        final matches = data.matches
            .where((match) => match.lostItem.id == selected.id)
            .toList();
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: data.lostItems.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final item = data.lostItems[index];
                    return _LostItemFilter(
                      item: item,
                      selected: item.id == selected.id,
                      onTap: () => _selectItem(item.id),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              const _InfoBanner(),
              const SizedBox(height: 16),
              if (matches.isEmpty)
                _EmptyMatches(
                  report: selected,
                  onAddDetails: () => _addDetails(selected),
                  onSearch: () => _showFoundReports(selected),
                )
              else
                for (final match in matches) ...[
                  _MatchCard(match: match, onTap: () => _openDetails(match)),
                  const SizedBox(height: 14),
                ],
            ],
          ),
        );
      },
    ),
  );
}

class _LostItemFilter extends StatelessWidget {
  const _LostItemFilter({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final MatchLostItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? LostlyColors.graphite : context.panelColor,
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 11),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.circle, size: 9, color: LostlyColors.lost),
            const SizedBox(width: 6),
            Text(
              item.title,
              style: TextStyle(
                color: selected ? Colors.white : context.panelText,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 6),
            if (item.matchCount > 0)
              DecoratedBox(
                decoration: BoxDecoration(
                  color: LostlyColors.signal,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 2,
                  ),
                  child: Text(
                    '${item.matchCount}',
                    style: const TextStyle(
                      color: LostlyColors.graphite,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              )
            else
              Text(
                '0',
                style: TextStyle(
                  color: selected ? Colors.white70 : context.panelMuted,
                  fontSize: 11,
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: context.isDark
          ? Theme.of(context).colorScheme.surfaceContainerHighest
          : const Color(0xFFE2E5E8),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        Icon(Icons.balance_outlined, color: context.panelMuted, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            context.tr(
              'Poklapanje je procjena sličnosti, ne dokaz vlasništva. Provjerite detalje prije susreta.',
              'A match estimates similarity, not ownership. Check the details before meeting.',
            ),
            style: TextStyle(
              color: context.panelMuted,
              fontSize: 12,
              height: 1.35,
            ),
          ),
        ),
      ],
    ),
  );
}

class _MatchCard extends StatelessWidget {
  const _MatchCard({required this.match, required this.onTap});

  final MatchDetails match;
  final VoidCallback onTap;

  MatchReason? _reason(String key) =>
      match.reasons.where((reason) => reason.criterion == key).firstOrNull;

  @override
  Widget build(BuildContext context) {
    final percent = match.similarityPercent ?? 0;
    final sameCommunity = _reason('community')?.matched == true;
    final sameEvent = _reason('event')?.matched == true;
    final distance = _reason('location')?.distanceMeters;
    final place =
        match.foundItem.communityName ??
        match.foundItem.location ??
        context.tr('Lokacija nije navedena', 'Location not provided');
    final communityName =
        match.foundItem.communityName ??
        match.foundItem.eventTitle ??
        context.tr('zajednica', 'community');
    final datePriority =
        _reason('date')?.detail ??
        context.tr('vremensko poklapanje', 'time overlap');
    final newMatch = {'new', 'pending'}.contains(match.status.toLowerCase());
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _ScoreBlocks(percent: percent),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(
                        percent >= 80 ? 'Vrlo slično' : 'Djelimično slično',
                        percent >= 80 ? 'Very similar' : 'Partially similar',
                      ),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      sameEvent
                          ? context.tr(
                              'Prioritet: isti događaj',
                              'Priority: same event',
                            )
                          : sameCommunity
                          ? context.tr(
                              'Prioritet: ista zajednica',
                              'Priority: same community',
                            )
                          : context.tr(
                              'Prioritet: $datePriority',
                              'Priority: $datePriority',
                            ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: context.panelMuted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              if (newMatch) const _NewBadge(),
            ],
          ),
          const SizedBox(height: 8),
          ProfileSurface(
            radius: 15,
            child: Padding(
              padding: const EdgeInsets.all(11),
              child: Row(
                children: [
                  const Icon(Icons.circle, size: 10, color: Color(0xFFE6EAED)),
                  const SizedBox(width: 9),
                  _ItemGlyph(report: match.foundItem),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _TypeLabel(found: true),
                        const SizedBox(height: 3),
                        Text(
                          match.foundItem.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE8EAEC),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  place.length > 10
                                      ? place.substring(0, 10).toUpperCase()
                                      : place.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                distance == null
                                    ? context.tr(
                                        'Lokacija prijave',
                                        'Report location',
                                      )
                                    : context.tr(
                                        '$distance m od vašeg mjesta',
                                        '$distance m from your location',
                                      ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: context.panelMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 18),
                ],
              ),
            ),
          ),
          const SizedBox(height: 7),
          Wrap(
            spacing: 5,
            runSpacing: 5,
            children: [
              if (_reason('category')?.matched == true)
                const _ReasonTag(
                  label: 'Kategorija',
                  english: 'Category',
                  icon: Icons.check,
                  color: Color(0xFFD8EEE6),
                ),
              if (_reason('color')?.matched == true)
                const _ReasonTag(
                  label: 'Boja',
                  english: 'Color',
                  icon: Icons.check,
                  color: Color(0xFFD8EEE6),
                ),
              if (_reason('date')?.matched == true)
                const _ReasonTag(
                  label: 'Isti dan',
                  english: 'Same day',
                  icon: Icons.check,
                  color: Color(0xFFD8EEE6),
                ),
              if ((_reason('description')?.wordCount ?? 0) > 0)
                _ReasonTag(
                  label: 'Opis ${_reason('description')!.wordCount} riječi',
                  english:
                      'Description ${_reason('description')!.wordCount} words',
                  icon: Icons.notes_outlined,
                  color: const Color(0xFFE2E5E8),
                ),
              if (sameCommunity)
                _ReasonTag(
                  label: 'Ista grupa, $communityName',
                  english: 'Same group, $communityName',
                  icon: Icons.groups_outlined,
                  color: const Color(0xFFDCE7FC),
                  foreground: const Color(0xFF2457C5),
                ),
              if (sameEvent)
                _ReasonTag(
                  label: match.foundItem.eventTitle ?? 'Isti događaj',
                  english: match.foundItem.eventTitle ?? 'Same event',
                  icon: Icons.event_available_outlined,
                  color: LostlyColors.signalSoft,
                  foreground: LostlyColors.graphite,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ScoreBlocks extends StatelessWidget {
  const _ScoreBlocks({required this.percent});

  final int percent;

  @override
  Widget build(BuildContext context) {
    final digits = percent.clamp(0, 100).toString().padLeft(2, '0').split('');
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final digit in digits)
          Container(
            width: 23,
            height: 32,
            margin: const EdgeInsets.only(right: 2),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: LostlyColors.graphite,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              digit,
              style: const TextStyle(
                color: Colors.white,
                fontFamily: 'Barlow Condensed',
                fontSize: 22,
                fontWeight: FontWeight.w900,
                height: 1,
              ),
            ),
          ),
        Container(
          width: 22,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: LostlyColors.graphite,
            borderRadius: BorderRadius.circular(4),
          ),
          child: const Text(
            '%',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _NewBadge extends StatelessWidget {
  const _NewBadge();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: LostlyColors.signalSoft,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: const LocalizedText(
        'Novo',
        'New',
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
      ),
    ),
  );
}

class _TypeLabel extends StatelessWidget {
  const _TypeLabel({required this.found});

  final bool found;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: found ? LostlyColors.found : LostlyColors.lost,
      borderRadius: BorderRadius.circular(5),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      child: Text(
        context.tr(
          found ? 'PRONAĐENO' : 'IZGUBLJENO',
          found ? 'FOUND' : 'LOST',
        ),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w900,
        ),
      ),
    ),
  );
}

class _ItemGlyph extends StatelessWidget {
  const _ItemGlyph({required this.report});

  final MatchReport report;

  @override
  Widget build(BuildContext context) => Container(
    width: 50,
    height: 50,
    decoration: BoxDecoration(
      color: report.colors.contains('brown')
          ? const Color(0xFFE5DED2)
          : const Color(0xFF2A2D30),
      borderRadius: BorderRadius.circular(9),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(9),
      child: ReportPhoto(
        url: report.photoUrl,
        placeholder: Icon(
          _iconForCategory(report.category),
          color: report.colors.contains('brown')
              ? const Color(0xFF80664A)
              : Colors.white,
          size: 24,
        ),
      ),
    ),
  );

  IconData _iconForCategory(String? category) {
    final value = category?.toLowerCase() ?? '';
    if (value.contains('key') || value.contains('ključ')) {
      return Icons.key_outlined;
    }
    if (value.contains('phone') || value.contains('telefon')) {
      return Icons.smartphone_outlined;
    }
    if (value.contains('document') || value.contains('dokumen')) {
      return Icons.description_outlined;
    }
    if (value.contains('wallet') || value.contains('novčanik')) {
      return Icons.account_balance_wallet_outlined;
    }
    return Icons.inventory_2_outlined;
  }
}

class _ReasonTag extends StatelessWidget {
  const _ReasonTag({
    required this.label,
    required this.english,
    required this.icon,
    required this.color,
    this.foreground,
  });

  final String label;
  final String english;
  final IconData icon;
  final Color color;
  final Color? foreground;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: foreground ?? const Color(0xFF087A5C)),
          const SizedBox(width: 4),
          Text(
            context.tr(label, english),
            style: TextStyle(
              color: foreground ?? const Color(0xFF28594B),
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
  );
}

class _EmptyMatches extends StatelessWidget {
  const _EmptyMatches({
    required this.report,
    required this.onAddDetails,
    required this.onSearch,
  });

  final MatchLostItem report;
  final VoidCallback onAddDetails;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(10, 34, 10, 12),
    child: Column(
      children: [
        const _LostTicket(),
        const SizedBox(height: 36),
        const Text(
          'Još nema poklapanja',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Barlow Condensed',
            fontSize: 25,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 12),
        const LocalizedText(
          'Svaku novu prijavu pronađenog predmeta poredimo s vašom prijavom. Javit ćemo vam čim pronađemo nešto slično.',
          'Every new found-item report is compared with yours. We will let you know when something looks similar.',
          textAlign: TextAlign.center,
          style: TextStyle(color: LostlyColors.mutedText, height: 1.5),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: onAddDetails,
            style: FilledButton.styleFrom(
              backgroundColor: LostlyColors.graphite,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(54),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
            icon: const Icon(Icons.edit_outlined),
            label: const LocalizedText('Dodaj još detalja', 'Add more details'),
          ),
        ),
        TextButton(
          onPressed: onSearch,
          child: LocalizedText(
            'Pregledaj pronađene ${report.title}',
            'Browse found ${report.title}',
            style: const TextStyle(
              color: LostlyColors.graphite,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 14),
        const LocalizedText(
          'Više detalja, poput boje priveska ili marke auta, znači tačnija poklapanja.',
          'More details, such as a keychain color or car make, can improve match estimates.',
          textAlign: TextAlign.center,
          style: TextStyle(color: LostlyColors.mutedText, fontSize: 11),
        ),
      ],
    ),
  );
}

class _LostTicket extends StatelessWidget {
  const _LostTicket();

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: -0.08,
    child: Container(
      width: 150,
      padding: const EdgeInsets.fromLTRB(19, 13, 19, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [_TypeLabel(found: false), SizedBox(height: 8), _Barcode()],
      ),
    ),
  );
}

class _Barcode extends StatelessWidget {
  const _Barcode();

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 22,
    child: Row(
      children: [
        for (final width in const [
          1,
          2,
          1,
          3,
          1,
          2,
          1,
          4,
          1,
          2,
          1,
          3,
          1,
          2,
          2,
          1,
          3,
          1,
          2,
          1,
        ])
          Container(
            width: width.toDouble(),
            margin: const EdgeInsets.only(right: 1),
            color: LostlyColors.graphite,
          ),
      ],
    ),
  );
}

class _NoLostReports extends StatelessWidget {
  const _NoLostReports();

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.search_off_outlined, size: 48),
          const SizedBox(height: 14),
          const LocalizedText(
            'Nema otvorenih izgubljenih prijava.',
            'No open lost-item reports.',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            context.tr(
              'Poklapanja će se pojaviti kada prijavite izgubljeni predmet.',
              'Matches will appear after you report a lost item.',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(color: context.panelMuted),
          ),
        ],
      ),
    ),
  );
}

class MatchDetailsScreen extends StatefulWidget {
  const MatchDetailsScreen({
    super.key,
    required this.api,
    required this.matchId,
  });

  final LostlyApiService api;
  final String matchId;

  @override
  State<MatchDetailsScreen> createState() => _MatchDetailsScreenState();
}

class _MatchDetailsScreenState extends State<MatchDetailsScreen> {
  late Future<MatchDetails> _details = widget.api.getMatchDetails(
    widget.matchId,
  );
  bool _busy = false;

  Future<void> _openChat() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final chat = await widget.api.openChat(widget.matchId);
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => ChatScreen(chat: chat, apiService: widget.api),
        ),
      );
    } on LostlyApiException catch (error) {
      if (mounted) _showError(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _claim() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.api.claimMatch(widget.matchId);
      if (!mounted) return;
      final chat = await widget.api.openChat(widget.matchId);
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => ChatScreen(chat: chat, apiService: widget.api),
        ),
      );
      if (mounted) Navigator.of(context).pop(true);
    } on LostlyApiException catch (error) {
      if (mounted) _showError(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _dismiss() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.api.dismissMatch(widget.matchId);
      if (mounted) Navigator.of(context).pop(true);
    } on LostlyApiException catch (error) {
      if (mounted) _showError(error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.pageCanvas,
    appBar: AppBar(
      leading: const BackButton(),
      title: const LocalizedText('Moguće poklapanje', 'Possible match'),
      actions: [
        PopupMenuButton<String>(
          onSelected: (action) {
            if (action == 'dismiss') _dismiss();
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              value: 'dismiss',
              child: const LocalizedText('Nije moje, sakrij', 'Not mine, hide'),
            ),
          ],
        ),
      ],
    ),
    body: FutureBuilder<MatchDetails>(
      future: _details,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return Center(
            child: TextButton(
              onPressed: () => setState(
                () => _details = widget.api.getMatchDetails(widget.matchId),
              ),
              child: const LocalizedText(
                'Detalji nisu učitani. Pokušaj ponovo.',
                'Could not load match details. Try again.',
              ),
            ),
          );
        }
        final match = snapshot.requireData;
        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
                children: [
                  _MatchConnection(match: match),
                  const SizedBox(height: 12),
                  _ReasonPanel(match: match),
                  const SizedBox(height: 12),
                  const _CautionBanner(),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 5),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _busy ? null : _openChat,
                            icon: const Icon(Icons.chat_bubble_outline),
                            label: const LocalizedText('Poruka', 'Message'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(50),
                              foregroundColor: context.panelText,
                              side: BorderSide(color: context.panelOutline),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: FilledButton(
                            onPressed: _busy ? null : _claim,
                            style: FilledButton.styleFrom(
                              backgroundColor: LostlyColors.signal,
                              foregroundColor: LostlyColors.graphite,
                              minimumSize: const Size.fromHeight(50),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: _busy
                                ? const SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const LocalizedText(
                                    'Ovo je moje',
                                    'This is mine',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                    TextButton(
                      onPressed: _busy ? null : _dismiss,
                      child: const LocalizedText(
                        'Nije moje, sakrij',
                        'Not mine, hide',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _MatchConnection extends StatelessWidget {
  const _MatchConnection({required this.match});

  final MatchDetails match;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 180,
    child: Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _ConnectionPainter(
              color: context.panelText,
              dark: context.isDark,
            ),
          ),
        ),
        Positioned(
          left: 0,
          top: 8,
          width: MediaQuery.sizeOf(context).width * .61,
          child: _ConnectionItem(report: match.lostItem, found: false),
        ),
        Positioned(
          right: 2,
          top: 20,
          child: _ScoreBlocks(percent: match.similarityPercent ?? 0),
        ),
        Positioned(
          right: 0,
          bottom: 8,
          width: MediaQuery.sizeOf(context).width * .61,
          child: _ConnectionItem(report: match.foundItem, found: true),
        ),
      ],
    ),
  );
}

class _ConnectionItem extends StatelessWidget {
  const _ConnectionItem({required this.report, required this.found});

  final MatchReport report;
  final bool found;

  @override
  Widget build(BuildContext context) => ProfileSurface(
    radius: 17,
    child: Padding(
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          _ItemGlyph(report: report),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _TypeLabel(found: found),
                const SizedBox(height: 4),
                Text(
                  found
                      ? report.title
                      : context.tr(
                          'Vaš: ${report.title}',
                          'Yours: ${report.title}',
                        ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _ConnectionPainter extends CustomPainter {
  const _ConnectionPainter({required this.color, required this.dark});

  final Color color;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..moveTo(12, 35)
      ..cubicTo(
        10,
        size.height - 2,
        size.width * .35,
        size.height,
        size.width * .48,
        size.height * .68,
      );
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_ConnectionPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.dark != dark;
}

class _ReasonPanel extends StatelessWidget {
  const _ReasonPanel({required this.match});

  final MatchDetails match;

  @override
  Widget build(BuildContext context) => ProfileSurface(
    radius: 17,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      child: Column(
        children: [
          for (final (index, label) in [
            ('category', 'Kategorija', 'Category'),
            ('color', 'Boja', 'Color'),
            ('date', 'Datum', 'Date'),
            ('location', 'Lokacija', 'Location'),
            ('description', 'Opis', 'Description'),
            ('community', 'Zajednica', 'Community'),
            if (match.reasons.any((reason) => reason.criterion == 'event'))
              ('event', 'Događaj', 'Event'),
          ].indexed) ...[
            if (index > 0) Divider(height: 1, color: context.panelOutline),
            _ReasonRow(
              match: match,
              criterion: label.$1,
              bosnian: label.$2,
              english: label.$3,
            ),
          ],
        ],
      ),
    ),
  );
}

class _ReasonRow extends StatelessWidget {
  const _ReasonRow({
    required this.match,
    required this.criterion,
    required this.bosnian,
    required this.english,
  });

  final MatchDetails match;
  final String criterion;
  final String bosnian;
  final String english;

  @override
  Widget build(BuildContext context) {
    final reason = match.reasons
        .where((reason) => reason.criterion == criterion)
        .firstOrNull;
    final value = switch (criterion) {
      'category' => context.tr(
        reason?.matched == true ? 'Ista kategorija' : 'Kategorija različita',
        reason?.matched == true ? 'Same category' : 'Different category',
      ),
      'color' => _colors(context, match),
      'date' => _date(context, match, reason),
      'location' =>
        reason?.distanceMeters == null
            ? reason?.detail ?? context.tr('Nije dostupno', 'Unavailable')
            : context.tr(
                '${reason!.distanceMeters} m udaljeno',
                '${reason.distanceMeters} m away',
              ),
      'description' =>
        reason?.words.isNotEmpty == true
            ? '${reason!.words.length} ${context.tr('riječi', 'words')}: ${reason.words.take(3).join(', ')}'
            : reason?.detail ?? context.tr('Nema podudaranja', 'No overlap'),
      'community' => _community(match, reason, context),
      'event' =>
        reason?.matched == true
            ? match.foundItem.eventTitle ??
                  context.tr('Isti događaj', 'Same event')
            : context.tr('Nema zajedničkog događaja', 'No shared event'),
      _ => reason?.detail ?? '',
    };
    final partial =
        criterion == 'description' && reason?.words.isNotEmpty == true;
    final color = reason?.matched == true && !partial
        ? const Color(0xFF00876A)
        : partial
        ? const Color(0xFFAD7900)
        : context.panelMuted;
    return SizedBox(
      height: 36,
      child: Row(
        children: [
          Icon(
            reason?.matched == true && !partial
                ? Icons.check_circle_outline
                : partial
                ? Icons.radio_button_checked
                : Icons.circle_outlined,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: LocalizedText(
              bosnian,
              english,
              style: TextStyle(fontSize: 12, color: context.panelText),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 11, color: context.panelMuted),
            ),
          ),
        ],
      ),
    );
  }

  String _colors(BuildContext context, MatchDetails match) {
    final common = match.lostItem.colors
        .where(match.foundItem.colors.contains)
        .toList();
    if (common.isNotEmpty) {
      return common
          .map((value) {
            final color = LostlyColors.itemPalette
                .where((entry) => entry.$1 == value)
                .firstOrNull;
            return color == null ? value : context.tr(color.$2, color.$3);
          })
          .join(' i ');
    }
    final reason = match.reasons
        .where((reason) => reason.criterion == criterion)
        .firstOrNull;
    return reason?.detail ?? context.tr('Boja nije navedena', 'Not provided');
  }

  String _date(BuildContext context, MatchDetails match, MatchReason? reason) {
    final detail = reason?.detail ?? '';
    if (detail.isNotEmpty) return detail;
    final date = match.lostItem.occurredOn;
    return date ?? context.tr('Datum nije naveden', 'Date not provided');
  }

  String _community(
    MatchDetails match,
    MatchReason? reason,
    BuildContext context,
  ) {
    if (reason?.matched == true) {
      return match.foundItem.communityName ??
          match.foundItem.eventTitle ??
          context.tr('Ista zajednica', 'Same community');
    }
    return reason?.detail ??
        context.tr('Nije ista zajednica', 'Different community');
  }
}

class _CautionBanner extends StatelessWidget {
  const _CautionBanner();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
    decoration: BoxDecoration(
      color: LostlyColors.signalSoft,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        const Icon(Icons.balance_outlined, size: 19, color: Color(0xFF6D5100)),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            context.tr(
              'Ovo je procjena, ne dokaz. Pronalazač će vas pitati za detalj koji samo vlasnik zna.',
              'This is an estimate, not proof. The finder may ask you for a detail only the owner would know.',
            ),
            style: const TextStyle(
              color: Color(0xFF614B10),
              fontSize: 12,
              height: 1.35,
            ),
          ),
        ),
      ],
    ),
  );
}

class _FoundReportsScreen extends StatefulWidget {
  const _FoundReportsScreen({required this.api, required this.category});

  final LostlyApiService api;
  final String category;

  @override
  State<_FoundReportsScreen> createState() => _FoundReportsScreenState();
}

class _FoundReportsScreenState extends State<_FoundReportsScreen> {
  late Future<List<ItemReport>> _reports = widget.api.getReports(
    status: 'FOUND',
    category: widget.category,
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.pageCanvas,
    appBar: AppBar(
      title: Text(
        context.tr(
          'Pronađeno: ${context.categoryLabel(widget.category)}',
          'Found: ${context.categoryLabel(widget.category)}',
        ),
      ),
    ),
    body: FutureBuilder<List<ItemReport>>(
      future: _reports,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: TextButton(
              onPressed: () => setState(
                () => _reports = widget.api.getReports(
                  status: 'FOUND',
                  category: widget.category,
                ),
              ),
              child: const LocalizedText(
                'Pretraga nije dostupna. Pokušaj ponovo.',
                'Search is unavailable. Try again.',
              ),
            ),
          );
        }
        final reports = snapshot.requireData
            .where((report) => report.isFound)
            .toList();
        if (reports.isEmpty) {
          return const Center(
            child: LocalizedText(
              'Trenutno nema pronađenih prijava u ovoj kategoriji.',
              'There are no found reports in this category yet.',
              textAlign: TextAlign.center,
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: reports.length,
          separatorBuilder: (_, _) => const SizedBox(height: 9),
          itemBuilder: (context, index) {
            final report = reports[index];
            return ProfileSurface(
              child: ListTile(
                leading: const Icon(Icons.inventory_2_outlined),
                title: Text(report.title),
                subtitle: Text(report.location ?? report.category),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) =>
                        ItemDetailsScreen(report: report, api: widget.api),
                  ),
                ),
              ),
            );
          },
        );
      },
    ),
  );
}
