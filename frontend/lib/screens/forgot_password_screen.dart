import 'package:flutter/material.dart';

import '../components/lostly_auth_layout.dart';
import '../components/lostly_text_field.dart';

class ForgotPasswordScreen extends StatelessWidget {
  const ForgotPasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return LostlyAuthLayout(
      title: 'Resetujte lozinku',
      subtitle:
          'Unesite email s kojim ste se registrovali. '
          'Poslat ćemo vam link za novu lozinku.',
      children: [
        const LostlyTextField(
          label: 'Email',
          icon: Icons.mail_outline,
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 32),
        ElevatedButton(onPressed: () {}, child: const Text('Pošalji link')),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Nazad na prijavu'),
        ),
      ],
    );
  }
}
