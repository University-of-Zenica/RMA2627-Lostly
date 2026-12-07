import 'dart:async';

import 'package:flutter/material.dart';

import '../services/lostly_api_service.dart';
import '../theme/colors.dart';

/// Donja navigacija s brojem nepročitanih poruka.
class LostlyNavigation extends StatefulWidget {
  const LostlyNavigation({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.apiService,
    this.unreadMessages = 0,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final LostlyApiService apiService;
  final int unreadMessages;

  @override
  State<LostlyNavigation> createState() => _LostlyNavigationState();
}

class _LostlyNavigationState extends State<LostlyNavigation> {
  int? _unread;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _check();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _check());
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  Future<void> _check() async {
    // Provjerava samo ekran koji je trenutno vidljiv.
    if (mounted && _unread != null && ModalRoute.isCurrentOf(context) == false) {
      return;
    }
    try {
      final unread = await widget.apiService.getUnreadCount();
      if (!mounted) return;
      if (_unread != null && unread > _unread!) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Imate novu poruku.')));
      }
      setState(() => _unread = unread);
    } on LostlyApiException {
      // Sljedeća provjera pokušava ponovo.
    }
  }

  Widget _chatIcon(IconData icon) => Badge(
    isLabelVisible: (_unread ?? widget.unreadMessages) > 0,
    label: Text('${_unread ?? widget.unreadMessages}'),
    backgroundColor: LostlyColors.lost,
    child: Icon(icon),
  );

  @override
  Widget build(BuildContext context) => NavigationBar(
    selectedIndex: widget.selectedIndex,
    height: 72,
    backgroundColor: Colors.white,
    indicatorColor: LostlyColors.signalSoft,
    labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    onDestinationSelected: widget.onDestinationSelected,
    destinations: [
      const NavigationDestination(
        icon: Icon(Icons.home_outlined),
        selectedIcon: Icon(Icons.home),
        label: 'Početna',
      ),
      const NavigationDestination(
        icon: Icon(Icons.map_outlined),
        selectedIcon: Icon(Icons.map),
        label: 'Mapa',
      ),
      const NavigationDestination(
        icon: Icon(Icons.groups_outlined),
        selectedIcon: Icon(Icons.groups),
        label: 'Zajednice',
      ),
      NavigationDestination(
        icon: _chatIcon(Icons.chat_bubble_outline),
        selectedIcon: _chatIcon(Icons.chat_bubble),
        label: 'Poruke',
      ),
      const NavigationDestination(
        icon: Icon(Icons.person_outline, color: LostlyColors.graphite),
        selectedIcon: Icon(Icons.person, color: LostlyColors.graphite),
        label: 'Profil',
      ),
    ],
  );
}
