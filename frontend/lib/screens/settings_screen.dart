import 'package:flutter/material.dart';

import '../app/language.dart';

import '../components/profile_surface.dart';
import '../models/lostly_settings.dart';
import '../services/lostly_api_service.dart';
import '../theme/colors.dart';
import 'welcome_screen.dart';
import '../app/messages.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.apiService});

  final LostlyApiService apiService;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late Future<LostlySettings> _settingsFuture = widget.apiService.getSettings();
  LostlySettings? _settings;
  bool _saving = false;
  bool _loggingOut = false;

  Future<void> _update(LostlySettings next) async {
    final previous = _settings;
    setState(() {
      _settings = next;
      _saving = true;
    });
    try {
      final saved = await widget.apiService.updateSettings(next);
      if (mounted) setState(() => _settings = saved);
      if (saved.notifyNearbyItems &&
          saved.locationMode == 'while_using' &&
          (previous?.notifyNearbyItems != true ||
              previous?.locationMode != 'while_using')) {
        await _refreshNearby();
      }
    } on LostlyApiException catch (error) {
      if (mounted) {
        setState(() => _settings = previous);
        _message(error.message);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _refreshNearby() async {
    try {
      await widget.apiService.refreshNearbyLocation(requestPermission: true);
    } on LostlyApiException catch (error) {
      if (mounted) _message(error.message);
    }
  }

  Future<void> _choose<T>({
    required String title,
    required T current,
    required List<(T, String, String)> options,
    required LostlySettings Function(LostlySettings, T) update,
    required LostlySettings settings,
  }) async {
    final selected = await showModalBottomSheet<T>(
      context: context,
      backgroundColor: context.panelColor,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            for (final (value, label, subtitle) in options)
              ListTile(
                title: Text(label),
                subtitle: subtitle.isEmpty ? null : Text(subtitle),
                trailing: value == current
                    ? const Icon(Icons.check, color: LostlyColors.found)
                    : null,
                onTap: () => Navigator.pop(context, value),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (selected != null && mounted && !_saving) {
      await _update(update(settings, selected));
    }
  }

  Future<void> _deleteAccount() async {
    final password = await showDialog<String>(
      context: context,
      builder: (_) => const _DeleteAccountDialog(),
    );
    if (password == null || !mounted) return;
    setState(() => _loggingOut = true);
    try {
      await widget.apiService.deleteAccount(password);
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil<void>(
        MaterialPageRoute<void>(builder: (_) => const WelcomeScreen()),
        (_) => false,
      );
    } on LostlyApiException catch (error) {
      if (mounted) _message(error.message);
    } finally {
      if (mounted) setState(() => _loggingOut = false);
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('Odjaviti se?', 'Sign out?')),
        content: Text(
          context.tr(
            'Morat ćete se ponovo prijaviti za nastavak.',
            'You will need to sign in again to continue.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('Odustani', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('Odjavi se', 'Sign out')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _loggingOut = true);
    try {
      await widget.apiService.logout();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil<void>(
        MaterialPageRoute<void>(builder: (_) => const WelcomeScreen()),
        (_) => false,
      );
    } on Exception catch (error) {
      if (mounted) _message('Odjava nije uspjela: $error');
    } finally {
      if (mounted) setState(() => _loggingOut = false);
    }
  }

  void _message(String message) => context.showMessage(message);

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.pageCanvas,
    appBar: profileAppBar(context.tr('Postavke', 'Settings')),
    body: FutureBuilder<LostlySettings>(
      future: _settingsFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: TextButton(
              onPressed: () => setState(() {
                _settings = null;
                _settingsFuture = widget.apiService.getSettings();
              }),
              child: Text(
                context.tr(
                  'Postavke se nisu učitale. Pokušaj ponovo.',
                  'Could not load settings. Try again.',
                ),
              ),
            ),
          );
        }
        final settings = _settings ?? snapshot.data;
        if (settings == null) {
          return const Center(child: CircularProgressIndicator());
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            _SectionLabel(context.tr('Obavijesti', 'Notifications')),
            _SettingsCard(
              children: [
                _SwitchSetting(
                  icon: Icons.join_inner,
                  title: context.tr('Nova poklapanja', 'New matches'),
                  value: settings.notifyMatches,
                  enabled: !_saving,
                  onChanged: (value) =>
                      _update(settings.copyWith(notifyMatches: value)),
                ),
                _SwitchSetting(
                  icon: Icons.chat_bubble_outline,
                  title: context.tr('Poruke', 'Messages'),
                  value: settings.notifyMessages,
                  enabled: !_saving,
                  onChanged: (value) =>
                      _update(settings.copyWith(notifyMessages: value)),
                ),
                _SwitchSetting(
                  icon: Icons.assignment_turned_in_outlined,
                  title: context.tr(
                    'Zahtjevi za preuzimanje',
                    'Pickup requests',
                  ),
                  value: settings.notifyRequestStatus,
                  enabled: !_saving,
                  onChanged: (value) =>
                      _update(settings.copyWith(notifyRequestStatus: value)),
                ),
                _SwitchSetting(
                  icon: Icons.near_me_outlined,
                  title: context.tr(
                    'Novi predmeti u blizini',
                    'New items nearby',
                  ),
                  subtitle: context.tr(
                    'Najviše jednom dnevno',
                    'At most once a day',
                  ),
                  value: settings.notifyNearbyItems,
                  enabled: !_saving && settings.locationMode == 'while_using',
                  onChanged: (value) =>
                      _update(settings.copyWith(notifyNearbyItems: value)),
                ),
              ],
            ),
            const SizedBox(height: 22),
            _SectionLabel(
              context.tr('Privatnost i prikaz', 'Privacy and display'),
            ),
            _SettingsCard(
              children: [
                _SettingsLink(
                  icon: Icons.location_on_outlined,
                  title: context.tr('Lokacija', 'Location'),
                  subtitle: settings.locationMode == 'while_using'
                      ? context.tr(
                          'Dok koristim aplikaciju',
                          'While using the app',
                        )
                      : context.tr('Nikad', 'Never'),
                  onTap: _saving
                      ? null
                      : () => _choose<String>(
                          settings: settings,
                          title: context.tr(
                            'Korištenje lokacije',
                            'Location access',
                          ),
                          current: settings.locationMode,
                          options: [
                            (
                              'while_using',
                              context.tr(
                                'Dok koristim aplikaciju',
                                'While using the app',
                              ),
                              '',
                            ),
                            ('never', context.tr('Nikad', 'Never'), ''),
                          ],
                          update: (value, mode) => value.copyWith(
                            locationMode: mode,
                            notifyNearbyItems: mode == 'never' ? false : null,
                          ),
                        ),
                ),
                _SettingsLink(
                  icon: Icons.brightness_6_outlined,
                  title: context.tr('Tema', 'Theme'),
                  subtitle: switch (settings.themeMode) {
                    'light' => context.tr('Svijetla', 'Light'),
                    'dark' => context.tr('Tamna', 'Dark'),
                    _ => context.tr('Kao na sistemu', 'System default'),
                  },
                  onTap: _saving
                      ? null
                      : () => _choose<String>(
                          settings: settings,
                          title: context.tr('Tema', 'Theme'),
                          current: settings.themeMode,
                          options: [
                            (
                              'system',
                              context.tr('Kao na sistemu', 'System default'),
                              '',
                            ),
                            ('light', context.tr('Svijetla', 'Light'), ''),
                            ('dark', context.tr('Tamna', 'Dark'), ''),
                          ],
                          update: (value, mode) =>
                              value.copyWith(themeMode: mode),
                        ),
                ),
                _SettingsLink(
                  icon: Icons.language,
                  title: context.tr('Jezik', 'Language'),
                  subtitle: settings.language == 'bs' ? 'Bosanski' : 'English',
                  onTap: _saving
                      ? null
                      : () => _choose<String>(
                          settings: settings,
                          title: context.tr('Jezik', 'Language'),
                          current: settings.language,
                          options: [
                            ('bs', 'Bosanski', ''),
                            ('en', 'English', ''),
                          ],
                          update: (value, language) =>
                              value.copyWith(language: language),
                        ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            _SectionLabel(context.tr('Račun', 'Account')),
            _SettingsCard(
              children: [
                ListTile(
                  leading: Icon(Icons.logout, color: context.panelMuted),
                  title: Text(context.tr('Odjavi se', 'Sign out')),
                  trailing: _loggingOut
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : null,
                  onTap: _loggingOut ? null : _logout,
                ),
                ListTile(
                  leading: Icon(
                    Icons.delete_outline,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  title: Text(
                    context.tr('Obriši račun', 'Delete account'),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  onTap: _loggingOut ? null : _deleteAccount,
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Center(
              child: Text(
                'Lostly 1.0.0',
                style: TextStyle(color: LostlyColors.mutedText, fontSize: 14),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(context.tr('Obrisati račun?', 'Delete account?')),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          context.tr(
            'Račun će biti trajno uklonjen i aktivne prijave će se zatvoriti.',
            'Your account will be removed and your active reports will close.',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _password,
          obscureText: true,
          decoration: InputDecoration(
            labelText: context.tr('Trenutna lozinka', 'Current password'),
          ),
          onChanged: (_) => setState(() {}),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.tr('Odustani', 'Cancel')),
      ),
      FilledButton(
        onPressed: _password.text.isEmpty
            ? null
            : () => Navigator.pop(context, _password.text),
        child: Text(context.tr('Obriši račun', 'Delete account')),
      ),
    ],
  );
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      title,
      style: TextStyle(
        color: context.panelMuted,
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ProfileSurface(
    child: ListTileTheme(
      data: ListTileThemeData(
        minTileHeight: 56,
        contentPadding: EdgeInsets.symmetric(horizontal: 16),
        horizontalTitleGap: 14,
        titleTextStyle: TextStyle(
          fontFamily: 'Barlow',
          fontSize: 16,
          color: context.panelText,
        ),
        subtitleTextStyle: TextStyle(
          fontFamily: 'Barlow',
          fontSize: 13,
          color: context.panelMuted,
        ),
      ),
      child: Column(
        children: [
          for (var index = 0; index < children.length; index++) ...[
            children[index],
            if (index < children.length - 1)
              Divider(height: 1, indent: 16, color: context.panelOutline),
          ],
        ],
      ),
    ),
  );
}

class _SwitchSetting extends StatelessWidget {
  const _SwitchSetting({
    required this.icon,
    required this.title,
    required this.value,
    required this.enabled,
    required this.onChanged,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon, color: context.panelMuted, size: 25),
    title: Text(title),
    subtitle: subtitle == null ? null : Text(subtitle!),
    trailing: Switch(
      value: value,
      onChanged: enabled ? onChanged : null,
      activeTrackColor: LostlyColors.graphite,
      activeThumbColor: LostlyColors.signal,
      inactiveThumbColor: const Color(0xFF91989E),
      inactiveTrackColor: const Color(0xFFE2E5E7),
    ),
  );
}

class _SettingsLink extends StatelessWidget {
  const _SettingsLink({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon, color: context.panelMuted, size: 25),
    title: Text(title),
    subtitle: Text(subtitle),
    trailing: Icon(Icons.chevron_right, color: context.panelMuted),
    onTap: onTap,
  );
}
