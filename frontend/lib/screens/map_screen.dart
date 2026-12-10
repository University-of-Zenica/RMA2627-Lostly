import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../config/config.dart';
import '../models/lostly_user.dart';
import '../navigation/lostly_navigation.dart';
import '../services/lostly_api_service.dart';
import 'chat_list_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

class MapScreen extends StatelessWidget {
  const MapScreen({super.key, required this.api, required this.user});

  final LostlyApiService api;
  final LostlyUser user;

  void _open(BuildContext context, Widget screen) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));

  void _navigate(BuildContext context, int index) {
    if (index == 0) Navigator.pop(context);
    if (index == 2) {
      _open(
        context,
        SearchResultsScreen(
          api: api,
          user: user,
          query: '',
          filters: const SearchFilters(myGroups: true, radiusKm: null),
        ),
      );
    }
    if (index == 3) _open(context, ChatListScreen(user: user, apiService: api));
    if (index == 4) _open(context, ProfileScreen(user: user, apiService: api));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: FlutterMap(
      options: MapOptions(
        initialCenter:
            api.searchLocation ??
            const LatLng(AppConfig.searchLatitude, AppConfig.searchLongitude),
        initialZoom: 15.5,
      ),
      children: [
        TileLayer(
          urlTemplate:
              'https://basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png',
          retinaMode: RetinaMode.isHighDensity(context),
          userAgentPackageName: 'ba.lostly.app',
        ),
        SimpleAttributionLayer.singleLink(text: '© OpenStreetMap, © CARTO'),
      ],
    ),
    bottomNavigationBar: LostlyNavigation(
      apiService: api,
      selectedIndex: 1,
      onDestinationSelected: (index) => _navigate(context, index),
    ),
  );
}
