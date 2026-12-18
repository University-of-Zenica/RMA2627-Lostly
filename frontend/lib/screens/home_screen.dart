import '../components/profile_surface.dart';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/community.dart';
import '../models/item_report.dart';
import '../models/lostly_user.dart';
import '../navigation/lostly_navigation.dart';
import '../services/lostly_api_service.dart';
import '../theme/colors.dart';
import '../config/config.dart';
import 'chat_list_screen.dart';
import 'communities_screen.dart';
import 'report_item_screen.dart';
import '../app/language.dart';
import '../components/report_photo.dart';
import '../components/skeleton_report_card.dart';
import 'profile_screen.dart';
import 'item_details_screen.dart';
import 'map_screen.dart';
import 'matches_screen.dart';
import 'notifications_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.user, this.apiService});

  final LostlyUser user;
  final LostlyApiService? apiService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

extension on BuildContext {
  Color get selectedFilterFill => isDark ? Colors.white : Colors.black;
  Color get selectedFilterInk => isDark ? Colors.black : Colors.white;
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
        minimumSize: const Size(0, 36),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        backgroundColor: context.selectedFilterFill,
        foregroundColor: context.selectedFilterInk,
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
  late Future<MatchSummary?> _matches;

  @override
  void initState() {
    super.initState();
    _api = widget.apiService ?? LostlyApiService.shared;
    _api.reportPublicationCount.addListener(_reportPublished);
    _api.offlineStatus.addListener(_offlineChanged);
    _api.cachedReportsSyncedAt.addListener(_offlineChanged);
    _user = widget.user;
    _reload();
  }

  String? _city;

  Future<void> _pickCity() async {
    final selection = await showModalBottomSheet<(String?,)>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final city in <String?>[
              null,
              'Sarajevo',
              'Banja Luka',
              'Bihać',
              'Mostar',
              'Tuzla',
              'Zenica',
              'Travnik',
            ])
              ListTile(
                title: Text(city ?? context.tr('Svi gradovi', 'All cities')),
                trailing: city == _city ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(context, (city,)),
              ),
          ],
        ),
      ),
    );
    if (!mounted || selection == null || selection.$1 == _city) return;
    setState(() {
      _city = selection.$1;
      _reload();
    });
  }

  bool _oldestFirst = false;
  void _reportPublished() => setState(_reload);

  void _offlineChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _openMatches() async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => MatchesScreen(api: _api)));
    if (!mounted) return;
    setState(() {
      _matches = _loadMatches();
    });
  }

  Future<MatchSummary?> _loadMatches() async {
    try {
      return await _api.getMatchSummary();
    } on LostlyApiException {
      return null;
    }
  }

  void _reload() {
    _reports = _api.getReports(oldest: _oldestFirst, city: _city);
    _matches = _loadMatches();
  }

  @override
  void dispose() {
    _api.reportPublicationCount.removeListener(_reportPublished);
    _api.offlineStatus.removeListener(_offlineChanged);
    _api.cachedReportsSyncedAt.removeListener(_offlineChanged);
    _queryController.dispose();
    super.dispose();
  }

  Future<void> _openResults({
    SearchFilters filters = const SearchFilters(),
  }) async {
    final query = _queryController.text.trim();
    FocusScope.of(context).unfocus();
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SearchResultsScreen(
          api: _api,
          user: _user,
          query: query,
          filters: _withCity(filters),
        ),
      ),
    );
    if (!mounted) return;
    _queryController.clear();
    await _refreshHome();
  }

  Future<void> _refreshHome() async {
    final user = await _api.restoreSession();
    if (!mounted) return;
    setState(() {
      if (user != null) _user = user;
      _reload();
    });
  }

  Future<void> _openProfile() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ProfileScreen(user: _user, apiService: _api),
      ),
    );
    await _refreshHome();
  }

  Future<void> _openMap() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => MapScreen(
          api: _api,
          user: _user,
          filters: SearchFilters(city: _city, radiusKm: null),
          oldest: _oldestFirst,
        ),
      ),
    );
    await _refreshHome();
  }

  Future<void> _openChats() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ChatListScreen(user: _user, apiService: _api),
      ),
    );
    await _refreshHome();
  }

  Future<void> _openCommunities() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CommunitiesScreen(user: _user, api: _api),
      ),
    );
    if (mounted) await _refreshHome();
  }

  SearchFilters _withCity(SearchFilters filters) =>
      _city == null || filters.city != null
      ? filters
      : filters.copyWith(city: _city, clearRadius: true);

  Future<void> _openFilters() async {
    FocusScope.of(context).unfocus();
    final filters = await showSearchFilters(
      context,
      _api,
      _queryController.text.trim(),
      _withCity(const SearchFilters()),
    );
    if (!mounted) return;
    if (filters == null) {
      _queryController.clear();
      return;
    }
    await _openResults(filters: filters);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.pageCanvas,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            setState(_reload);
            await _reports;
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Row(
                children: [
                  const Icon(Icons.location_on_outlined, size: 23),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _city ?? context.tr('Svi gradovi', 'All cities'),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _pickCity,
                    icon: const Icon(Icons.expand_more, size: 18),
                    tooltip: context.tr(
                      'Promijeni lokaciju',
                      'Change search location',
                    ),
                  ),
                  IconButton(
                    tooltip: context.tr('Obavijesti', 'Notifications'),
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
              if (_api.offlineStatus.value) ...[
                _OfflineBanner(
                  syncedAt: _api.cachedReportsSyncedAt.value,
                  onRetry: () => setState(_reload),
                ),
                const SizedBox(height: 16),
              ],
              const LocalizedText(
                'Izgubljeno i pronađeno',
                'Lost and found',
                style: TextStyle(
                  fontFamily: 'Barlow Condensed',
                  fontSize: 32,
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
                      label: context.tr('Sve', 'All'),
                      selected: true,
                      onTap: () => _openResults(),
                    ),
                    _QuickFilter(
                      label: context.tr('Izgubljeno', 'Lost'),
                      color: LostlyColors.lost,
                      onTap: () => _openResults(
                        filters: const SearchFilters(status: 'LOST'),
                      ),
                    ),
                    _QuickFilter(
                      label: context.tr('Pronađeno', 'Found'),
                      color: LostlyColors.found,
                      onTap: () => _openResults(
                        filters: const SearchFilters(status: 'FOUND'),
                      ),
                    ),
                    _QuickFilter(
                      label: context.tr('Moje zajednice', 'My communities'),
                      onTap: () => _openResults(
                        filters: const SearchFilters(
                          myGroups: true,
                          radiusKm: null,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              FutureBuilder<MatchSummary?>(
                future: _matches,
                builder: (context, snapshot) {
                  return InkWell(
                    onTap: _openMatches,
                    child: _MatchBanner(
                      summary: snapshot.data,
                      unavailable:
                          snapshot.connectionState == ConnectionState.done &&
                          !snapshot.hasData,
                    ),
                  );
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
                  if (_api.offlineStatus.value)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: context.panelOutline,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          child: Text(
                            context.tr('Sačuvano', 'Saved'),
                            style: TextStyle(
                              color: context.panelMuted,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  TextButton(
                    onPressed: () => setState(() {
                      _oldestFirst = !_oldestFirst;
                      _reload();
                    }),
                    child: Text(
                      _oldestFirst
                          ? context.tr('Prvo najstarije', 'Oldest first')
                          : context.tr('Prvo najnovije', 'Newest first'),
                    ),
                  ),
                ],
              ),
              FutureBuilder<List<ItemReport>>(
                future: _reports,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Column(
                      children: [
                        SkeletonReportCard(),
                        SizedBox(height: 12),
                        SkeletonReportCard(),
                        SizedBox(height: 12),
                        SkeletonReportCard(),
                      ],
                    );
                  }
                  if (snapshot.hasError) {
                    return _LoadError(
                      onRetry: () => setState(() {
                        _reports = _api.getReports(
                          oldest: _oldestFirst,
                          city: _city,
                        );
                      }),
                    );
                  }
                  final reports = snapshot.data ?? const <ItemReport>[];
                  if (reports.isEmpty) {
                    return _InlineError(
                      message: context.tr(
                        'Još nema prijavljenih predmeta.',
                        'No items reported yet.',
                      ),
                    );
                  }
                  return Column(
                    children: [
                      for (final report in reports.take(8))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _ReportCard(
                            report: report,
                            compact: false,
                            onChanged: () => setState(_reload),
                            api: _api,
                          ),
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
        onPressed: _api.offlineStatus.value
            ? null
            : () => Navigator.of(context).push<bool>(
                MaterialPageRoute(builder: (_) => ReportItemScreen(api: _api)),
              ),
        backgroundColor: _api.offlineStatus.value
            ? context.panelOutline
            : LostlyColors.signal,
        foregroundColor: LostlyColors.graphite,
        icon: const Icon(Icons.add),
        label: Text(context.tr('Prijavi predmet', 'Report an item')),
      ),
      bottomNavigationBar: LostlyNavigation(
        apiService: _api,
        selectedIndex: 0,
        onDestinationSelected: (index) {
          if (index == 1) {
            _openMap();
          } else if (index == 2) {
            _openCommunities();
          } else if (index == 3) {
            _openChats();
          } else if (index == 4) {
            _openProfile();
          }
        },
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.syncedAt, required this.onRetry});

  final DateTime? syncedAt;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final time = syncedAt;
    final syncedTime = time == null
        ? '--:--'
        : '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF202328),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.wifi_off, color: LostlyColors.signal, size: 23),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LocalizedText(
                  'Nema internet veze',
                  'No internet connection',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  time == null
                      ? context.tr(
                          'Nema ranije sačuvanih prijava za prikaz.',
                          'No previously saved reports are available.',
                        )
                      : context.tr(
                          'Prikazujemo prijave sačuvane u $syncedTime',
                          'Showing reports saved at $syncedTime',
                        ),
                  style: const TextStyle(
                    color: Color(0xFFCFD2D6),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: LostlyColors.signal,
              minimumSize: const Size(54, 38),
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: const LocalizedText('Pokušaj', 'Retry'),
          ),
        ],
      ),
    );
  }
}

class SearchFilters {
  const SearchFilters({
    this.status,
    this.city,
    this.category,
    this.daysBack,
    this.dates,
    this.myGroups = false,
    this.center,
    this.communityId,
    this.communityName,
    this.radiusKm = 2,
  });

  final String? status;
  final String? city;
  final String? category;
  final int? daysBack;
  final DateTimeRange? dates;
  final bool myGroups;
  final LatLng? center;
  DateTime? get until => dates == null
      ? null
      : DateTime(dates!.end.year, dates!.end.month, dates!.end.day + 1);

  /// Samo zajednice čiji je korisnik trenutno član.
  final String? communityId;
  final String? communityName;
  final double? radiusKm;

  Future<List<ItemReport>> search(
    LostlyApiService api,
    String query, {
    bool oldest = false,
  }) {
    final today = DateUtils.dateOnly(DateTime.now());
    return api.getReports(
      query: query,
      status: status,
      city: city,
      category: category,
      communityId: communityId,
      myGroups: myGroups,
      daysBack: daysBack == 1 ? null : daysBack,
      from: daysBack == 1 ? today : dates?.start,
      until: daysBack == 1
          ? DateTime(today.year, today.month, today.day + 1)
          : until,
      radiusKm: radiusKm,
      location: center,
      oldest: oldest,
    );
  }

  SearchFilters copyWith({
    String? status,
    String? city,
    String? category,
    int? daysBack,
    String? communityId,
    String? communityName,
    double? radiusKm,
    DateTimeRange? dates,
    bool clearDates = false,
    bool? myGroups,
    LatLng? center,
    bool clearRadius = false,
    bool clearStatus = false,
    bool clearCategory = false,
    bool clearDaysBack = false,
    bool clearCommunity = false,
  }) => SearchFilters(
    city: city ?? this.city,
    status: clearStatus ? null : status ?? this.status,
    category: clearCategory ? null : category ?? this.category,
    center: center ?? this.center,
    myGroups: myGroups ?? this.myGroups,
    dates: clearDates || daysBack != null ? null : dates ?? this.dates,
    daysBack: clearDaysBack || dates != null ? null : daysBack ?? this.daysBack,
    communityId: clearCommunity ? null : communityId ?? this.communityId,
    communityName: clearCommunity ? null : communityName ?? this.communityName,
    radiusKm: clearRadius ? null : radiusKm ?? this.radiusKm,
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
  late final _searchInput = TextEditingController(text: widget.query);
  @override
  void dispose() {
    _searchInput.dispose();
    super.dispose();
  }

  bool _oldest = false;
  late Future<List<ItemReport>> _reports;

  @override
  void initState() {
    super.initState();
    _filters = widget.filters;
    _reports = _loadReports();
  }

  Future<List<ItemReport>> _loadReports() =>
      _filters.search(widget.api, _searchInput.text.trim(), oldest: _oldest);

  void _reloadReports() {
    final reports = _loadReports();
    setState(() {
      _reports = reports;
    });
  }

  void _changeFilters(SearchFilters Function(SearchFilters) update) {
    setState(() {
      _filters = update(_filters);
      _reports = _loadReports();
    });
  }

  Future<void> _showFilters() async {
    FocusScope.of(context).unfocus();
    final filters = await showSearchFilters(
      context,
      widget.api,
      _searchInput.text.trim(),
      _filters,
    );
    if (!mounted) return;
    if (filters == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _filters = filters;
      _reports = _loadReports();
    });
  }

  /// Otvara mapu s istom pretragom i filterima.
  void _openMap() => Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => MapScreen(
        api: widget.api,
        user: widget.user,
        query: _searchInput.text.trim(),
        filters: _filters,
        oldest: _oldest,
      ),
    ),
  );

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
                    child: _SearchEntry(
                      controller: _searchInput,
                      onSearch: _reloadReports,
                      onFilters: _showFilters,
                    ),
                  ),
                  IconButton(
                    tooltip: context.tr('Mapa', 'Map'),
                    onPressed: _openMap,
                    icon: const Icon(Icons.map_outlined),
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
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 36),
                    ),
                    icon: const Icon(Icons.tune, size: 18),
                    label: Text('${_activeFilterCount(_filters)}'),
                  ),
                  if (_filters.myGroups)
                    _ActiveFilterChip(
                      label: context.tr('Moje zajednice', 'My communities'),
                      onRemove: () =>
                          _changeFilters((f) => f.copyWith(myGroups: false)),
                    ),
                  if (_filters.status != null)
                    _ActiveFilterChip(
                      label: _filters.status == 'LOST'
                          ? context.tr('Izgubljeno', 'Lost')
                          : context.tr('Pronađeno', 'Found'),
                      onRemove: () => _changeFilters(
                        (filters) => filters.copyWith(clearStatus: true),
                      ),
                    ),
                  if (_filters.category != null)
                    _ActiveFilterChip(
                      label: context.categoryLabel(_filters.category!),
                      onRemove: () => _changeFilters(
                        (filters) => filters.copyWith(clearCategory: true),
                      ),
                    ),
                  if (_filters.daysBack != null)
                    _ActiveFilterChip(
                      label: _dateFilterLabel(context, _filters.daysBack!),
                      onRemove: () => _changeFilters(
                        (filters) => filters.copyWith(clearDaysBack: true),
                      ),
                    ),
                  if (_filters.dates case final range?)
                    _ActiveFilterChip(
                      label: _rangeLabel(context, range),
                      onRemove: () =>
                          _changeFilters((f) => f.copyWith(clearDates: true)),
                    ),
                  if (_filters.communityId != null)
                    _ActiveFilterChip(
                      label:
                          _filters.communityName ??
                          context.tr('Zajednica', 'Community'),
                      onRemove: () => _changeFilters(
                        (filters) => filters.copyWith(clearCommunity: true),
                      ),
                    ),
                  if (_filters.radiusKm != null)
                    _ActiveFilterChip(
                      label: formatRadius(_filters.radiusKm!),
                      onRemove: () => _changeFilters(
                        (filters) => filters.copyWith(clearRadius: true),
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
                      ? _LoadError(onRetry: _reloadReports)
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
                                            text: context.tr(
                                              '${reports.length} rezultata ',
                                              '${reports.length} results ',
                                            ),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          if (_filters.radiusKm != null)
                                            TextSpan(
                                              text: context.tr(
                                                'u krugu od ${formatRadius(_filters.radiusKm!)}',
                                                'within ${formatRadius(_filters.radiusKm!)}',
                                              ),
                                              style: TextStyle(
                                                color: context.panelMuted,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  TextButton.icon(
                                    style: TextButton.styleFrom(
                                      minimumSize: Size.zero,
                                    ),
                                    onPressed: () => setState(() {
                                      _oldest = !_oldest;
                                      _reports = _loadReports();
                                    }),
                                    icon: const Icon(Icons.swap_vert, size: 18),
                                    label: Text(
                                      _oldest
                                          ? context.tr('Najstarije', 'Oldest')
                                          : context.tr('Najnovije', 'Newest'),
                                    ),
                                  ),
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
                                  api: widget.api,
                                  report: reports[index],
                                  compact: true,
                                  onChanged: _reloadReports,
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
          if (index == 0) {
            Navigator.pop(context);
          } else if (index == 1) {
            _openMap();
          } else if (index == 2) {
            Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) =>
                    CommunitiesScreen(user: widget.user, api: widget.api),
              ),
            );
          } else if (index == 3) {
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
    height: 52,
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
          tooltip: context.tr('Pretraži', 'Search'),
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
            decoration: InputDecoration(
              hintText: context.tr(
                'Traži novčanik, ključeve, telefon...',
                'Search wallets, keys, phones...',
              ),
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
            ? context.selectedFilterFill
            : context.panelColor,
        foregroundColor: selected
            ? context.selectedFilterInk
            : context.panelText,
        side: BorderSide(
          color: selected ? context.selectedFilterFill : context.panelOutline,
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
  const _MatchBanner({required this.summary, required this.unavailable});

  final MatchSummary? summary;
  final bool unavailable;

  @override
  Widget build(BuildContext context) {
    final count = summary?.count;
    final group = summary?.group ?? '';
    return Container(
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
            child: const Icon(
              Icons.link,
              size: 28,
              color: LostlyColors.graphite,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  count == null
                      ? context.tr('Moguća poklapanja', 'Possible matches')
                      : context.tr(
                          count == 1
                              ? '1 moguće poklapanje'
                              : '$count mogućih poklapanja',
                          count == 1
                              ? '1 possible match'
                              : '$count possible matches',
                        ),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (unavailable || group.isNotEmpty)
                  Text(
                    unavailable
                        ? context.tr(
                            'Poklapanja trenutno nisu dostupna.',
                            'Matches are unavailable.',
                          )
                        : context.tr(
                            'od toga u grupi $group',
                            'including matches in $group',
                          ),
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
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({
    required this.api,
    required this.report,
    required this.compact,
    required this.onChanged,
  });

  final ItemReport report;
  final bool compact;
  final VoidCallback onChanged;
  final LostlyApiService api;

  @override
  Widget build(BuildContext context) {
    final center =
        api.searchLocation ??
        const LatLng(AppConfig.searchLatitude, AppConfig.searchLongitude);
    final distance = report.latitude == null || report.longitude == null
        ? null
        : const Distance()(center, LatLng(report.latitude!, report.longitude!));
    final statusColor = report.isFound ? LostlyColors.found : LostlyColors.lost;
    return InkWell(
      onTap: () async {
        final changed = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => ItemDetailsScreen(report: report, api: api),
          ),
        );
        if (context.mounted && changed == true) onChanged();
      },
      child: Container(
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
        child: Column(
          children: [
            Row(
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
                    color: context.pageCanvas,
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
                              report.isFound
                                  ? context.tr('PRONAĐENO', 'FOUND')
                                  : context.tr('IZGUBLJENO', 'LOST'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text(
                            timeAgo(context, report.createdAt),
                            style: TextStyle(
                              color: context.panelMuted,
                              fontSize: 12,
                            ),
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
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              locationTag(report),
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
                    ],
                  ),
                ),
              ],
            ),
            if (!compact) ...[
              const Divider(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      report.code,
                      style: TextStyle(
                        color: context.panelMuted,
                        fontSize: 12,
                        fontFamily: 'Barlow Condensed',
                      ),
                    ),
                  ),
                  if (report.group != null)
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .secondaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          report.group!,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSecondaryContainer,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  if (distance != null)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: Text(
                        distance < 1000
                            ? '${distance.round()} m'
                            : '${(distance / 1000).toStringAsFixed(1)} km',
                        style: TextStyle(
                          color: context.panelMuted,
                          fontSize: 11,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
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
    final icon = categoryIcon(report.category);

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

/// Otvara filtere; vraća null ako korisnik odustane.
Future<SearchFilters?> showSearchFilters(
  BuildContext context,
  LostlyApiService api,
  String query,
  SearchFilters filters,
) => showModalBottomSheet<SearchFilters>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (_) =>
      _SearchFiltersSheet(api: api, query: query, initialFilters: filters),
);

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
  late final Future<List<CommunitySummary>> _communities;
  int? _count;
  var _countRequest = 0;
  static const _radii = <double?>[0.5, 1, 2, 5, 10, 25, null];
  String? _error;

  @override
  void initState() {
    super.initState();
    _filters = widget.initialFilters;
    _categories = widget.api.getCategories();
    _communities = widget.api.getMyCommunities();
    _refreshCount();
  }

  Future<void> _pickCenter() async {
    final initial =
        _filters.center ??
        widget.api.searchLocation ??
        const LatLng(AppConfig.searchLatitude, AppConfig.searchLongitude);
    LatLng selected = initial;
    final point = await showDialog<LatLng>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('Centar pretrage', 'Search centre')),
        content: SizedBox(
          width: 320,
          height: 260,
          child: StatefulBuilder(
            builder: (ctx, update) => FlutterMap(
              options: MapOptions(
                initialCenter: initial,
                initialZoom: 14,
                onTap: (_, point) => update(() => selected = point),
              ),
              children: [
                _mapTiles(),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: selected,
                      child: const Icon(
                        Icons.location_pin,
                        color: LostlyColors.lost,
                      ),
                    ),
                  ],
                ),
                SimpleAttributionLayer.singleLink(
                  text: '© OpenStreetMap contributors',
                ),
              ],
            ),
          ),
        ),
        actions: [
          if (widget.api.preferences.value.locationMode == 'while_using')
            TextButton(
              onPressed: () async {
                final point = await widget.api.locate(requestPermission: true);
                if (ctx.mounted && point != null) {
                  Navigator.pop(ctx, point);
                }
              },
              child: Text(ctx.tr('Moja lokacija', 'My location')),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, selected),
            child: Text(ctx.tr('Primijeni', 'Apply')),
          ),
        ],
      ),
    );
    if (mounted && point != null) {
      _change((f) => f.copyWith(center: point));
    }
  }

  Future<void> _refreshCount() async {
    final requestId = ++_countRequest;
    setState(() {
      _count = null;
      _error = null;
    });
    try {
      final reports = await _filters.search(widget.api, widget.query);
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
    final fill = context.selectedFilterFill;
    final ink = context.selectedFilterInk;
    return ChipTheme(
      data: Theme.of(context).chipTheme.copyWith(
        backgroundColor: context.panelColor,
        selectedColor: fill,
        secondarySelectedColor: fill,
        checkmarkColor: ink,
        secondaryLabelStyle: TextStyle(color: ink),
        labelStyle: TextStyle(
          color: WidgetStateColor.resolveWith(
            (states) =>
                states.contains(WidgetState.selected) ? ink : context.panelText,
          ),
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: SafeArea(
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
                      child: LocalizedText(
                        'Filteri',
                        'Filters',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          _change((_) => const SearchFilters(radiusKm: null)),
                      child: const LocalizedText('Očisti sve', 'Clear all'),
                    ),
                    IconButton(
                      tooltip: context.tr('Otkaži', 'Cancel'),
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  children: [
                    const _FilterHeading('Vrsta prijave', 'Report type'),
                    const SizedBox(height: 10),
                    SegmentedButton<String?>(
                      style: SegmentedButton.styleFrom(
                        selectedBackgroundColor: fill,
                        selectedForegroundColor: ink,
                      ),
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
                    const SizedBox(height: 14),
                    const _FilterHeading('Kategorija', 'Category'),
                    const SizedBox(height: 8),
                    FutureBuilder<List<String>>(
                      future: _categories,
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return const LocalizedText(
                            'Kategorije se trenutno ne mogu učitati.',
                            'Categories are unavailable.',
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
                                avatar: Icon(categoryIcon(category), size: 16),
                                label: Text(context.categoryLabel(category)),
                                selected: _filters.category == category,
                                onSelected: (_) => _change(
                                  (filters) => filters.copyWith(
                                    category: _filters.category == category
                                        ? null
                                        : category,
                                    clearCategory:
                                        _filters.category == category,
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    const _FilterHeading('Datum', 'Date'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final (_, days) in const [
                          ('Danas', 1),
                          ('Zadnjih 7 dana', 7),
                          ('Zadnjih 30 dana', 30),
                        ])
                          ChoiceChip(
                            label: Text(_dateFilterLabel(context, days)),
                            selected: _filters.daysBack == days,
                            onSelected: (_) => _change(
                              (filters) => filters.copyWith(
                                daysBack: _filters.daysBack == days
                                    ? null
                                    : days,
                                clearDaysBack: _filters.daysBack == days,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        icon: const Icon(
                          Icons.calendar_today_outlined,
                          size: 16,
                        ),
                        label: Text(
                          _filters.dates == null
                              ? context.tr('Odaberi datume', 'Choose dates')
                              : _rangeLabel(context, _filters.dates!),
                        ),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: _filters.dates == null ? null : fill,
                          foregroundColor: _filters.dates == null ? null : ink,
                          minimumSize: const Size(0, 36),
                        ),
                        onPressed: () async {
                          final today = DateTime.now();
                          final range = await showDateRangePicker(
                            context: context,
                            firstDate: DateTime(1900),
                            lastDate: today,
                            initialDateRange: _filters.dates,
                          );
                          if (mounted && range != null) {
                            _change((f) => f.copyWith(dates: range));
                          }
                        },
                      ),
                    ),
                    const _FilterHeading('Zajednica', 'Community'),
                    const SizedBox(height: 8),
                    FutureBuilder<List<CommunitySummary>>(
                      future: _communities,
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return const LocalizedText(
                            'Zajednice se trenutno ne mogu učitati.',
                            'Communities are unavailable.',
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
                            ChoiceChip(
                              label: LocalizedText(
                                'Sve zajednice',
                                'All communities',
                              ),
                              selected: _filters.communityId == null,
                              onSelected: (_) => _change(
                                (f) => f.copyWith(clearCommunity: true),
                              ),
                            ),
                            for (final community in snapshot.data!)
                              ChoiceChip(
                                label: Text(community.name),
                                selected: _filters.communityId == community.id,
                                onSelected: (_) => _change(
                                  (filters) =>
                                      _filters.communityId == community.id
                                      ? filters.copyWith(clearCommunity: true)
                                      : filters.copyWith(
                                          communityId: community.id,
                                          communityName: community.name,
                                        ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        const Expanded(
                          child: _FilterHeading('Lokacija', 'Location'),
                        ),
                        Text(
                          _filters.radiusKm == null
                              ? context.tr('Bez ograničenja', 'Any distance')
                              : context.tr(
                                  'U krugu od ${formatRadius(_filters.radiusKm!)}',
                                  'Within ${formatRadius(_filters.radiusKm!)}',
                                ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _filters.center != null
                                ? '${_filters.center!.latitude.toStringAsFixed(3)}, ${_filters.center!.longitude.toStringAsFixed(3)}'
                                : widget.api.searchLocation == null
                                ? context.tr(
                                    'Centar, Sarajevo',
                                    'Central Sarajevo',
                                  )
                                : context.tr('Moja lokacija', 'My location'),
                          ),
                        ),
                        TextButton(
                          onPressed: _pickCenter,
                          child: Text(context.tr('Promijeni', 'Change')),
                        ),
                      ],
                    ),
                    Slider(
                      value: _radii
                          .indexOf(_filters.radiusKm)
                          .clamp(0, _radii.length - 1)
                          .toDouble(),
                      max: (_radii.length - 1).toDouble(),
                      divisions: _radii.length - 1,
                      onChanged: (value) => setState(() {
                        _count = null;
                        _countRequest++;
                        _filters = _filters.copyWith(
                          radiusKm: _radii[value.round()],
                          clearRadius: _radii[value.round()] == null,
                        );
                      }),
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
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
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
                              ? context.tr(
                                  'Učitavanje rezultata...',
                                  'Loading results...',
                                )
                              : context.tr(
                                  'Prikaži $_count rezultata',
                                  'Show $_count results',
                                ),
                        ),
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

class _FilterHeading extends StatelessWidget {
  const _FilterHeading(this.text, this.english);
  final String english;

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    context.tr(text, english),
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

IconData categoryIcon(String category) => switch (category) {
  'Ključevi' => Icons.key,
  'Telefoni i elektronika' => Icons.phone_iphone,
  'Dokumenti' => Icons.badge_outlined,
  'Nakit' => Icons.diamond_outlined,
  'Odjeća' => Icons.checkroom,
  'Ostalo' => Icons.category_outlined,
  _ => Icons.account_balance_wallet_outlined,
};
String locationTag(ItemReport r) {
  final words = (r.location ?? '').trim().toUpperCase();
  if (words.startsWith('TRAMVAJSKA STANICA MARIJIN') ||
      words.startsWith('MARIJIN DVOR')) {
    return 'MDV';
  }
  final letters = words.replaceAll(RegExp('[^A-ZČĆĐŠŽ]'), '');
  return letters.isEmpty
      ? '—'
      : letters.substring(0, letters.length.clamp(0, 3));
}

String formatRadius(double kilometers) => kilometers < 1
    ? '${(kilometers * 1000).round()} m'
    : '${kilometers.toStringAsFixed(kilometers % 1 == 0 ? 0 : 1)} km';

int _activeFilterCount(SearchFilters filters) =>
    (filters.myGroups ? 1 : 0) +
    (filters.status == null ? 0 : 1) +
    (filters.category == null ? 0 : 1) +
    (filters.daysBack == null && filters.dates == null ? 0 : 1) +
    (filters.communityId == null ? 0 : 1) +
    (filters.radiusKm == null ? 0 : 1);

String _dateFilterLabel(BuildContext context, int days) => switch (days) {
  1 => context.tr('Danas', 'Today'),
  7 => context.tr('Zadnjih 7 dana', 'Last 7 days'),
  _ => context.tr('Zadnjih 30 dana', 'Last 30 days'),
};

String timeAgo(BuildContext context, DateTime dateTime) {
  final difference = DateTime.now().difference(dateTime.toLocal());
  if (difference.inMinutes < 1) return context.tr('upravo', 'just now');
  if (difference.inMinutes < 60) {
    return context.tr(
      'prije ${difference.inMinutes} min',
      '${difference.inMinutes} min ago',
    );
  }
  if (difference.inHours < 24) {
    return context.tr(
      'prije ${difference.inHours} h',
      '${difference.inHours} h ago',
    );
  }
  if (difference.inDays == 1) return context.tr('Jučer', 'Yesterday');
  return context.tr(
    'prije ${difference.inDays} dana',
    '${difference.inDays} days ago',
  );
}

String _rangeLabel(BuildContext context, DateTimeRange range) {
  final format = MaterialLocalizations.of(context).formatCompactDate;
  return '${format(range.start)} – ${format(range.end)}';
}

TileLayer _mapTiles() => TileLayer(
  urlTemplate: const String.fromEnvironment(
    'MAP_TILE_URL',
    defaultValue: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  ),
  userAgentPackageName: 'ba.lostly.app',
);
