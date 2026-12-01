import 'package:flutter/material.dart';

import '../components/lostly_auth_layout.dart';
import '../components/lostly_link_row.dart';
import '../components/lostly_text_field.dart';
import '../services/lostly_api_service.dart';
import '../theme/colors.dart';
import 'home_screen.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, this.apiService});

  final LostlyApiService? apiService;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  late final LostlyApiService _api;
  bool _acceptedTerms = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _api = widget.apiService ?? LostlyApiService.shared;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_acceptedTerms) {
      _showError('Za nastavak prihvatite uslove korištenja.');
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    try {
      final user = await _api.register(
        name: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => HomeScreen(user: user, apiService: _api),
        ),
        (_) => false,
      );
    } on LostlyApiException catch (error) {
      if (mounted) _showError(error.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return LostlyAuthLayout(
      title: 'Kreirajte račun',
      subtitle: 'Ljudi koji pronađu vaš predmet vidjet će samo vaše ime.',
      children: [
        Form(
          key: _formKey,
          child: Column(
            children: [
              LostlyTextField(
                label: 'Ime i prezime',
                icon: Icons.badge_outlined,
                controller: _nameController,
                keyboardType: TextInputType.name,
                textInputAction: TextInputAction.next,
                validator: (value) => value == null || value.trim().length < 2
                    ? 'Unesite ime i prezime.'
                    : null,
              ),
              const SizedBox(height: 16),
              LostlyTextField(
                label: 'Email',
                icon: Icons.mail_outline,
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                validator: (value) =>
                    value == null ||
                        !value.contains('@') ||
                        !value.contains('.')
                    ? 'Unesite ispravnu email adresu.'
                    : null,
              ),
              const SizedBox(height: 16),
              LostlyTextField(
                label: 'Lozinka',
                icon: Icons.lock_outline,
                controller: _passwordController,
                isPassword: true,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                hint: 'Najmanje 8 znakova.',
                validator: (value) => value == null || value.length < 8
                    ? 'Lozinka mora imati najmanje 8 znakova.'
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        CheckboxListTile(
          value: _acceptedTerms,
          onChanged: (value) => setState(() => _acceptedTerms = value ?? false),
          title: const Text(
            'Prihvatam Uslove korištenja i Politiku privatnosti',
          ),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          activeColor: LostlyColors.graphite,
          checkColor: LostlyColors.signal,
        ),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: _isSubmitting ? null : _submit,
          child: _isSubmitting
              ? const SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Kreiraj račun'),
        ),
        const SizedBox(height: 12),
        LostlyLinkRow(
          question: 'Već imate račun?',
          linkText: 'Prijavite se',
          onPressed: () => Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const LoginScreen()),
          ),
        ),
      ],
    );
  }
}
