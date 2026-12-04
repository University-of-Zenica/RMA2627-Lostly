import 'package:flutter/material.dart';

import '../models/item_report.dart';
import '../models/lostly_user.dart';
import '../navigation/lostly_navigation.dart';
import '../services/lostly_api_service.dart';
import '../theme/colors.dart';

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
    final updatedUser = await showModalBottomSheet<LostlyUser>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          _EditProfileSheet(name: _user.name, apiService: widget.apiService),
    );
    if (updatedUser != null && mounted) {
      setState(() => _user = updatedUser);
    }
  }

  void _openReport(ItemReport report) async {
    final closed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            MyReportScreen(report: report, apiService: widget.apiService),
      ),
    );
    if (closed == true && mounted) _reload();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: LostlyColors.canvas,
    body: SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          final next = _loadProfile();
          setState(() {
            _profile = next;
          });
          await next;
        },
        child: FutureBuilder<_ProfileData>(
          future: _profile,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const SizedBox(height: 180),
                  const Center(
                    child: Text('Profil se trenutno ne može učitati.'),
                  ),
                  Center(
                    child: TextButton(
                      onPressed: _reload,
                      child: const Text('Pokušaj ponovo'),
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
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: IconButton(
                    tooltip: 'Postavke',
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Dodatne postavke uskoro stižu.'),
                      ),
                    ),
                    icon: const Icon(Icons.settings_outlined, size: 28),
                  ),
                ),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 44,
                      backgroundColor: const Color(0xFFEAD8B5),
                      child: Text(
                        _initials(_user.name),
                        style: const TextStyle(
                          color: Color(0xFF684A12),
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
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
                            'Sarajevo, članica od ${(_user.createdAt ?? DateTime.now()).year}.',
                            style: const TextStyle(
                              color: LostlyColors.mutedText,
                              fontSize: 15,
                            ),
                          ),
                          TextButton(
                            onPressed: _editProfile,
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(0, 30),
                              alignment: Alignment.centerLeft,
                              foregroundColor: LostlyColors.text,
                              textStyle: const TextStyle(
                                decoration: TextDecoration.underline,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            child: const Text('Uredi profil'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _StatPill(
                      icon: Icons.volunteer_activism_outlined,
                      label: _returnedLabel(data.summary.returned),
                      color: const Color(0xFFD8EEE7),
                      foreground: LostlyColors.found,
                    ),
                    _StatPill(
                      label: _activeLabel(
                        data.reports.where((report) => !report.isClosed).length,
                      ),
                      color: const Color(0xFFE2E5E7),
                      foreground: const Color(0xFF555B61),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _SummaryCard(
                        icon: Icons.groups,
                        label: 'Zajednice',
                        value: data.summary.communities,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _SummaryCard(
                        icon: Icons.shield_outlined,
                        label: 'Sigurnosne prijave',
                        value: data.summary.incidents,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E5E7),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      _ReportTab(
                        label:
                            'Aktivne ${data.reports.where((report) => !report.isClosed).length}',
                        selected: !_showClosed,
                        onTap: () => setState(() => _showClosed = false),
                      ),
                      _ReportTab(
                        label:
                            'Zatvorene ${data.reports.where((report) => report.isClosed).length}',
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
                            ? 'Još nemate zatvorenih prijava.'
                            : 'Nemate aktivnih prijava.',
                        style: const TextStyle(color: LostlyColors.mutedText),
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
    bottomNavigationBar: LostlyNavigation(
      selectedIndex: 4,
      onDestinationSelected: (index) {
        if (index == 0) {
          Navigator.of(context).popUntil(
            (route) => route.settings.name == '/home' || route.isFirst,
          );
        } else if (index != 4) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${const ['Početna', 'Mapa', 'Zajednice', 'Poruke'][index]} uskoro stiže.',
              ),
            ),
          );
        }
      },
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
  });

  final IconData icon;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Container(
    height: 62,
    padding: const EdgeInsets.symmetric(horizontal: 12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      boxShadow: const [
        BoxShadow(
          color: Color(0x10000000),
          blurRadius: 8,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 23),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            '$label $value',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
        ),
      ],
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
          color: selected ? Colors.white : Colors.transparent,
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
            color: selected ? LostlyColors.text : LostlyColors.mutedText,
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
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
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
                  _ItemIcon(report: report, size: 56),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            _StatusTag(
                              label: report.isFound
                                  ? 'PRONAĐENO'
                                  : 'IZGUBLJENO',
                              color: color,
                            ),
                            const Spacer(),
                            Text(
                              _dateLabel(report.createdAt),
                              style: const TextStyle(
                                color: LostlyColors.mutedText,
                              ),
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
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1, color: Color(0xFFD9DEE1)),
              ),
              Row(
                children: [
                  _Barcode(),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${report.isFound ? 'PRN' : 'IZG'}-${report.id.substring(0, 4).toUpperCase()}',
                      style: const TextStyle(
                        color: LostlyColors.mutedText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    report.isClosed
                        ? _closedLabel(report.closedReason)
                        : 'Otvorena',
                    style: const TextStyle(color: LostlyColors.mutedText),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    color: LostlyColors.mutedText,
                  ),
                ],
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
  });

  final ItemReport report;
  final LostlyApiService apiService;

  @override
  State<MyReportScreen> createState() => _MyReportScreenState();
}

class _MyReportScreenState extends State<MyReportScreen> {
  late ItemReport _report = widget.report;
  late Future<List<ReportMatch>> _matches = widget.apiService.getReportMatches(
    widget.report.id,
  );
  bool _isSubmitting = false;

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
    final reason = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CloseReportSheet(report: _report),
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

  Future<void> _flagPotentialTheft() async {
    setState(() => _isSubmitting = true);
    try {
      await widget.apiService.flagPotentialTheft(_report.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Prijava je označena za provjeru.')),
        );
      }
    } on LostlyApiException catch (error) {
      if (mounted) _showError(error.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _retryMatches() {
    final next = widget.apiService.getReportMatches(_report.id);
    setState(() {
      _matches = next;
    });
  }

  void _showMatches(List<ReportMatch> matches) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ReportMatchesSheet(matches: matches),
    );
  }

  Widget _pickupStep() => _TimelineStep(
    icon: Icons.circle,
    title: _report.isClosed
        ? _closedLabel(_report.closedReason)
        : 'Preuzimanje',
    subtitle: _report.isClosed
        ? 'Prijava je zatvorena'
        : 'Slijedi dogovor o preuzimanju',
    current: !_report.isClosed,
    complete: _report.isClosed,
    last: true,
  );

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: LostlyColors.canvas,
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back),
                ),
                const Expanded(
                  child: Text(
                    'Moja prijava',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  tooltip: 'Uredi prijavu',
                  onPressed: _isSubmitting ? null : _editReport,
                  icon: const Icon(Icons.edit_outlined),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              children: [
                _ReportDetailCard(report: _report),
                const SizedBox(height: 24),
                const Text(
                  'Tok',
                  style: TextStyle(
                    fontFamily: 'Barlow Condensed',
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                _TimelineStep(
                  icon: Icons.check,
                  title: 'Objavljeno',
                  subtitle: _dateLabel(_report.createdAt),
                  complete: true,
                ),
                FutureBuilder<List<ReportMatch>>(
                  future: _matches,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Column(
                        children: [
                          const _TimelineStep(
                            icon: Icons.search,
                            title: 'Moguća poklapanja',
                            subtitle: 'Tražimo odgovarajuće prijave',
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
                            title: 'Poklapanja nisu dostupna',
                            subtitle: 'Dodirnite za pokušaj ponovo',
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
                            title: 'Nema mogućih poklapanja',
                            subtitle:
                                'Obavijestit ćemo vas o novim poklapanjima',
                            current: !_report.isClosed,
                          ),
                          _pickupStep(),
                        ],
                      );
                    }
                    final best = matches.first;
                    return Column(
                      children: [
                        _TimelineStep(
                          icon: Icons.check,
                          title: '${matches.length} moguća poklapanja',
                          subtitle: [
                            if (best.score != null)
                              'Najbolje: ${(best.score! * 100).round()}%',
                            if (best.location?.isNotEmpty == true)
                              best.location!,
                          ].join(', '),
                          complete: true,
                          onTap: () => _showMatches(matches),
                        ),
                        if (best.requestStatus != null)
                          _TimelineStep(
                            icon: Icons.check,
                            title:
                                'Zahtjev poslan${best.requester == null ? '' : ' ${best.requester}'}',
                            subtitle: _pickupStatus(best.requestStatus),
                            complete: true,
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
                      label: const Text('Uredi prijavu'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _isSubmitting ? null : _closeReport,
                      style: FilledButton.styleFrom(
                        backgroundColor: LostlyColors.graphite,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(56),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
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
                          : const Text('Zatvori prijavu'),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _isSubmitting ? null : _flagPotentialTheft,
                    icon: const Icon(
                      Icons.shield_outlined,
                      color: Color(0xFFB63C24),
                    ),
                    label: const Text(
                      'Označi kao potencijalno ukradeno',
                      style: TextStyle(
                        color: Color(0xFFB63C24),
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
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      boxShadow: const [
        BoxShadow(
          color: Color(0x10000000),
          blurRadius: 8,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ItemIcon(report: report, size: 84),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _StatusTag(
                        label: report.isFound ? 'PRONAĐENO' : 'IZGUBLJENO',
                        color: report.isFound
                            ? LostlyColors.found
                            : LostlyColors.lost,
                      ),
                      const Spacer(),
                      _StatusTag(
                        label: report.isClosed ? 'Zatvorena' : 'Otvorena',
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
                  Text(
                    '${report.category}  ${report.location ?? ''}',
                    style: const TextStyle(color: LostlyColors.mutedText),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (report.description?.isNotEmpty == true) ...[
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF4F5F6),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              report.description!,
              style: const TextStyle(color: LostlyColors.mutedText),
            ),
          ),
        ],
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 14),
          child: Divider(height: 1, color: Color(0xFFD9DEE1)),
        ),
        Row(
          children: [
            _Barcode(),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '${report.isFound ? 'PRN' : 'IZG'}-${report.id.substring(0, 4).toUpperCase()}',
                style: const TextStyle(
                  color: LostlyColors.mutedText,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              _dateLabel(report.createdAt),
              style: const TextStyle(color: LostlyColors.mutedText),
            ),
          ],
        ),
      ],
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
  final String subtitle;
  final bool complete;
  final bool current;
  final bool last;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: last ? 72 : 80,
    child: InkWell(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 36,
            child: Column(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: complete
                        ? LostlyColors.graphite
                        : current
                        ? LostlyColors.signal
                        : Colors.transparent,
                    border: !complete && !current
                        ? const Border.fromBorderSide(
                            BorderSide(color: LostlyColors.border, width: 2),
                          )
                        : null,
                  ),
                  child: Icon(
                    icon,
                    size: 18,
                    color: complete
                        ? LostlyColors.signal
                        : LostlyColors.graphite,
                  ),
                ),
                if (!last)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: complete
                          ? LostlyColors.graphite
                          : LostlyColors.border,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: complete || current
                          ? LostlyColors.text
                          : LostlyColors.mutedText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(color: LostlyColors.mutedText),
                  ),
                ],
              ),
            ),
          ),
          if (complete)
            const Icon(Icons.chevron_right, color: LostlyColors.mutedText),
        ],
      ),
    ),
  );
}

class _ReportMatchesSheet extends StatelessWidget {
  const _ReportMatchesSheet({required this.matches});

  final List<ReportMatch> matches;

  @override
  Widget build(BuildContext context) => Container(
    height: MediaQuery.sizeOf(context).height * .72,
    decoration: const BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    child: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Moguća poklapanja',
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
              itemBuilder: (context, index) =>
                  _ReportMatchTile(match: matches[index]),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ReportMatchTile extends StatelessWidget {
  const _ReportMatchTile({required this.match});

  final ReportMatch match;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFF4F5F6),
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
                style: const TextStyle(color: LostlyColors.mutedText),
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
      ],
    ),
  );
}

class _CloseReportSheet extends StatefulWidget {
  const _CloseReportSheet({required this.report});

  final ItemReport report;

  @override
  State<_CloseReportSheet> createState() => _CloseReportSheetState();
}

class _CloseReportSheetState extends State<_CloseReportSheet> {
  String _reason = 'RETURNED_THROUGH_LOSTLY';

  @override
  Widget build(BuildContext context) => Container(
    height: MediaQuery.sizeOf(context).height * .9,
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
    decoration: const BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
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
            child: Text(
              'Zatvori prijavu',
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
                const Text(
                  'Zašto zatvarate prijavu?',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                _CloseReasonOption(
                  value: 'RETURNED_THROUGH_LOSTLY',
                  selected: _reason,
                  title: 'Vraćen mi je preko Lostlyja',
                  subtitle: 'Osoba koja ga je pronašla dobija oznaku za vraćen predmet',
                  onSelected: (value) => setState(() => _reason = value),
                ),
                _CloseReasonOption(
                  value: 'FOUND_MYSELF',
                  selected: _reason,
                  title: 'Pronašao/la sam ga sam/a',
                  onSelected: (value) => setState(() => _reason = value),
                ),
                _CloseReasonOption(
                  value: 'NO_LONGER_LOOKING',
                  selected: _reason,
                  title: 'Više ga ne tražim',
                  onSelected: (value) => setState(() => _reason = value),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    'Prijava ostaje u vašoj historiji s pečatom. Drugi je više neće vidjeti u pretrazi.',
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
              style: FilledButton.styleFrom(
                backgroundColor: LostlyColors.graphite,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(56),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text('Zatvori prijavu'),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Odustani'),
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
    child: Row(
      children: [
        _ItemIcon(report: report, size: 56),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _StatusTag(
                label: report.isFound ? 'PRONAĐENO' : 'IZGUBLJENO',
                color: report.isFound ? LostlyColors.found : LostlyColors.lost,
              ),
              const SizedBox(height: 6),
              Text(
                report.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Transform.rotate(
          angle: -.15,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              border: Border.all(color: LostlyColors.found, width: 2),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              switch (reason) {
                'RETURNED_THROUGH_LOSTLY' => 'VRAĆENO',
                'FOUND_MYSELF' => 'PRONAĐENO',
                _ => 'ZATVORENO',
              },
              style: const TextStyle(
                color: LostlyColors.found,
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
    return GestureDetector(
      onTap: () => onSelected(value),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(
            color: isSelected ? LostlyColors.graphite : const Color(0xFFD9DEE1),
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(18),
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
                      style: const TextStyle(
                        color: LostlyColors.mutedText,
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
    );
  }
}

class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet({required this.name, required this.apiService});

  final String name;
  final LostlyApiService apiService;

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  late final _nameController = TextEditingController(text: widget.name);
  bool _submitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.length < 2 || name.length > 100) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ime mora imati 2 do 100 znakova.')),
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      final user = await widget.apiService.updateProfile(name: name);
      if (mounted) Navigator.pop(context, user);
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
    title: 'Uredi profil',
    fields: [
      TextField(
        controller: _nameController,
        maxLength: 100,
        decoration: const InputDecoration(labelText: 'Ime i prezime'),
      ),
    ],
    submitting: _submitting,
    onSave: _save,
  );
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
  bool _submitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty || title.length > 180) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unesite naziv do 180 znakova.')),
      );
      return;
    }
    final description = _descriptionController.text.trim();
    final location = _locationController.text.trim();
    setState(() => _submitting = true);
    try {
      await widget.apiService.updateReport(
        reportId: widget.report.id,
        title: title,
        description: description.isEmpty ? null : description,
        location: location.isEmpty ? null : location,
      );
      if (mounted) {
        Navigator.pop(
          context,
          widget.report.copyWith(
            title: title,
            description: description.isEmpty ? null : description,
            location: location.isEmpty ? null : location,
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
    title: 'Uredi prijavu',
    fields: [
      TextField(
        controller: _titleController,
        maxLength: 180,
        decoration: const InputDecoration(labelText: 'Naziv predmeta'),
      ),
      TextField(
        controller: _descriptionController,
        maxLength: 5000,
        maxLines: 3,
        decoration: const InputDecoration(labelText: 'Opis'),
      ),
      TextField(
        controller: _locationController,
        maxLength: 180,
        decoration: const InputDecoration(labelText: 'Lokacija'),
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
    decoration: const BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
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
                    : const Text('Sačuvaj'),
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
      color: report.category.toLowerCase().contains('ključ')
          ? const Color(0xFFD7E1E8)
          : const Color(0xFF34383B),
      borderRadius: BorderRadius.circular(size * .2),
    ),
    child: Icon(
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
  );
}

class _StatusTag extends StatelessWidget {
  const _StatusTag({
    required this.label,
    required this.color,
    this.foreground = Colors.white,
  });

  final String label;
  final Color color;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(7),
    ),
    child: Text(
      label,
      style: TextStyle(
        color: foreground,
        fontWeight: FontWeight.w800,
        fontSize: 12,
      ),
    ),
  );
}

class _Barcode extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 72,
    height: 22,
    child: Row(
      children: List.generate(
        18,
        (index) => Expanded(
          flex: index % 3 == 0 || index % 5 == 0 ? 2 : 1,
          child: Container(
            margin: const EdgeInsets.only(right: 1),
            color: index.isEven ? LostlyColors.graphite : Colors.white,
          ),
        ),
      ),
    ),
  );
}

String _initials(String name) {
  final words = name.trim().split(RegExp(r'\s+'));
  return words
      .take(2)
      .map((word) => word.isEmpty ? '' : word[0])
      .join()
      .toUpperCase();
}

String _dateLabel(DateTime date) {
  final local = date.toLocal();
  if (local.year == DateTime.now().year &&
      local.month == DateTime.now().month &&
      local.day == DateTime.now().day) {
    return 'Danas';
  }
  return '${local.day.toString().padLeft(2, '0')}. ${local.month.toString().padLeft(2, '0')}.';
}

String _closedLabel(String? reason) => switch (reason) {
  'RETURNED_THROUGH_LOSTLY' => 'Vraćen',
  'FOUND_MYSELF' => 'Pronađen',
  'NO_LONGER_LOOKING' => 'Zatvoren',
  _ => 'Zatvoren',
};

String _returnedLabel(int count) =>
    count == 1 ? '1 predmet vraćen' : '$count predmeta vraćeno';

String _activeLabel(int count) => switch (count) {
  1 => '1 aktivna prijava',
  2 || 3 || 4 => '$count aktivne prijave',
  _ => '$count aktivnih prijava',
};

String _pickupStatus(String? status) => switch (status) {
  'PENDING' => 'Čeka odgovor',
  'ACCEPTED' => 'Zahtjev prihvaćen',
  'REJECTED' => 'Zahtjev odbijen',
  'CANCELED' => 'Zahtjev otkazan',
  _ => status ?? 'Status nije dostupan',
};
