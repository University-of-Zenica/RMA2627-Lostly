import '../components/profile_surface.dart';

import 'package:flutter/material.dart';

import '../models/item_report.dart';
import '../models/lostly_user.dart';
import '../navigation/lostly_navigation.dart';
import '../services/lostly_api_service.dart';
import '../theme/colors.dart';
import 'chat_list_screen.dart';
import 'report_item_screen.dart';
import '../app/language.dart';
import '../components/report_photo.dart';
import 'profile_screen.dart';
import 'notifications_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.user, this.apiService});

  final LostlyUser user;
  final LostlyApiService? apiService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _ActiveFilterChip extends StatelessWidget {
  const _ActiveFilterChip({required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 8),
    child: FilledButton.tonal(
      onPressed: onRemove,
      style: FilledButton.styleFrom(
        backgroundColor: LostlyColors.graphite,
        foregroundColor: Colors.white,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          const SizedBox(width: 8),
          const Icon(Icons.close, size: 16),
        ],
      ),
    ),
  );
}

class _HomeScreenState extends State<HomeScreen> {
  late final LostlyApiService _api;
  late LostlyUser _user;
  final _queryController = TextEditingController();
  late Future<List<ItemReport>> _reports;
  late Future<MatchSummary> _matches;

  @override
  void initState() {
    super.initState();
    _api = widget.apiService ?? LostlyApiService.shared;
    _user = widget.user;
    _reports = _api.getReports();
    _matches = _api.getMatchSummary();
  }

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  Future<void> _openResults({
    SearchFilters filters = const SearchFilters(),
  }) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SearchResultsScreen(
          api: _api,
          user: _user,
          query: _queryController.text.trim(),
          filters: filters,
        ),
      ),
    );
    final user = await _api.restoreSession();
    if (user != null && mounted) setState(() => _user = user);
  }

  Future<void> _openProfile() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ProfileScreen(user: _user, apiService: _api),
      ),
    );
    final user = await _api.restoreSession();
    if (user != null && mounted) setState(() => _user = user);
  }

  Future<void> _openChats() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ChatListScreen(user: _user, apiService: _api),
      ),
    );
    final user = await _api.restoreSession();
    if (user != null && mounted) setState(() => _user = user);
  }

  Future<void> _openFilters() async {
    final filters = await showModalBottomSheet<SearchFilters>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SearchFiltersSheet(
        api: _api,
        query: _queryController.text.trim(),
        initialFilters: const SearchFilters(),
      ),
    );
    if (filters != null) _openResults(filters: filters);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageCanvas,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            setState(() {
              _reports = _api.getReports();
              _matches = _api.getMatchSummary();
            });
            await _reports;
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Row(
                children: [
                  const Icon(Icons.location_on_outlined, size: 23),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Centar, Sarajevo',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Obavijesti',
                    onPressed: () => Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => NotificationsScreen(apiService: _api),
                      ),
                    ),
                    icon: const Icon(Icons.notifications_none),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const LocalizedText(
                'Izgubljeno i pronađeno',
                'Lost and found',
                style: TextStyle(
                  fontFamily: 'Barlow Condensed',
                  fontSize: 38,
                  fontWeight: FontWeight.w900,
                  height: 1,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 16),
              _SearchEntry(
                controller: _queryController,
                onSearch: () => _openResults(),
                onFilters: _openFilters,
              ),
              const SizedBox(height: 14),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _QuickFilter(
                      label: 'Sve',
                      selected: true,
                      onTap: () => _openResults(),
                    ),
                    _QuickFilter(
                      label: 'Izgubljeno',
                      color: LostlyColors.lost,
                      onTap: () => _openResults(
                        filters: const SearchFilters(status: 'LOST'),
                      ),
                    ),
                    _QuickFilter(
                      label: 'Pronađeno',
                      color: LostlyColors.found,
                      onTap: () => _openResults(
                        filters: const SearchFilters(status: 'FOUND'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              FutureBuilder<MatchSummary>(
                future: _matches,
                builder: (context, snapshot) {
                  final summary = snapshot.data;
                  if (summary == null || summary.count == 0) {
                    if (snapshot.hasError) {
                      return _InlineError(
                        message: 'Poklapanja trenutno nisu dostupna.',
                      );
                    }
                    return const SizedBox.shrink();
                  }
                  return _MatchBanner(summary: summary);
                },
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  const Expanded(
                    child: LocalizedText(
                      'Najnovije',
                      'Newest',
                      style: TextStyle(
                        fontFamily: 'Barlow Condensed',
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _openResults(),
                    child: const LocalizedText(
                      'Prvo najnovije',
                      'Newest first',
                    ),
                  ),
                ],
              ),
              FutureBuilder<List<ItemReport>>(
                future: _reports,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (snapshot.hasError) {
                    return _LoadError(
                      onRetry: () => setState(() {
                        _reports = _api.getReports();
                      }),
                    );
                  }
                  final reports = snapshot.data ?? const <ItemReport>[];
                  if (reports.isEmpty) {
                    return const _InlineError(
                      message: 'Još nema prijavljenih predmeta.',
                    );
                  }
                  return Column(
                    children: [
                      for (final report in reports.take(8))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _ReportCard(report: report, compact: false),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final published = await Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (_) => ReportItemScreen(api: _api)),
          );
          if (published == true && mounted) {
            final reports = _api.getReports();
            final matches = _api.getMatchSummary();
            setState(() {
              _reports = reports;
              _matches = matches;
            });
          }
        },
        backgroundColor: LostlyColors.signal,
        foregroundColor: LostlyColors.graphite,
        icon: const Icon(Icons.add),
        label: Text(context.tr('Prijavi predmet', 'Report an item')),
      ),
      bottomNavigationBar: LostlyNavigation(
        apiService: _api,
        selectedIndex: 0,
        onDestinationSelected: (index) {
          if (index == 3) {
            _openChats();
          } else if (index == 4) {
            _openProfile();
          } else if (index != 0) {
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
}

class SearchFilters {
  const SearchFilters({
    this.status,
    this.category,
    this.daysBack,
    this.group,
    this.radiusKm = 2,
  });

  final String? status;
  final String? category;
  final int? daysBack;
  final String? group;
  final double radiusKm;

  SearchFilters copyWith({
    String? status,
    String? category,
    int? daysBack,
    String? group,
    double? radiusKm,
    bool clearStatus = false,
    bool clearCategory = false,
    bool clearDaysBack = false,
    bool clearGroup = false,
  }) => SearchFilters(
    status: clearStatus ? null : status ?? this.status,
    category: clearCategory ? null : category ?? this.category,
    daysBack: clearDaysBack ? null : daysBack ?? this.daysBack,
    group: clearGroup ? null : group ?? this.group,
    radiusKm: radiusKm ?? this.radiusKm,
  );
}

class SearchResultsScreen extends StatefulWidget {
  const SearchResultsScreen({
    super.key,
    required this.api,
    required this.user,
    required this.query,
    required this.filters,
  });

  final LostlyApiService api;
  final LostlyUser user;
  final String query;
  final SearchFilters filters;

  @override
  State<SearchResultsScreen> createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends State<SearchResultsScreen> {
  late SearchFilters _filters;
  late Future<List<ItemReport>> _reports;

  @override
  void initState() {
    super.initState();
    _filters = widget.filters;
    _reports = _loadReports();
  }

  Future<List<ItemReport>> _loadReports() => widget.api.getReports(
    query: widget.query,
    status: _filters.status,
    category: _filters.category,
    daysBack: _filters.daysBack,
    group: _filters.group,
    radiusKm: _filters.radiusKm,
  );

  void _changeFilters(SearchFilters Function(SearchFilters) update) {
    setState(() {
      _filters = update(_filters);
      _reports = _loadReports();
    });
  }

  Future<void> _showFilters() async {
    final filters = await showModalBottomSheet<SearchFilters>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SearchFiltersSheet(
        api: widget.api,
        query: widget.query,
        initialFilters: _filters,
      ),
    );
    if (filters == null || !mounted) return;
    setState(() {
      _filters = filters;
      _reports = _loadReports();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageCanvas,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back),
                  ),
                  Expanded(
                    child: Container(
                      height: 52,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      alignment: Alignment.centerLeft,
                      decoration: BoxDecoration(
                        color: context.panelColor,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x14000000),
                            blurRadius: 8,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Text(
                        widget.query.isEmpty
                            ? 'Pretraži predmete'
                            : widget.query,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 17),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _showFilters,
                    icon: const Icon(Icons.tune),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                scrollDirection: Axis.horizontal,
                children: [
                  OutlinedButton.icon(
                    onPressed: _showFilters,
                    icon: const Icon(Icons.tune, size: 18),
                    label: Text('${_activeFilterCount(_filters)}'),
                  ),
                  if (_filters.status != null)
                    _ActiveFilterChip(
                      label: _filters.status == 'LOST'
                          ? 'Izgubljeno'
                          : 'Pronađeno',
                      onRemove: () => _changeFilters(
                        (filters) => filters.copyWith(clearStatus: true),
                      ),
                    ),
                  if (_filters.category != null)
                    _ActiveFilterChip(
                      label: _filters.category!,
                      onRemove: () => _changeFilters(
                        (filters) => filters.copyWith(clearCategory: true),
                      ),
                    ),
                  if (_filters.daysBack != null)
                    _ActiveFilterChip(
                      label: _dateFilterLabel(_filters.daysBack!),
                      onRemove: () => _changeFilters(
                        (filters) => filters.copyWith(clearDaysBack: true),
                      ),
                    ),
                  if (_filters.group != null)
                    _ActiveFilterChip(
                      label: _filters.group!,
                      onRemove: () => _changeFilters(
                        (filters) => filters.copyWith(clearGroup: true),
                      ),
                    ),
                  _ActiveFilterChip(
                    label: _formatRadius(_filters.radiusKm),
                    onRemove: () => _changeFilters(
                      (filters) => filters.copyWith(radiusKm: 50),
                    ),
                  ),
                ],
              ),
            ),
            FutureBuilder<List<ItemReport>>(
              future: _reports,
              builder: (context, snapshot) {
                final reports = snapshot.data;
                return Expanded(
                  child: snapshot.connectionState == ConnectionState.waiting
                      ? const Center(child: CircularProgressIndicator())
                      : snapshot.hasError
                      ? _LoadError(
                          onRetry: () =>
                              setState(() => _reports = _loadReports()),
                        )
                      : reports == null || reports.isEmpty
                      ? const Center(
                          child: LocalizedText(
                            'Nema rezultata pretrage.',
                            'No search results.',
                          ),
                        )
                      : Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text.rich(
                                      TextSpan(
                                        children: [
                                          TextSpan(
                                            text:
                                                '${reports.length} rezultata ',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Text(
                                    'u krugu od ${_formatRadius(_filters.radiusKm)}',
                                    style: TextStyle(color: context.panelMuted),
                                  ),
                                  const Icon(Icons.swap_vert),
                                  const SizedBox(width: 4),
                                  const LocalizedText('Najnovije', 'Newest'),
                                ],
                              ),
                            ),
                            Expanded(
                              child: ListView.separated(
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  6,
                                  20,
                                  20,
                                ),
                                itemCount: reports.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (context, index) => _ReportCard(
                                  report: reports[index],
                                  compact: true,
                                ),
                              ),
                            ),
                          ],
                        ),
                );
              },
            ),
          ],
        ),
      ),
      bottomNavigationBar: LostlyNavigation(
        apiService: widget.api,
        selectedIndex: 0,
        onDestinationSelected: (index) {
          if (index == 3) {
            Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) =>
                    ChatListScreen(user: widget.user, apiService: widget.api),
              ),
            );
          } else if (index == 4) {
            Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) =>
                    ProfileScreen(user: widget.user, apiService: widget.api),
              ),
            );
          } else if (index != 0) {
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
}

class _SearchEntry extends StatelessWidget {
  const _SearchEntry({
    required this.controller,
    required this.onSearch,
    required this.onFilters,
  });

  final TextEditingController controller;
  final VoidCallback onSearch;
  final VoidCallback onFilters;

  @override
  Widget build(BuildContext context) => Container(
    height: 58,
    padding: const EdgeInsets.symmetric(horizontal: 12),
    decoration: BoxDecoration(
      color: context.panelColor,
      borderRadius: BorderRadius.circular(18),
      boxShadow: const [
        BoxShadow(
          color: Color(0x12000000),
          blurRadius: 10,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: Row(
      children: [
        IconButton(
          tooltip: 'Pretraži',
          onPressed: onSearch,
          icon: const Icon(
            Icons.search,
            color: LostlyColors.mutedText,
            size: 26,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: controller,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => onSearch(),
            decoration: const InputDecoration(
              hintText: 'Traži novčanik, ključeve, telefon...',
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              filled: false,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
        IconButton(onPressed: onFilters, icon: const Icon(Icons.tune)),
      ],
    ),
  );
}

class _QuickFilter extends StatelessWidget {
  const _QuickFilter({
    required this.label,
    required this.onTap,
    this.color,
    this.selected = false,
  });

  final String label;
  final Color? color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 42),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        backgroundColor: selected
            ? (context.isDark ? LostlyColors.signalSoft : LostlyColors.graphite)
            : context.panelColor,
        foregroundColor: selected
            ? (context.isDark ? LostlyColors.graphite : Colors.white)
            : context.panelText,
        side: BorderSide(
          color: selected && context.isDark
              ? LostlyColors.signalSoft
              : context.panelOutline,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Row(
        children: [
          if (color != null) ...[
            Icon(Icons.circle, size: 9, color: color),
            const SizedBox(width: 7),
          ],
          Text(label),
        ],
      ),
    ),
  );
}

class _MatchBanner extends StatelessWidget {
  const _MatchBanner({required this.summary});

  final MatchSummary summary;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: LostlyColors.graphite,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: LostlyColors.signal,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.link, size: 28),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${summary.count} moguća poklapanja',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (summary.group.isNotEmpty)
                Text(
                  'od toga u grupi ${summary.group}',
                  style: const TextStyle(color: Color(0xFFADB2B5)),
                ),
            ],
          ),
        ),
        const Icon(Icons.chevron_right, color: LostlyColors.signal, size: 28),
      ],
    ),
  );
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.report, required this.compact});

  final ItemReport report;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final statusColor = report.isFound ? LostlyColors.found : LostlyColors.lost;
    return Container(
      padding: EdgeInsets.all(compact ? 12 : 14),
      decoration: BoxDecoration(
        color: context.panelColor,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: compact ? 14 : 16,
            height: compact ? 14 : 16,
            margin: EdgeInsets.only(
              top: compact ? 7 : 10,
              right: compact ? 10 : 12,
            ),
            decoration: BoxDecoration(
              color: LostlyColors.canvas,
              shape: BoxShape.circle,
            ),
          ),
          _ItemPlaceholder(report: report, size: compact ? 56 : 82),
          SizedBox(width: compact ? 12 : 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        report.isFound ? 'PRONAĐENO' : 'IZGUBLJENO',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      _timeAgo(report.createdAt),
                      style: TextStyle(color: context.panelMuted, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Text(
                  report.title,
                  maxLines: compact ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 16 : 17,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE5E8EA),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _categoryShort(report.category),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        report.location ?? report.category,
                        maxLines: compact ? 1 : 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.panelMuted,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
                if (!compact && report.group != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    report.group!,
                    style: TextStyle(color: context.panelMuted, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemPlaceholder extends StatelessWidget {
  const _ItemPlaceholder({required this.report, required this.size});

  final ItemReport report;
  final double size;

  @override
  Widget build(BuildContext context) {
    final icon = switch (report.category) {
      'Ključevi' => Icons.key,
      'Telefoni i elektronika' => Icons.phone_iphone,
      'Dokumenti' => Icons.badge_outlined,
      'Nakit' => Icons.diamond_outlined,
      'Odjeća' => Icons.checkroom,
      _ => Icons.account_balance_wallet_outlined,
    };
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: report.isFound
            ? const Color(0xFFE3E7E8)
            : const Color(0xFFDCE4E9),
        borderRadius: BorderRadius.circular(15),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: ReportPhoto(
          url: report.photoUrl,
          placeholder: Icon(
            icon,
            size: size * 0.45,
            color: const Color(0xFF536678),
          ),
        ),
      ),
    );
  }
}

class _SearchFiltersSheet extends StatefulWidget {
  const _SearchFiltersSheet({
    required this.api,
    required this.query,
    required this.initialFilters,
  });

  final LostlyApiService api;
  final String query;
  final SearchFilters initialFilters;

  @override
  State<_SearchFiltersSheet> createState() => _SearchFiltersSheetState();
}

class _SearchFiltersSheetState extends State<_SearchFiltersSheet> {
  late SearchFilters _filters;
  late final Future<List<String>> _categories;
  late final Future<List<String>> _groups;
  int? _count;
  var _countRequest = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _filters = widget.initialFilters;
    _categories = widget.api.getCategories();
    _groups = widget.api.getGroups();
    _refreshCount();
  }

  Future<void> _refreshCount() async {
    final requestId = ++_countRequest;
    setState(() {
      _count = null;
      _error = null;
    });
    try {
      final reports = await widget.api.getReports(
        query: widget.query,
        status: _filters.status,
        category: _filters.category,
        daysBack: _filters.daysBack,
        group: _filters.group,
        radiusKm: _filters.radiusKm,
      );
      if (mounted && requestId == _countRequest) {
        setState(() => _count = reports.length);
      }
    } on LostlyApiException catch (error) {
      if (mounted && requestId == _countRequest) {
        setState(() => _error = error.message);
      }
    }
  }

  void _change(SearchFilters Function(SearchFilters) update) {
    setState(() => _filters = update(_filters));
    _refreshCount();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        decoration: BoxDecoration(
          color: context.panelColor,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 10),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFB8BEC3),
                borderRadius: BorderRadius.circular(5),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Filteri',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        _change((_) => const SearchFilters(radiusKm: 50)),
                    child: const LocalizedText('Očisti sve', 'Clear all'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                children: [
                  const _FilterHeading('Vrsta prijave'),
                  const SizedBox(height: 10),
                  SegmentedButton<String?>(
                    segments: const [
                      ButtonSegment(
                        value: null,
                        label: LocalizedText('Sve', 'All'),
                      ),
                      ButtonSegment(
                        value: 'LOST',
                        label: LocalizedText('Izgubljeno', 'Lost'),
                      ),
                      ButtonSegment(
                        value: 'FOUND',
                        label: LocalizedText('Pronađeno', 'Found'),
                      ),
                    ],
                    selected: {_filters.status},
                    onSelectionChanged: (selected) {
                      final status = selected.first;
                      _change(
                        (filters) => filters.copyWith(
                          status: status,
                          clearStatus: status == null,
                        ),
                      );
                    },
                    showSelectedIcon: false,
                  ),
                  const SizedBox(height: 22),
                  const _FilterHeading('Kategorija'),
                  const SizedBox(height: 8),
                  FutureBuilder<List<String>>(
                    future: _categories,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return const Text(
                          'Kategorije se trenutno ne mogu učitati.',
                        );
                      }
                      if (!snapshot.hasData) {
                        return const Padding(
                          padding: EdgeInsets.all(12),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      return Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final category in snapshot.data!)
                            FilterChip(
                              label: Text(category),
                              selected: _filters.category == category,
                              onSelected: (_) => _change(
                                (filters) => filters.copyWith(
                                  category: _filters.category == category
                                      ? null
                                      : category,
                                  clearCategory: _filters.category == category,
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 22),
                  const _FilterHeading('Datum'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final (label, days) in const [
                        ('Danas', 1),
                        ('Zadnjih 7 dana', 7),
                        ('Zadnjih 30 dana', 30),
                      ])
                        ChoiceChip(
                          label: Text(label),
                          selected: _filters.daysBack == days,
                          onSelected: (_) => _change(
                            (filters) => filters.copyWith(
                              daysBack: _filters.daysBack == days ? null : days,
                              clearDaysBack: _filters.daysBack == days,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  const _FilterHeading('Zajednica'),
                  const SizedBox(height: 8),
                  FutureBuilder<List<String>>(
                    future: _groups,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return const Text(
                          'Zajednice se trenutno ne mogu učitati.',
                        );
                      }
                      if (!snapshot.hasData) {
                        return const Padding(
                          padding: EdgeInsets.all(12),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      return Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final group in snapshot.data!)
                            ChoiceChip(
                              label: Text(group),
                              selected: _filters.group == group,
                              onSelected: (_) => _change(
                                (filters) => filters.copyWith(
                                  group: _filters.group == group ? null : group,
                                  clearGroup: _filters.group == group,
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      const Expanded(child: _FilterHeading('Lokacija')),
                      Text('U krugu od ${_formatRadius(_filters.radiusKm)}'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.api.searchLocation == null
                              ? context.tr(
                                  'Centar, Sarajevo',
                                  'Central Sarajevo',
                                )
                              : context.tr('Moja lokacija', 'My location'),
                        ),
                      ),
                      if (widget.api.preferences.value.locationMode ==
                          'while_using')
                        TextButton(
                          onPressed: () async {
                            final point = await widget.api.locate(
                              requestPermission: true,
                            );
                            if (!context.mounted) return;
                            if (point == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    context.tr(
                                      'Lokacija nije dostupna.',
                                      'Location unavailable.',
                                    ),
                                  ),
                                ),
                              );
                            } else {
                              _refreshCount();
                            }
                          },
                          child: Text(
                            context.tr(
                              'Koristi moju lokaciju',
                              'Use my location',
                            ),
                          ),
                        ),
                    ],
                  ),
                  Slider(
                    value: _filters.radiusKm,
                    min: 0.5,
                    max: 50,
                    divisions: 99,
                    onChanged: (value) => setState(
                      () => _filters = _filters.copyWith(radiusKm: value),
                    ),
                    onChangeEnd: (_) => _refreshCount(),
                  ),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('500 m'),
                      LocalizedText('Cijeli grad', 'Entire city'),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              child: Column(
                children: [
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        _error!,
                        style: const TextStyle(color: LostlyColors.lost),
                      ),
                    ),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _count == null
                          ? null
                          : () => Navigator.pop(context, _filters),
                      child: Text(
                        _count == null
                            ? 'Učitavanje rezultata...'
                            : 'Prikaži $_count rezultata',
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
}

class _FilterHeading extends StatelessWidget {
  const _FilterHeading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
  );
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const LocalizedText(
            'Podaci se trenutno ne mogu učitati.',
            'Could not load the data.',
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: onRetry,
            child: const LocalizedText('Pokušaj ponovo', 'Try again'),
          ),
        ],
      ),
    ),
  );
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 18),
    child: Center(child: Text(message)),
  );
}

String _categoryShort(String category) => switch (category) {
  'Novčanici i torbe' => 'TORBE',
  'Telefoni i elektronika' => 'UREĐAJI',
  'Ključevi' => 'KLJUČEVI',
  _ => category.toUpperCase(),
};

String _formatRadius(double kilometers) => kilometers < 1
    ? '${(kilometers * 1000).round()} m'
    : '${kilometers.toStringAsFixed(kilometers % 1 == 0 ? 0 : 1)} km';

int _activeFilterCount(SearchFilters filters) =>
    (filters.status == null ? 0 : 1) +
    (filters.category == null ? 0 : 1) +
    (filters.daysBack == null ? 0 : 1) +
    (filters.group == null ? 0 : 1) +
    1;

String _dateFilterLabel(int days) => switch (days) {
  1 => 'Danas',
  7 => 'Zadnjih 7 dana',
  _ => 'Zadnjih 30 dana',
};

String _timeAgo(DateTime dateTime) {
  final difference = DateTime.now().difference(dateTime.toLocal());
  if (difference.inMinutes < 1) return 'upravo';
  if (difference.inMinutes < 60) return 'prije ${difference.inMinutes} min';
  if (difference.inHours < 24) return 'prije ${difference.inHours} h';
  if (difference.inDays == 1) return 'Jučer';
  return 'prije ${difference.inDays} dana';
}
