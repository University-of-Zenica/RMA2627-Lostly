import 'item_details_screen.dart';
import 'map_screen.dart';
import '../app/language.dart';
import 'incident_receipt.dart';
import 'incident_screen.dart';

import 'package:flutter/material.dart';

import '../components/profile_surface.dart';
import '../components/report_photo.dart';
import '../models/item_report.dart';
import '../models/lostly_user.dart';
import '../navigation/lostly_navigation.dart';
import '../services/lostly_api_service.dart';
import '../theme/colors.dart';
import 'chat_list_screen.dart';
import 'chat_screen.dart';
import 'communities_screen.dart';
import 'edit_profile_screen.dart';
import 'settings_screen.dart';
import 'admin_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.user,
    required this.apiService,
  });

  final LostlyUser user;
  final LostlyApiService apiService;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late LostlyUser _user = widget.user;
  late Future<_ProfileData> _profile = _loadProfile();
  bool _showClosed = false;

  Future<_ProfileData> _loadProfile() async {
    final values = await Future.wait<Object>([
      widget.apiService.getMyReports(),
      widget.apiService.getProfileSummary(),
    ]);
    return _ProfileData(
      values[0] as List<ItemReport>,
      values[1] as ProfileSummary,
    );
  }

  void _reload() {
    final next = _loadProfile();
    setState(() {
      _profile = next;
    });
  }

  Future<void> _editProfile() async {
    final updatedUser = await Navigator.of(context).push<LostlyUser>(
      MaterialPageRoute<LostlyUser>(
        builder: (_) =>
            EditProfileScreen(user: _user, apiService: widget.apiService),
      ),
    );
    if (updatedUser != null && mounted) {
      setState(() => _user = updatedUser);
    }
  }

  void _openSettings() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(apiService: widget.apiService),
      ),
    );
  }

  Future<void> _showProfileList(
    String title,
    List<String> entries,
  ) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            title: Text(
              title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
          ),
          if (entries.isEmpty)
            const ListTile(title: LocalizedText('Nema unosa.', 'No entries.')),
          for (final entry in entries) ListTile(title: Text(entry)),
        ],
      ),
    ),
  );

  Future<void> _openChats() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            ChatListScreen(user: _user, apiService: widget.apiService),
      ),
    );
    if (mounted) _reload();
  }

  Future<void> _openReport(ItemReport report) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            MyReportScreen(report: report, apiService: widget.apiService),
      ),
    );
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.pageCanvas,
    body: SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          final next = _loadProfile();
          setState(() {
            _profile = next;
          });
          try {
            await next;
          } on LostlyApiException {
            // The FutureBuilder displays the retry action.
          }
        },
        child: FutureBuilder<_ProfileData>(
          future: _profile,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                children: [
                  const SizedBox(height: 180),
                  const Center(
                    child: LocalizedText(
                      'Profil se trenutno ne može učitati.',
                      'Could not load the profile.',
                    ),
                  ),
                  Center(
                    child: TextButton(
                      onPressed: _reload,
                      child: const LocalizedText('Pokušaj ponovo', 'Try again'),
                    ),
                  ),
                ],
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final data = snapshot.data!;
            final reports = data.reports
                .where((report) => report.isClosed == _showClosed)
                .toList();
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (_user.isAdmin)
                      TextButton.icon(
                        onPressed: () => Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (_) => AdminScreen(
                              user: _user,
                              api: widget.apiService,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.admin_panel_settings_outlined),
                        label: const LocalizedText(
                          'Administracija',
                          'Administration',
                        ),
                      ),
                    IconButton(
                      tooltip: context.tr('Postavke', 'Settings'),
                      onPressed: _openSettings,
                      icon: const Icon(Icons.settings_outlined, size: 28),
                    ),
                  ],
                ),
                Row(
                  children: [
                    ProfileAvatar(
                      name: _user.name,
                      image: profileAvatarImage(_user.avatar),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _user.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Barlow Condensed',
                              fontSize: 30,
                              height: 1.05,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            [
                              ?_user.city,
                              if (_user.createdAt case final date?)
                                context.tr(
                                  'članstvo od ${date.year}.',
                                  'member since ${date.year}',
                                ),
                            ].join(', '),
                            style: TextStyle(
                              color: context.panelMuted,
                              fontSize: 15,
                            ),
                          ),
                          TextButton(
                            onPressed: _editProfile,
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(0, 30),
                              alignment: Alignment.centerLeft,
                              foregroundColor: context.panelText,
                              textStyle: const TextStyle(
                                decoration: TextDecoration.underline,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            child: const LocalizedText(
                              'Uredi profil',
                              'Edit profile',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _StatPill(
                      icon: Icons.volunteer_activism_outlined,
                      label: context.tr(
                        _returnedLabel(data.summary.returned),
                        '${data.summary.returned} returned',
                      ),
                      color: const Color(0xFFD8EEE7),
                      foreground: LostlyColors.found,
                    ),
                    _StatPill(
                      label: context.tr(
                        _activeLabel(
                          data.reports
                              .where((report) => !report.isClosed)
                              .length,
                        ),
                        '${data.reports.where((report) => !report.isClosed).length} active',
                      ),
                      color: Theme.of(context).colorScheme.surfaceContainerHigh,
                      foreground: context.panelMuted,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: _SummaryCard(
                        icon: Icons.groups,
                        label: context.tr('Zajednice', 'Communities'),
                        value: data.summary.communities,
                        onTap: () => _showProfileList(
                          context.tr('Zajednice', 'Communities'),
                          data.summary.communityNames,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 7,
                      child: _SummaryCard(
                        icon: Icons.shield_outlined,
                        label: context.tr(
                          'Sigurnosne prijave',
                          'Safety reports',
                        ),
                        value: data.summary.incidents,
                        onTap: () =>
                            openSafetyReports(context, widget.apiService),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      _ReportTab(
                        label:
                            '${context.tr('Aktivne', 'Active')} ${data.reports.where((report) => !report.isClosed).length}',
                        selected: !_showClosed,
                        onTap: () => setState(() => _showClosed = false),
                      ),
                      _ReportTab(
                        label:
                            '${context.tr('Zatvorene', 'Closed')} ${data.reports.where((report) => report.isClosed).length}',
                        selected: _showClosed,
                        onTap: () => setState(() => _showClosed = true),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (reports.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 36),
                    child: Center(
                      child: Text(
                        _showClosed
                            ? context.tr(
                                'Još nemate zatvorenih prijava.',
                                'No closed reports yet.',
                              )
                            : context.tr(
                                'Nemate aktivnih prijava.',
                                'No active reports.',
                              ),
                        style: TextStyle(color: context.panelMuted),
                      ),
                    ),
                  )
                else
                  for (final report in reports)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _ProfileReportCard(
                        report: report,
                        onTap: () => _openReport(report),
                      ),
                    ),
              ],
            );
          },
        ),
      ),
    ),
    bottomNavigationBar: FutureBuilder<_ProfileData>(
      future: _profile,
      builder: (context, snapshot) => LostlyNavigation(
        apiService: widget.apiService,
        selectedIndex: 4,
        unreadMessages: snapshot.data?.summary.unreadMessages ?? 0,
        onDestinationSelected: (index) {
          if (index == 0) {
            Navigator.of(context).popUntil(
              (route) => route.settings.name == '/home' || route.isFirst,
            );
          } else if (index == 2) {
            Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) =>
                    CommunitiesScreen(user: _user, api: widget.apiService),
              ),
            );
          } else if (index == 3) {
            _openChats();
          } else if (index == 1) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => MapScreen(api: widget.apiService, user: _user),
              ),
            );
          }
        },
      ),
    ),
  );
}

class _ProfileData {
  const _ProfileData(this.reports, this.summary);

  final List<ItemReport> reports;
  final ProfileSummary summary;
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.label,
    required this.color,
    required this.foreground,
    this.icon,
  });

  final String label;
  final Color color;
  final Color foreground;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 18, color: foreground),
          const SizedBox(width: 6),
        ],
        Text(
          label,
          style: TextStyle(color: foreground, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final int value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ProfileSurface(
    radius: 14,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 23),
            const SizedBox(width: 8),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$label $value',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ReportTab extends StatelessWidget {
  const _ReportTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? context.panelColor : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color(0x10000000),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: selected ? context.panelText : context.panelMuted,
          ),
        ),
      ),
    ),
  );
}

class _ProfileReportCard extends StatelessWidget {
  const _ProfileReportCard({required this.report, required this.onTap});

  final ItemReport report;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = report.isFound ? LostlyColors.found : LostlyColors.lost;
    return ProfileSurface(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _TicketHole(),
                  const SizedBox(width: 9),
                  _ItemIcon(report: report, size: 56),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 3,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _StatusTag(
                              label: report.isFound
                                  ? context.tr('PRONAĐENO', 'FOUND')
                                  : context.tr('IZGUBLJENO', 'LOST'),
                              color: color,
                            ),
                            Text(
                              _dateLabel(context, report.createdAt),
                              style: TextStyle(color: context.panelMuted),
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        Text(
                          report.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Divider(height: 24, color: context.panelOutline),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        report.code,
                        style: TextStyle(
                          fontFamily: 'Barlow Condensed',
                          color: context.panelMuted,
                          fontSize: 15,
                          letterSpacing: .8,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      flex: 3,
                      child: Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (report.isClosed)
                            _StatusTag(
                              label: _closedLabel(
                                context,
                                report.closedReason,
                              ).toUpperCase(),
                              color: profileMint,
                              foreground: LostlyColors.found,
                            )
                          else if (report.matchCount == 0)
                            const LocalizedText(
                              'Bez poklapanja',
                              'No matches',
                              style: TextStyle(
                                color: LostlyColors.mutedText,
                                fontSize: 12,
                              ),
                            )
                          else ...[
                            _StatusTag(
                              label: '${report.matchCount}',
                              icon: Icons.join_inner,
                              color: const Color(0xFFFFE49B),
                              foreground: LostlyColors.graphite,
                            ),
                            if (report.requestStatus case final status?)
                              _StatusTag(
                                label: _requestLabel(context, status),
                                color: const Color(0xFFFFE49B),
                                foreground: const Color(0xFF594300),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MyReportScreen extends StatefulWidget {
  const MyReportScreen({
    super.key,
    required this.report,
    required this.apiService,
    this.showMatchesOnOpen = false,
    this.editOnOpen = false,
  });

  final ItemReport report;
  final LostlyApiService apiService;
  final bool showMatchesOnOpen;
  final bool editOnOpen;

  @override
  State<MyReportScreen> createState() => _MyReportScreenState();
}

class _MyReportScreenState extends State<MyReportScreen> {
  late ItemReport _report = widget.report;
  late Future<List<ReportMatch>> _matches = _loadMatches();
  ReportMatch? _returnMatch;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    if (widget.editOnOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _editReport();
      });
    }
    if (widget.showMatchesOnOpen) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _showInitialMatches(),
      );
    }
  }

  Future<void> _showInitialMatches() async {
    if (!mounted) return;
    try {
      final matches = await _matches;
      if (mounted &&
          matches.isNotEmpty &&
          ModalRoute.isCurrentOf(context) == true) {
        _showMatches(matches);
      }
    } on LostlyApiException {
      // The activity timeline already shows a retry action.
    }
  }

  Future<List<ReportMatch>> _loadMatches() async {
    final matches = await widget.apiService.getReportMatches(_report.id);
    _returnMatch = matches
        .where(
          (match) =>
              match.requestStatus == 'PENDING' ||
              match.requestStatus == 'ACCEPTED',
        )
        .firstOrNull;
    return matches;
  }

  Future<void> _editReport() async {
    final edited = await showModalBottomSheet<ItemReport>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          _EditReportSheet(report: _report, apiService: widget.apiService),
    );
    if (edited != null && mounted) setState(() => _report = edited);
  }

  Future<void> _closeReport() async {
    final returnMatch = _returnMatch;
    final reason = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CloseReportSheet(
        report: _report,
        returnRecipient: returnMatch == null
            ? null
            : _report.isFound
            ? returnMatch.requester
            : returnMatch.reporter,
      ),
    );
    if (reason == null || !mounted) return;
    setState(() => _isSubmitting = true);
    try {
      await widget.apiService.closeReport(reportId: _report.id, reason: reason);
      if (mounted) Navigator.of(context).pop(true);
    } on LostlyApiException catch (error) {
      if (mounted) _showError(error.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _reportProblem() async {
    if (await reportProblem(context, widget.apiService, _report) == true &&
        mounted) {
      Navigator.pop(context, true);
    }
  }

  void _retryMatches() {
    final next = _loadMatches();
    setState(() {
      _matches = next;
    });
  }

  Future<void> _openChat(ReportMatch match) async {
    try {
      final chat = await widget.apiService.openChat(match.id);
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => ChatScreen(chat: chat, apiService: widget.apiService),
        ),
      );
    } on LostlyApiException catch (error) {
      if (mounted) _showError(error.message);
    }
  }

  void _showMatches(List<ReportMatch> matches) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          _ReportMatchesSheet(matches: matches, onMessage: _openChat),
    );
  }

  Widget _pickupStep() => _TimelineStep(
    icon: Icons.circle,
    title: _report.isClosed
        ? _closedLabel(context, _report.closedReason)
        : 'Preuzimanje',
    subtitle: _report.isClosed
        ? context.tr('Prijava je zatvorena', 'Report is closed')
        : null,
    complete: _report.isClosed,
    last: true,
  );

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.pageCanvas,
    appBar: profileAppBar(
      context.tr('Moja prijava', 'My report'),
      actions: [
        if (!_report.isClosed)
          IconButton(
            tooltip: context.tr('Uredi prijavu', 'Edit report'),
            onPressed: _isSubmitting ? null : _editReport,
            icon: const Icon(Icons.edit_outlined),
          ),
        const SizedBox(width: 8),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              children: [
                _ReportDetailCard(report: _report),
                TextButton.icon(
                  icon: const Icon(Icons.photo_library_outlined),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ItemDetailsScreen(
                        report: _report,
                        api: widget.apiService,
                        fromProfile: true,
                      ),
                    ),
                  ),
                  label: Text(
                    context.tr('Detalji i fotografije', 'Details and photos'),
                  ),
                ),
                const SizedBox(height: 24),
                const LocalizedText(
                  'Tok',
                  'Activity',
                  style: TextStyle(
                    fontFamily: 'Barlow Condensed',
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                _TimelineStep(
                  icon: Icons.check,
                  title: context.tr('Objavljeno', 'Published'),
                  subtitle: _dateTimeLabel(context, _report.createdAt),
                  complete: true,
                ),
                FutureBuilder<List<ReportMatch>>(
                  future: _matches,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Column(
                        children: [
                          _TimelineStep(
                            icon: Icons.search,
                            title: context.tr(
                              'Moguća poklapanja',
                              'Possible matches',
                            ),
                            subtitle: context.tr(
                              'Tražimo odgovarajuće prijave',
                              'Looking for matching reports',
                            ),
                          ),
                          _pickupStep(),
                        ],
                      );
                    }
                    if (snapshot.hasError) {
                      return Column(
                        children: [
                          _TimelineStep(
                            icon: Icons.refresh,
                            title: context.tr(
                              'Poklapanja nisu dostupna',
                              'Matches unavailable',
                            ),
                            subtitle: context.tr(
                              'Dodirnite za pokušaj ponovo',
                              'Tap to try again',
                            ),
                            onTap: _retryMatches,
                          ),
                          _pickupStep(),
                        ],
                      );
                    }
                    final matches = snapshot.data ?? const <ReportMatch>[];
                    if (matches.isEmpty) {
                      return Column(
                        children: [
                          _TimelineStep(
                            icon: Icons.search,
                            title: context.tr(
                              'Nema mogućih poklapanja',
                              'No possible matches',
                            ),
                            subtitle: context.tr(
                              'Obavijestit ćemo vas o novim poklapanjima',
                              'We’ll notify you about new matches',
                            ),
                            current: !_report.isClosed,
                          ),
                          _pickupStep(),
                        ],
                      );
                    }
                    final best = matches.first;
                    final requested = matches
                        .where((match) => match.requestStatus != null)
                        .firstOrNull;
                    return Column(
                      children: [
                        _TimelineStep(
                          icon: Icons.check,
                          title: context.tr(
                            '${matches.length} moguća poklapanja',
                            '${matches.length} possible matches',
                          ),
                          subtitle: [
                            if (best.score != null)
                              context.tr(
                                'Najbolje: ${(best.score! * 100).round()}%',
                                'Best: ${(best.score! * 100).round()}%',
                              ),
                            if (best.location?.isNotEmpty == true)
                              best.location!,
                          ].join(', '),
                          complete: true,
                          onTap: () => _showMatches(matches),
                        ),
                        if (requested != null)
                          _TimelineStep(
                            icon: Icons.check,
                            title:
                                '${_requestLabel(context, requested.requestStatus!)} · ${requested.reporter}',
                            subtitle: _pickupStatus(
                              context,
                              requested.requestStatus,
                            ),
                            current: !_report.isClosed,
                            complete: _report.isClosed,
                            onTap: () => _showMatches([requested]),
                          ),
                        _pickupStep(),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          if (!_report.isClosed)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _isSubmitting ? null : _editReport,
                      icon: const Icon(Icons.edit_outlined),
                      label: const LocalizedText(
                        'Uredi prijavu',
                        'Edit report',
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _isSubmitting ? null : _closeReport,
                      style: profileButtonStyle(
                        background: LostlyColors.graphite,
                        foreground: Colors.white,
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const LocalizedText(
                              'Zatvori prijavu',
                              'Close report',
                            ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _isSubmitting ? null : _reportProblem,
                    icon: Icon(
                      Icons.shield_outlined,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    label: LocalizedText(
                      'Prijavi problem',
                      'Report a problem',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontWeight: FontWeight.w600,
                      ),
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

class _ReportDetailCard extends StatelessWidget {
  const _ReportDetailCard({required this.report});

  final ItemReport report;

  @override
  Widget build(BuildContext context) => ProfileSurface(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _TicketHole(),
              const SizedBox(width: 9),
              _ItemIcon(report: report, size: 76),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        _StatusTag(
                          label: report.isFound
                              ? context.tr('PRONAĐENO', 'FOUND')
                              : context.tr('IZGUBLJENO', 'LOST'),
                          color: report.isFound
                              ? LostlyColors.found
                              : LostlyColors.lost,
                        ),
                        _StatusTag(
                          label: report.isClosed
                              ? context.tr('Zatvorena', 'Closed')
                              : context.tr('Otvorena', 'Open'),
                          color: report.isClosed
                              ? const Color(0xFFE2E5E7)
                              : const Color(0xFFD8EEE7),
                          foreground: report.isClosed
                              ? LostlyColors.mutedText
                              : LostlyColors.found,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      report.title,
                      style: const TextStyle(
                        fontSize: 19,
                        height: 1.1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (report.location case final location?
                        when location.isNotEmpty)
                      Row(
                        children: [
                          _StatusTag(
                            label: _locationCode(location),
                            color: profileDivider,
                            foreground: LostlyColors.graphite,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              location,
                              style: TextStyle(
                                color: context.panelMuted,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
          if ((report.privateDetail ?? report.description) case final detail?
              when detail.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(
                    report.privateDetail == null
                        ? Icons.description_outlined
                        : Icons.lock_outline,
                    size: 18,
                    color: context.panelMuted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      detail,
                      style: TextStyle(color: context.panelMuted, fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),
          ],
          Divider(height: 24, color: context.panelOutline),
          Row(
            children: [
              Expanded(
                child: Text(
                  report.code,
                  style: TextStyle(
                    fontFamily: 'Barlow Condensed',
                    fontSize: 15,
                    letterSpacing: .8,
                    color: context.panelMuted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Flexible(
                flex: 2,
                child: Text(
                  _incidentDateLabel(context, report),
                  textAlign: TextAlign.end,
                  style: TextStyle(color: context.panelMuted),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.complete = false,
    this.current = false,
    this.last = false,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool complete;
  final bool current;
  final bool last;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final markerColor = context.isDark
        ? LostlyColors.signal
        : LostlyColors.graphite;
    return InkWell(
      onTap: onTap,
      child: Stack(
        children: [
          if (!last)
            Positioned(
              left: 11,
              top: 23,
              bottom: 0,
              width: 2,
              child: ColoredBox(
                color: complete ? markerColor : context.panelOutline,
              ),
            ),
          Padding(
            padding: EdgeInsets.only(bottom: last ? 6 : 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: complete
                        ? markerColor
                        : current
                        ? LostlyColors.signal
                        : context.pageCanvas,
                    border: complete
                        ? null
                        : Border.all(
                            color: current
                                ? LostlyColors.signalSoft
                                : context.panelOutline,
                            width: current ? 3 : 2,
                          ),
                  ),
                  child: complete
                      ? Icon(
                          icon,
                          size: 17,
                          color: context.isDark
                              ? LostlyColors.graphite
                              : LostlyColors.signal,
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: complete || current
                              ? context.panelText
                              : context.panelMuted,
                        ),
                      ),
                      if (subtitle case final text?) ...[
                        const SizedBox(height: 2),
                        Text(text, style: TextStyle(color: context.panelMuted)),
                      ],
                    ],
                  ),
                ),
                if (onTap != null)
                  Icon(Icons.chevron_right, color: context.panelMuted),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportMatchesSheet extends StatelessWidget {
  const _ReportMatchesSheet({required this.matches, required this.onMessage});

  final List<ReportMatch> matches;
  final ValueChanged<ReportMatch> onMessage;

  @override
  Widget build(BuildContext context) => Container(
    height: MediaQuery.sizeOf(context).height * .72,
    decoration: BoxDecoration(
      color: context.panelColor,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
    ),
    child: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Row(
              children: [
                const Expanded(
                  child: LocalizedText(
                    'Moguća poklapanja',
                    'Possible matches',
                    style: TextStyle(
                      fontFamily: 'Barlow Condensed',
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              itemCount: matches.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) => _ReportMatchTile(
                match: matches[index],
                onMessage: () => onMessage(matches[index]),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ReportMatchTile extends StatelessWidget {
  const _ReportMatchTile({required this.match, required this.onMessage});

  final ReportMatch match;
  final VoidCallback onMessage;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      children: [
        const Icon(Icons.link, size: 26),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                match.title,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(
                [
                  match.reporter,
                  if (match.location?.isNotEmpty == true) match.location!,
                ].join(' · '),
                style: TextStyle(color: context.panelMuted),
              ),
            ],
          ),
        ),
        if (match.score != null)
          Text(
            '${(match.score! * 100).round()}%',
            style: const TextStyle(
              color: LostlyColors.found,
              fontWeight: FontWeight.w800,
            ),
          ),
        IconButton(
          tooltip: 'Poruka',
          onPressed: onMessage,
          icon: const Icon(Icons.chat_bubble_outline),
        ),
      ],
    ),
  );
}

class _CloseReportSheet extends StatefulWidget {
  const _CloseReportSheet({required this.report, this.returnRecipient});

  final ItemReport report;
  final String? returnRecipient;

  @override
  State<_CloseReportSheet> createState() => _CloseReportSheetState();
}

class _CloseReportSheetState extends State<_CloseReportSheet> {
  String _reason = 'RETURNED_THROUGH_LOSTLY';

  @override
  Widget build(BuildContext context) => Container(
    height: MediaQuery.sizeOf(context).height * .82,
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
    decoration: BoxDecoration(
      color: context.panelColor,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
    ),
    child: SafeArea(
      child: Column(
        children: [
          Container(
            width: 42,
            height: 5,
            decoration: BoxDecoration(
              color: const Color(0xFFBDC4C9),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 16),
          const Align(
            alignment: Alignment.centerLeft,
            child: LocalizedText(
              'Zatvori prijavu',
              'Close report',
              style: TextStyle(
                fontFamily: 'Barlow Condensed',
                fontSize: 30,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(top: 12),
              children: [
                _ClosedPreview(report: widget.report, reason: _reason),
                const SizedBox(height: 14),
                const LocalizedText(
                  'Zašto zatvarate prijavu?',
                  'Why are you closing this report?',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                _CloseReasonOption(
                  value: 'RETURNED_THROUGH_LOSTLY',
                  selected: _reason,
                  title: widget.report.isFound
                      ? context.tr(
                          'Vratio/la sam predmet vlasniku',
                          'I returned the item to its owner',
                        )
                      : context.tr(
                          'Vraćen mi je preko Lostlyja',
                          'Returned through Lostly',
                        ),
                  subtitle:
                      !widget.report.isFound && widget.returnRecipient != null
                      ? '${widget.returnRecipient} dobija oznaku za vraćeni predmet'
                      : null,
                  onSelected: (value) => setState(() => _reason = value),
                ),
                if (!widget.report.isFound) ...[
                  _CloseReasonOption(
                    value: 'FOUND_MYSELF',
                    selected: _reason,
                    title: context.tr(
                      'Pronašao/la sam ga sam/a',
                      'I found it myself',
                    ),
                    onSelected: (value) => setState(() => _reason = value),
                  ),
                  _CloseReasonOption(
                    value: 'NO_LONGER_LOOKING',
                    selected: _reason,
                    title: context.tr('Više ga ne tražim', 'No longer looking'),
                    onSelected: (value) => setState(() => _reason = value),
                  ),
                ],
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: LocalizedText(
                    'Prijava ostaje u vašoj historiji s pečatom. Drugi je više neće vidjeti u pretrazi.',
                    'The closed report stays in your history and is removed from search.',
                    style: TextStyle(
                      color: LostlyColors.mutedText,
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.pop(context, _reason),
              style: profileButtonStyle(
                background: LostlyColors.graphite,
                foreground: Colors.white,
              ),
              child: const LocalizedText('Zatvori prijavu', 'Close report'),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
              textStyle: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: const LocalizedText('Odustani', 'Cancel'),
          ),
        ],
      ),
    ),
  );
}

class _ClosedPreview extends StatelessWidget {
  const _ClosedPreview({required this.report, required this.reason});

  final ItemReport report;
  final String reason;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      border: Border.all(color: const Color(0xFFE0E4E6)),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Stack(
      alignment: Alignment.centerRight,
      children: [
        Opacity(
          opacity: .62,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _TicketHole(),
              const SizedBox(width: 9),
              _ItemIcon(report: report, size: 56),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _StatusTag(
                      label: report.isFound
                          ? context.tr('PRONAĐENO', 'FOUND')
                          : context.tr('IZGUBLJENO', 'LOST'),
                      color: report.isFound
                          ? LostlyColors.found
                          : LostlyColors.lost,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      report.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Transform.rotate(
          angle: -.15,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .75),
              border: Border.all(color: LostlyColors.found, width: 3),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              switch (reason) {
                'RETURNED_THROUGH_LOSTLY' => context.tr('VRAĆENO', 'RETURNED'),
                'FOUND_MYSELF' => context.tr('PRONAĐENO', 'FOUND'),
                _ => context.tr('ZATVORENO', 'CLOSED'),
              },
              style: const TextStyle(
                color: LostlyColors.found,
                fontFamily: 'Barlow Condensed',
                fontSize: 21,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _CloseReasonOption extends StatelessWidget {
  const _CloseReasonOption({
    required this.value,
    required this.selected,
    required this.title,
    required this.onSelected,
    this.subtitle,
  });

  final String value;
  final String selected;
  final String title;
  final String? subtitle;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final isSelected = selected == value;
    return Semantics(
      selected: isSelected,
      child: InkWell(
        onTap: () => onSelected(value),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 56),
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: context.panelColor,
            border: Border.all(
              color: isSelected ? context.panelText : const Color(0xFFD9DEE1),
              width: isSelected ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(
                isSelected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                size: 24,
                color: isSelected
                    ? LostlyColors.graphite
                    : LostlyColors.mutedText,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          color: context.panelMuted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditReportSheet extends StatefulWidget {
  const _EditReportSheet({required this.report, required this.apiService});

  final ItemReport report;
  final LostlyApiService apiService;

  @override
  State<_EditReportSheet> createState() => _EditReportSheetState();
}

class _EditReportSheetState extends State<_EditReportSheet> {
  late final _titleController = TextEditingController(
    text: widget.report.title,
  );
  late final _descriptionController = TextEditingController(
    text: widget.report.description ?? '',
  );
  late final _locationController = TextEditingController(
    text: widget.report.location ?? '',
  );
  late final _privateDetailController = TextEditingController(
    text: widget.report.privateDetail ?? '',
  );
  bool _submitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _privateDetailController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty || title.length > 180) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: LocalizedText(
            'Unesite naziv do 180 znakova.',
            'Enter a name of up to 180 characters.',
          ),
        ),
      );
      return;
    }
    final description = _descriptionController.text.trim();
    final location = _locationController.text.trim();
    final privateDetail = _privateDetailController.text.trim();
    setState(() => _submitting = true);
    try {
      await widget.apiService.updateReport(
        reportId: widget.report.id,
        title: title,
        description: description.isEmpty ? null : description,
        location: location.isEmpty ? null : location,
        privateDetail: privateDetail,
      );
      if (mounted) {
        Navigator.pop(
          context,
          widget.report.copyWith(
            title: title,
            description: description.isEmpty ? null : description,
            location: location.isEmpty ? null : location,
            privateDetail: privateDetail,
            clearDescription: description.isEmpty,
            clearLocation: location.isEmpty,
          ),
        );
      }
    } on LostlyApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => _BottomForm(
    title: context.tr('Uredi prijavu', 'Edit report'),
    fields: [
      TextField(
        controller: _titleController,
        maxLength: 180,
        decoration: InputDecoration(
          labelText: context.tr('Naziv predmeta', 'Item name'),
        ),
      ),
      TextField(
        controller: _descriptionController,
        maxLength: 5000,
        maxLines: 3,
        decoration: InputDecoration(
          labelText: context.tr('Opis', 'Description'),
        ),
      ),
      TextField(
        controller: _locationController,
        maxLength: 180,
        decoration: InputDecoration(
          labelText: context.tr('Lokacija', 'Location'),
        ),
      ),
      TextField(
        controller: _privateDetailController,
        maxLength: 500,
        maxLines: 2,
        decoration: InputDecoration(
          labelText: context.tr('Privatni detalj', 'Private detail'),
          prefixIcon: Icon(Icons.lock_outline),
        ),
      ),
    ],
    submitting: _submitting,
    onSave: _save,
  );
}

class _BottomForm extends StatelessWidget {
  const _BottomForm({
    required this.title,
    required this.fields,
    required this.submitting,
    required this.onSave,
  });

  final String title;
  final List<Widget> fields;
  final bool submitting;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.fromLTRB(
      20,
      20,
      20,
      20 + MediaQuery.viewInsetsOf(context).bottom,
    ),
    decoration: BoxDecoration(
      color: context.panelColor,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
    ),
    child: SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontFamily: 'Barlow Condensed',
                fontSize: 30,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 12),
            ...fields,
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: submitting ? null : onSave,
                child: submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const LocalizedText('Sačuvaj', 'Save'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ItemIcon extends StatelessWidget {
  const _ItemIcon({required this.report, required this.size});

  final ItemReport report;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: report.category.toLowerCase().contains('ključ')
            ? const [Color(0xFFE1E8ED), Color(0xFFCBD7E0)]
            : const [Color(0xFF7F8284), Color(0xFF292C2F), Color(0xFF292C2F)],
      ),
      borderRadius: BorderRadius.circular(size * .2),
    ),
    clipBehavior: Clip.antiAlias,
    child: ReportPhoto(
      url: report.photoUrl,
      placeholder: Icon(
        report.category.toLowerCase().contains('ključ')
            ? Icons.key
            : report.category.toLowerCase().contains('telefon')
            ? Icons.smartphone
            : report.category.toLowerCase().contains('dokument')
            ? Icons.badge_outlined
            : Icons.account_balance_wallet_outlined,
        color: report.category.toLowerCase().contains('ključ')
            ? const Color(0xFF536A78)
            : const Color(0xFFD7DADD),
        size: size * .5,
      ),
    ),
  );
}

class _StatusTag extends StatelessWidget {
  const _StatusTag({
    required this.label,
    required this.color,
    this.foreground = Colors.white,
    this.icon,
  });

  final String label;
  final Color color;
  final Color foreground;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(7),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 17, color: foreground),
          const SizedBox(width: 5),
        ],
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              color: foreground,
              fontFamily: foreground == Colors.white
                  ? 'Barlow Condensed'
                  : 'Barlow',
              fontWeight: FontWeight.w700,
              fontSize: 13,
              letterSpacing: foreground == Colors.white ? .6 : 0,
            ),
          ),
        ),
      ],
    ),
  );
}

class _TicketHole extends StatelessWidget {
  const _TicketHole();

  @override
  Widget build(BuildContext context) => Container(
    width: 14,
    height: 14,
    margin: const EdgeInsets.only(top: 8),
    decoration: BoxDecoration(
      color: context.pageCanvas,
      shape: BoxShape.circle,
      border: Border.all(color: context.panelOutline, width: 3),
    ),
  );
}

String _dateTimeLabel(BuildContext context, DateTime date) {
  final time = TimeOfDay.fromDateTime(date.toLocal());
  final label = MaterialLocalizations.of(context)
      .formatTimeOfDay(time, alwaysUse24HourFormat: true);
  return '${_dateLabel(context, date)}, $label';
}

String _incidentDateLabel(BuildContext context, ItemReport report) {
  final date = DateTime.tryParse(report.occurredOn ?? '');
  if (date == null) return _dateTimeLabel(context, report.createdAt);
  return [
    DateUtils.isSameDay(date, DateTime.now())
        ? context.tr('Danas', 'Today')
        : MaterialLocalizations.of(context).formatCompactDate(date),
    if (report.occurredTime == 'morning')
      context.tr('ujutro', 'morning')
    else if (report.occurredTime case final time?)
      context.tr('oko $time', 'around $time'),
  ].join(', ');
}

String _locationCode(String location) => location.characters
    .take(3)
    .toString()
    .toUpperCase()
    .replaceAll('Š', 'S')
    .replaceAll('Č', 'C')
    .replaceAll('Ć', 'C')
    .replaceAll('Ž', 'Z')
    .replaceAll('Đ', 'D');

String _dateLabel(BuildContext context, DateTime date) {
  final local = date.toLocal();
  if (local.year == DateTime.now().year &&
      local.month == DateTime.now().month &&
      local.day == DateTime.now().day) {
    return context.tr('Danas', 'Today');
  }
  return '${local.day.toString().padLeft(2, '0')}. ${local.month.toString().padLeft(2, '0')}.';
}

String _closedLabel(BuildContext context, String? reason) => switch (reason) {
  'MODERATION_REMOVED' => context.tr('Uklonjen', 'Removed'),
  'STOLEN' => context.tr('Ukraden', 'Stolen'),
  'RETURNED_THROUGH_LOSTLY' => context.tr('Vraćen', 'Returned'),
  'FOUND_MYSELF' => context.tr('Pronađen', 'Found'),
  'NO_LONGER_LOOKING' => context.tr('Zatvoren', 'Closed'),
  _ => context.tr('Zatvoren', 'Closed'),
};

String _returnedLabel(int count) =>
    count == 1 ? '1 predmet vraćen' : '$count predmeta vraćeno';

String _activeLabel(int count) => switch (count) {
  1 => '1 aktivna prijava',
  2 || 3 || 4 => '$count aktivne prijave',
  _ => '$count aktivnih prijava',
};

String _pickupStatus(BuildContext context, String? status) => switch (status) {
  'PENDING' => context.tr('Čeka odgovor', 'Awaiting response'),
  'ACCEPTED' => context.tr('Zahtjev prihvaćen', 'Request accepted'),
  'REJECTED' => context.tr('Zahtjev odbijen', 'Request declined'),
  'CANCELED' => context.tr('Zahtjev otkazan', 'Request cancelled'),
  _ => status ?? context.tr('Status nije dostupan', 'Status unavailable'),
};

String _requestLabel(BuildContext context, String status) => status == 'PENDING'
    ? context.tr('Zahtjev poslan', 'Request sent')
    : _pickupStatus(context, status);
