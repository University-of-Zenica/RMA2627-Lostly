import 'package:flutter/material.dart';

import '../app/language.dart';
import '../components/profile_surface.dart';
import '../models/lostly_user.dart';
import '../services/lostly_api_service.dart';
import '../theme/colors.dart';
import 'admin_moderation_screen.dart';
import 'admin_security_screen.dart';
import 'admin_users_screen.dart';
import 'home_screen.dart';
import 'incident_receipt.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key, required this.user, required this.api});

  final LostlyUser user;
  final LostlyApiService api;

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  int _selected = 0;
  int _moderationCount = 0;
  int _incidentCount = 0;

  @override
  void initState() {
    super.initState();
    _refreshCounts();
  }

  Future<void> _refreshCounts() async {
    try {
      final results = await Future.wait([
        widget.api.adminRequest('GET', '/admin/moderation'),
        widget.api.adminRequest('GET', '/admin/incidents'),
      ]);
      if (!mounted) return;
      setState(() {
        _moderationCount = (results[0]['reports'] as List)
            .where((r) => r['status'] == 'OPEN')
            .length;
        _incidentCount = (results[1]['incidents'] as List)
            .where((r) => !incidentResolved(r as Map<String, dynamic>))
            .length;
      });
    } on LostlyApiException {
      // Each queue exposes its own retry action.
    }
  }

  void _select(int index) {
    if (index == 3) {
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute<void>(
            settings: const RouteSettings(name: '/home'),
            builder: (_) =>
                HomeScreen(user: widget.user, apiService: widget.api),
          ),
        );
      }
      return;
    }
    setState(() => _selected = index);
    _refreshCounts();
  }

  @override
  Widget build(BuildContext context) {
    final titles = [
      context.tr('Moderacija', 'Moderation'),
      context.tr('Sigurnost', 'Security'),
      context.tr('Korisnici', 'Users'),
    ];
    final screens = [
      AdminModerationScreen(api: widget.api, onChanged: _refreshCounts),
      AdminSecurityScreen(api: widget.api, onChanged: _refreshCounts),
      AdminUsersScreen(api: widget.api, onChanged: _refreshCounts),
    ];
    return Scaffold(
      backgroundColor: context.pageCanvas,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
              child: Row(
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        titles[_selected],
                        style: Theme.of(context).textTheme.displaySmall,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (_selected != 2)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: const ShapeDecoration(
                        color: LostlyColors.graphite,
                        shape: StadiumBorder(),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.admin_panel_settings_outlined,
                            color: LostlyColors.signal,
                            size: 18,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            context.tr('Administrator', 'Administrator'),
                            style: const TextStyle(
                              color: LostlyColors.signal,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Expanded(child: screens[_selected]),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: context.panelColor,
        indicatorColor: LostlyColors.signalSoft,
        selectedIndex: _selected,
        onDestinationSelected: _select,
        destinations: [
          NavigationDestination(
            icon: _badge(Icons.flag_outlined, _moderationCount),
            selectedIcon: _badge(Icons.flag, _moderationCount, selected: true),
            label: titles[0],
          ),
          NavigationDestination(
            icon: _badge(Icons.shield_outlined, _incidentCount),
            selectedIcon: _badge(Icons.shield, _incidentCount, selected: true),
            label: titles[1],
          ),
          NavigationDestination(
            icon: const Icon(Icons.people_outline),
            selectedIcon: const Icon(
              Icons.people,
              color: LostlyColors.graphite,
            ),
            label: titles[2],
          ),
          NavigationDestination(
            icon: const Icon(Icons.swap_horiz),
            label: context.tr('Korisnički prikaz', 'User view'),
          ),
        ],
      ),
    );
  }

  Widget _badge(IconData icon, int count, {bool selected = false}) =>
      Badge.count(
        count: count,
        isLabelVisible: count > 0,
        backgroundColor: LostlyColors.lost,
        child: Icon(icon, color: selected ? LostlyColors.graphite : null),
      );
}
