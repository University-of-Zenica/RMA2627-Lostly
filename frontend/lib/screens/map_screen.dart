import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../app/language.dart';
import '../components/profile_surface.dart';
import '../config/config.dart';
import '../models/item_report.dart';
import '../models/lostly_user.dart';
import '../navigation/lostly_navigation.dart';
import '../services/lostly_api_service.dart';
import '../theme/colors.dart';
import 'chat_list_screen.dart';
import 'home_screen.dart';
import 'item_details_screen.dart';
import 'profile_screen.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key, required this.api, required this.user});

  final LostlyApiService api;
  final LostlyUser user;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  List<ItemReport> _reports = [];
  String? _selectedId;
  SearchFilters _filters = const SearchFilters();
  final _search = TextEditingController();

  LostlyApiService get api => widget.api;
  LostlyUser get user => widget.user;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      // Učitavaju se obje vrste da oba čipa imaju tačan broj.
      final reports = await _filters
          .copyWith(clearStatus: true)
          .search(api, _search.text.trim());
      if (mounted) setState(() => _reports = reports);
    } on LostlyApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _openFilters() async {
    FocusScope.of(context).unfocus();
    final filters = await showSearchFilters(
      context,
      api,
      _search.text.trim(),
      _filters,
    );
    if (!mounted || filters == null) return;
    setState(() => _filters = filters);
    await _load();
  }

  bool _shows(String type) =>
      _filters.status == null || _filters.status == type;

  /// Gasi jednu vrstu, a ako je već samo jedna upaljena, pali obje.
  void _toggle(String type) => setState(() {
    final other = type == 'LOST' ? 'FOUND' : 'LOST';
    _filters = _filters.status == null
        ? _filters.copyWith(status: other)
        : _filters.copyWith(clearStatus: true);
  });

  Widget _statusChip(String type, String label, Color color) {
    final count = _reports.where((r) => r.type == type).length;
    return FilterChip(
      avatar: Icon(Icons.circle, size: 12, color: color),
      label: Text('$label $count'),
      selected: _shows(type),
      showCheckmark: false,
      selectedColor: LostlyColors.graphite,
      backgroundColor: context.panelColor,
      labelStyle: TextStyle(
        color: _shows(type) ? Colors.white : context.panelText,
        fontWeight: FontWeight.w700,
      ),
      onSelected: (_) => _toggle(type),
    );
  }

  Widget _toolbar() => Padding(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _MapSearchBar(
          controller: _search,
          onSearch: _load,
          onFilters: _openFilters,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            _statusChip(
              'LOST',
              context.tr('Izgubljeno', 'Lost'),
              LostlyColors.lost,
            ),
            _statusChip(
              'FOUND',
              context.tr('Pronađeno', 'Found'),
              LostlyColors.found,
            ),
            ActionChip(
              avatar: Icon(
                Icons.near_me_outlined,
                size: 18,
                color: context.panelText,
              ),
              label: Text(
                _filters.radiusKm == null
                    ? context.tr('Sve', 'All')
                    : formatRadius(_filters.radiusKm!),
              ),
              backgroundColor: context.panelColor,
              labelStyle: TextStyle(
                color: context.panelText,
                fontWeight: FontWeight.w700,
              ),
              onPressed: _openFilters,
            ),
          ],
        ),
      ],
    ),
  );

  /// Prvi dodir označi pin, drugi otvara detalje.
  Future<void> _tapPin(ItemReport report) async {
    if (_selectedId != report.id) {
      setState(() => _selectedId = report.id);
      return;
    }
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ItemDetailsScreen(report: report, api: api),
      ),
    );
    if (mounted && changed == true) await _load();
  }

  Marker _marker(ItemReport report) {
    final size = report.id == _selectedId ? 60.0 : 44.0;
    return Marker(
      point: LatLng(report.latitude!, report.longitude!),
      // Kvadrat okrenut za 45° zauzima dijagonalu, a vrh pokazuje na lokaciju.
      width: size * sqrt2,
      height: size * sqrt2,
      alignment: Alignment.topCenter,
      child: GestureDetector(
        onTap: () => _tapPin(report),
        child: Tooltip(
          message: report.title,
          child: _MapPin(report: report, size: size),
        ),
      ),
    );
  }

  void _open(Widget screen) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));

  void _navigate(int index) {
    if (index == 0) Navigator.pop(context);
    if (index == 2) {
      _open(
        SearchResultsScreen(
          api: api,
          user: user,
          query: '',
          filters: const SearchFilters(myGroups: true, radiusKm: null),
        ),
      );
    }
    if (index == 3) _open(ChatListScreen(user: user, apiService: api));
    if (index == 4) _open(ProfileScreen(user: user, apiService: api));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      children: [
        FlutterMap(
          options: MapOptions(
            initialCenter:
                api.searchLocation ??
                const LatLng(
                  AppConfig.searchLatitude,
                  AppConfig.searchLongitude,
                ),
            initialZoom: 15.5,
          ),
          children: [
            TileLayer(
              urlTemplate:
                  'https://basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png',
              retinaMode: RetinaMode.isHighDensity(context),
              userAgentPackageName: 'ba.lostly.app',
            ),
            MarkerLayer(
              markers: [
                // Označeni pin se crta zadnji da bude iznad ostalih.
                for (final report in [
                  ..._reports.where((r) => r.id != _selectedId),
                  ..._reports.where((r) => r.id == _selectedId),
                ])
                  if (_shows(report.type) &&
                      report.latitude != null &&
                      report.longitude != null)
                    _marker(report),
              ],
            ),
            SimpleAttributionLayer.singleLink(text: '© OpenStreetMap, © CARTO'),
          ],
        ),
        SafeArea(child: _toolbar()),
      ],
    ),
    bottomNavigationBar: LostlyNavigation(
      apiService: api,
      selectedIndex: 1,
      onDestinationSelected: _navigate,
    ),
  );
}

class _MapSearchBar extends StatelessWidget {
  const _MapSearchBar({
    required this.controller,
    required this.onSearch,
    required this.onFilters,
  });

  final TextEditingController controller;
  final VoidCallback onSearch;
  final VoidCallback onFilters;

  Widget _surface(BuildContext context, Widget child) => Material(
    color: context.panelColor,
    elevation: 3,
    borderRadius: BorderRadius.circular(18),
    child: SizedBox(height: 56, child: child),
  );

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: _surface(
          context,
          TextField(
            controller: controller,
            textInputAction: TextInputAction.search,
            textAlignVertical: TextAlignVertical.center,
            onSubmitted: (_) => onSearch(),
            expands: true,
            maxLines: null,
            decoration: InputDecoration(
              hintText: context.tr('Traži u ovom području', 'Search this area'),
              prefixIcon: const Icon(Icons.search),
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
      ),
      const SizedBox(width: 12),
      _surface(
        context,
        SizedBox(
          width: 56,
          child: IconButton(
            tooltip: context.tr('Filteri', 'Filters'),
            onPressed: onFilters,
            icon: const Icon(Icons.tune),
          ),
        ),
      ),
    ],
  );
}

class _MapPin extends StatelessWidget {
  const _MapPin({required this.report, required this.size});

  final ItemReport report;
  final double size;

  @override
  Widget build(BuildContext context) {
    final round = Radius.circular(size / 2);
    return Center(
      child: Transform.rotate(
        angle: pi / 4,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: report.isFound ? LostlyColors.found : LostlyColors.lost,
            border: Border.all(color: Colors.white, width: 3),
            borderRadius: BorderRadius.only(
              topLeft: round,
              topRight: round,
              bottomLeft: round,
              bottomRight: const Radius.circular(4),
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x40000000),
                blurRadius: 8,
                offset: Offset(2, 2),
              ),
            ],
          ),
          child: Transform.rotate(
            angle: -pi / 4,
            child: Icon(
              categoryIcon(report.category),
              color: Colors.white,
              size: size * 0.5,
              semanticLabel: report.isFound
                  ? context.tr('Pronađeno', 'Found')
                  : context.tr('Izgubljeno', 'Lost'),
            ),
          ),
        ),
      ),
    );
  }
}
