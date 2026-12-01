import 'package:flutter/material.dart';

import '../components/auth_layout.dart';
import '../components/lostly_text_field.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      title: 'Dobro došli nazad',
      subtitle: 'Prijavite se da vidite svoje prijave, poklapanja i poruke.',
      children: [
        const LostlyTextField(
          label: 'Email',
          icon: Icons.mail_outline,
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 18),
        const LostlyTextField(
          label: 'Lozinka',
          icon: Icons.lock_outline,
          isPassword: true,
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () {},
            child: const Text('Zaboravljena lozinka?'),
          ),
        ),
        const SizedBox(height: 32),
        ElevatedButton(onPressed: () {}, child: const Text('Prijavi se')),
      ],
    );
  }
}
