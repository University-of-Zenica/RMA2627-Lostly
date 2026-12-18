import '../app/language.dart';
import '../components/profile_surface.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import '../services/lostly_api_service.dart';
import '../theme/colors.dart';

class ReportSuccessHomeAction extends StatelessWidget {
  const ReportSuccessHomeAction({super.key, this.foregroundColor});
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => Navigator.of(context)
        .popUntil((route) => route.settings.name == '/home' || route.isFirst),
    style: TextButton.styleFrom(
      foregroundColor: foregroundColor,
      minimumSize: const Size.fromHeight(48),
    ),
    child: const LocalizedText('Nazad na početnu', 'Back to home'),
  );
}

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
    if (mounted &&
        _unread != null &&
        ModalRoute.isCurrentOf(context) == false) {
      return;
    }
    try {
      final unread = await widget.apiService.getUnreadCount();
      if (!mounted) return;
      if (_unread != null &&
          unread > _unread! &&
          !widget.apiService.pushNotificationsActive &&
          widget.apiService.preferences.value.notifyMessages) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: LocalizedText(
              'Imate novu poruku.',
              'You have a new message.',
            ),
          ),
        );
      }
      setState(() => _unread = unread);
    } on LostlyApiException {
      // Sljedeća provjera pokušava ponovo.
    }
  }

  Widget _chatIcon(IconData icon) => Badge.count(
    isLabelVisible: (_unread ?? widget.unreadMessages) > 0,
    count: _unread ?? widget.unreadMessages,
    maxCount: 99,
    backgroundColor: LostlyColors.lost,
    child: Icon(icon),
  );

  @override
  Widget build(BuildContext context) {
    final destinations = [
      (context.tr('Početna', 'Home'), Icons.home_outlined, Icons.home),
      (context.tr('Mapa', 'Map'), Icons.map_outlined, Icons.map),
      (
        context.tr('Zajednice', 'Communities'),
        Icons.groups_outlined,
        Icons.groups,
      ),
      (
        context.tr('Poruke', 'Messages'),
        Icons.chat_bubble_outline,
        Icons.chat_bubble,
      ),
      (context.tr('Profil', 'Profile'), Icons.person_outline, Icons.person),
    ];
    return Material(
      color: context.panelColor,
      elevation: 3,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 72,
          child: Row(
            children: [
              for (final (index, (label, icon, selectedIcon))
                  in destinations.indexed)
                Expanded(
                  child: _destination(
                    context,
                    index,
                    label,
                    icon,
                    selectedIcon,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _destination(
    BuildContext context,
    int index,
    String label,
    IconData icon,
    IconData selectedIcon,
  ) {
    final selected = index == widget.selectedIndex;
    final glyph = selected ? selectedIcon : icon;
    return Semantics(
      button: true,
      selected: selected,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: InkWell(
          onTap: () => widget.onDestinationSelected(index),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  constraints: const BoxConstraints(maxWidth: 64),
                  width: double.infinity,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: ShapeDecoration(
                    shape: const StadiumBorder(),
                    color: selected
                        ? LostlyColors.signalSoft
                        : Colors.transparent,
                  ),
                  child: IconTheme(
                    data: IconThemeData(
                      color: selected
                          ? LostlyColors.graphite
                          : context.panelMuted,
                    ),
                    child: index == 3 ? _chatIcon(glyph) : Icon(glyph),
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  height: 20,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: selected
                            ? context.panelText
                            : context.panelMuted,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
