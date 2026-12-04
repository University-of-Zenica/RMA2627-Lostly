import 'package:flutter/material.dart';

import '../theme/colors.dart';

class LostlyNavigation extends StatelessWidget {
  const LostlyNavigation({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) => NavigationBar(
    selectedIndex: selectedIndex,
    height: 88,
    indicatorColor: const Color(0xFFFFE49B),
    labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    onDestinationSelected: onDestinationSelected,
    destinations: const [
      NavigationDestination(
        icon: Icon(Icons.home_outlined),
        selectedIcon: Icon(Icons.home),
        label: 'Početna',
      ),
      NavigationDestination(
        icon: Icon(Icons.map_outlined),
        selectedIcon: Icon(Icons.map),
        label: 'Mapa',
      ),
      NavigationDestination(
        icon: Icon(Icons.groups_outlined),
        selectedIcon: Icon(Icons.groups),
        label: 'Zajednice',
      ),
      NavigationDestination(
        icon: Icon(Icons.chat_bubble_outline),
        selectedIcon: Icon(Icons.chat_bubble),
        label: 'Poruke',
      ),
      NavigationDestination(
        icon: Icon(Icons.person_outline, color: LostlyColors.graphite),
        selectedIcon: Icon(Icons.person, color: LostlyColors.graphite),
        label: 'Profil',
      ),
    ],
  );
}
