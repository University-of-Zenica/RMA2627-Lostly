import 'package:flutter/material.dart';

import '../components/profile_surface.dart';
import '../models/lostly_settings.dart';
import '../services/lostly_api_service.dart';
import '../theme/colors.dart';
import 'welcome_screen.dart';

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
    } on LostlyApiException catch (error) {
      if (mounted) {
        setState(() => _settings = previous);
        _message(error.message);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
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
      backgroundColor: Colors.white,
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
        title: const Text('Odjaviti se?'),
        content: const Text('Morat ćete se ponovo prijaviti za nastavak.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Odustani'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Odjavi se'),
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

  void _message(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: profileCanvas,
    appBar: profileAppBar('Postavke'),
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
              child: const Text('Postavke se nisu učitale. Pokušaj ponovo.'),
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
            const _SectionLabel('Obavijesti'),
            _SettingsCard(
              children: [
                _SwitchSetting(
                  icon: Icons.join_inner,
                  title: 'Nova poklapanja',
                  value: settings.notifyMatches,
                  enabled: !_saving,
                  onChanged: (value) =>
                      _update(settings.copyWith(notifyMatches: value)),
                ),
                _SwitchSetting(
                  icon: Icons.chat_bubble_outline,
                  title: 'Poruke',
                  value: settings.notifyMessages,
                  enabled: !_saving,
                  onChanged: (value) =>
                      _update(settings.copyWith(notifyMessages: value)),
                ),
                _SwitchSetting(
                  icon: Icons.assignment_turned_in_outlined,
                  title: 'Status zahtjeva',
                  value: settings.notifyRequestStatus,
                  enabled: !_saving,
                  onChanged: (value) =>
                      _update(settings.copyWith(notifyRequestStatus: value)),
                ),
                _SwitchSetting(
                  icon: Icons.near_me_outlined,
                  title: 'Novi predmeti u blizini',
                  subtitle: 'Najviše jednom dnevno',
                  value: settings.notifyNearbyItems,
                  enabled: !_saving,
                  onChanged: (value) =>
                      _update(settings.copyWith(notifyNearbyItems: value)),
                ),
              ],
            ),
            const SizedBox(height: 22),
            const _SectionLabel('Privatnost i prikaz'),
            _SettingsCard(
              children: [
                _SettingsLink(
                  icon: Icons.location_on_outlined,
                  title: 'Lokacija',
                  subtitle: settings.locationMode == 'while_using'
                      ? 'Dok koristim aplikaciju'
                      : 'Nikad',
                  onTap: _saving
                      ? null
                      : () => _choose<String>(
                          settings: settings,
                          title: 'Korištenje lokacije',
                          current: settings.locationMode,
                          options: const [
                            ('while_using', 'Dok koristim aplikaciju', ''),
                            ('never', 'Nikad', ''),
                          ],
                          update: (value, mode) =>
                              value.copyWith(locationMode: mode),
                        ),
                ),
                _SettingsLink(
                  icon: Icons.brightness_6_outlined,
                  title: 'Tema',
                  subtitle: switch (settings.themeMode) {
                    'light' => 'Svijetla',
                    'dark' => 'Tamna',
                    _ => 'Kao na sistemu',
                  },
                  onTap: _saving
                      ? null
                      : () => _choose<String>(
                          settings: settings,
                          title: 'Tema',
                          current: settings.themeMode,
                          options: const [
                            ('system', 'Kao na sistemu', ''),
                            ('light', 'Svijetla', ''),
                            ('dark', 'Tamna', ''),
                          ],
                          update: (value, mode) =>
                              value.copyWith(themeMode: mode),
                        ),
                ),
                _SettingsLink(
                  icon: Icons.language,
                  title: 'Jezik',
                  subtitle: settings.language == 'bs' ? 'Bosanski' : 'English',
                  onTap: _saving
                      ? null
                      : () => _choose<String>(
                          settings: settings,
                          title: 'Jezik',
                          current: settings.language,
                          options: const [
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
            const _SectionLabel('Račun'),
            _SettingsCard(
              children: [
                ListTile(
                  leading: const Icon(Icons.logout, color: Color(0xFF555B61)),
                  title: const Text('Odjavi se'),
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
                  leading: const Icon(
                    Icons.delete_outline,
                    color: Color(0xFFA82A13),
                  ),
                  title: const Text(
                    'Obriši račun',
                    style: TextStyle(color: Color(0xFFA82A13)),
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
    title: const Text('Obrisati račun?'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Račun će biti trajno uklonjen i aktivne prijave će se zatvoriti.',
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _password,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Trenutna lozinka'),
          onChanged: (_) => setState(() {}),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Odustani'),
      ),
      FilledButton(
        onPressed: _password.text.isEmpty
            ? null
            : () => Navigator.pop(context, _password.text),
        child: const Text('Obriši račun'),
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
      style: const TextStyle(
        color: profileMuted,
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
      data: const ListTileThemeData(
        minTileHeight: 56,
        contentPadding: EdgeInsets.symmetric(horizontal: 16),
        horizontalTitleGap: 14,
        titleTextStyle: TextStyle(
          fontFamily: 'Barlow',
          fontSize: 16,
          color: LostlyColors.graphite,
        ),
        subtitleTextStyle: TextStyle(
          fontFamily: 'Barlow',
          fontSize: 13,
          color: LostlyColors.mutedText,
        ),
      ),
      child: Column(
        children: [
          for (var index = 0; index < children.length; index++) ...[
            children[index],
            if (index < children.length - 1)
              const Divider(height: 1, indent: 16, color: profileDivider),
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
    leading: Icon(icon, color: const Color(0xFF555B61), size: 25),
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
    leading: Icon(icon, color: const Color(0xFF555B61), size: 25),
    title: Text(title),
    subtitle: Text(subtitle),
    trailing: const Icon(Icons.chevron_right, color: Color(0xFF555B61)),
    onTap: onTap,
  );
}
