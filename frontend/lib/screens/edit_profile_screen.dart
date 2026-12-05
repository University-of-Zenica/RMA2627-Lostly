import 'package:flutter/material.dart';

import '../models/lostly_user.dart';
import '../services/lostly_api_service.dart';
import '../theme/colors.dart';
import 'change_password_screen.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({
    super.key,
    required this.user,
    required this.apiService,
  });

  final LostlyUser user;
  final LostlyApiService apiService;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final _nameController = TextEditingController(text: widget.user.name);
  late final _phoneController = TextEditingController(
    text: widget.user.phone ?? '',
  );
  late String? _city = widget.user.city;
  bool _saving = false;

  static const _cities = [
    'Sarajevo',
    'Banja Luka',
    'Bihać',
    'Mostar',
    'Tuzla',
    'Zenica',
    'Travnik',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.length < 2 || name.length > 100) {
      _showMessage('Ime mora imati 2 do 100 znakova.');
      return;
    }

    setState(() => _saving = true);
    try {
      final user = await widget.apiService.updateProfile(
        name: name,
        phone: _phoneController.text.trim().isEmpty
            ? null
            : _phoneController.text.trim(),
        city: _city,
      );
      if (mounted) Navigator.of(context).pop(user);
    } on LostlyApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: LostlyColors.canvas,
    appBar: AppBar(
      leading: const BackButton(),
      title: const Text(
        'Uredi profil',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                CircleAvatar(
                  radius: 48,
                  backgroundColor: const Color(0xFFEAD8B5),
                  child: Text(
                    _initials(widget.user.name),
                    style: const TextStyle(
                      color: Color(0xFF684A12),
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Positioned(
                  right: -8,
                  bottom: -4,
                  child: CircleAvatar(
                    radius: 25,
                    backgroundColor: LostlyColors.graphite,
                    child: IconButton(
                      tooltip: 'Promijeni fotografiju',
                      onPressed: () => _showMessage(
                        'Promjena fotografije profila trenutno nije dostupna.',
                      ),
                      icon: const Icon(
                        Icons.camera_alt_outlined,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          _FieldLabel('Ime i prezime'),
          TextField(
            controller: _nameController,
            maxLength: 100,
            decoration: const InputDecoration(counterText: ''),
          ),
          const SizedBox(height: 4),
          const Text(
            'Drugi vide samo vaše ime.',
            style: TextStyle(color: LostlyColors.mutedText, fontSize: 14),
          ),
          const SizedBox(height: 20),
          const _FieldLabel('Email'),
          TextFormField(
            readOnly: true,
            initialValue: widget.user.email,
            decoration: const InputDecoration(
              filled: true,
              fillColor: Color(0xFFF4F5F6),
            ),
          ),
          const SizedBox(height: 20),
          const _FieldLabel('Telefon (opcionalno)'),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            maxLength: 30,
            decoration: const InputDecoration(
              hintText: '+387 61 234 567',
              counterText: '',
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Prikazuje se samo osobi čiji zahtjev prihvatite.',
            style: TextStyle(color: LostlyColors.mutedText, fontSize: 14),
          ),
          const SizedBox(height: 20),
          const _FieldLabel('Grad'),
          DropdownButtonFormField<String>(
            initialValue: _cities.contains(_city) ? _city : null,
            decoration: const InputDecoration(hintText: 'Odaberite grad'),
            items: [
              for (final city in _cities)
                DropdownMenuItem(value: city, child: Text(city)),
              if (_city != null && !_cities.contains(_city))
                DropdownMenuItem(value: _city, child: Text(_city!)),
            ],
            onChanged: (city) => setState(() => _city = city),
          ),
          const SizedBox(height: 24),
          _ProfileAction(
            icon: Icons.key_outlined,
            label: 'Promijeni lozinku',
            onTap: () async {
              final changed = await Navigator.of(context).push<bool>(
                MaterialPageRoute<bool>(
                  builder: (_) =>
                      ChangePasswordScreen(apiService: widget.apiService),
                ),
              );
              if (changed == true && mounted) {
                _showMessage('Lozinka je promijenjena.');
              }
            },
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 58,
            child: FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: LostlyColors.signal,
                foregroundColor: LostlyColors.graphite,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text(
                      'Sačuvaj promjene',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      label,
      style: const TextStyle(
        color: Color(0xFF555B61),
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class _ProfileAction extends StatelessWidget {
  const _ProfileAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(20),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF555B61)),
            const SizedBox(width: 18),
            Expanded(child: Text(label, style: const TextStyle(fontSize: 17))),
            const Icon(Icons.chevron_right, color: Color(0xFF555B61)),
          ],
        ),
      ),
    ),
  );
}

String _initials(String name) => name
    .trim()
    .split(RegExp(r'\s+'))
    .take(2)
    .map((word) => word.isEmpty ? '' : word[0])
    .join()
    .toUpperCase();
