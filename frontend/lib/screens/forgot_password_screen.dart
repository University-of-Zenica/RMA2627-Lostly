import '../app/language.dart';

import 'package:flutter/material.dart';

import '../components/lostly_auth_layout.dart';
import '../components/lostly_submit_button.dart';
import '../components/lostly_text_field.dart';
import '../services/lostly_api_service.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    try {
      final message = await LostlyApiService.shared.forgotPassword(
        _emailController.text,
      );
      _showMessage(message);
    } on LostlyApiException catch (error) {
      _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return LostlyAuthLayout(
      title: 'Resetujte lozinku',
      subtitle:
          'Unesite email s kojim ste se registrovali. '
          'Poslat ćemo vam link za novu lozinku.',
      children: [
        Form(
          key: _formKey,
          child: LostlyTextField(
            label: 'Email',
            icon: Icons.mail_outline,
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            onFieldSubmitted: (_) => _submit(),
            validator: (value) => value == null || !value.contains('@')
                ? 'Unesite ispravnu email adresu.'
                : null,
          ),
        ),
        const SizedBox(height: 32),
        LostlySubmitButton(
          isSubmitting: _isSubmitting,
          onPressed: _submit,
          label: 'Pošalji link',
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const LocalizedText('Nazad na prijavu', 'Back to sign in'),
        ),
      ],
    );
  }
}
