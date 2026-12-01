import 'package:flutter/material.dart';

import '../components/lostly_auth_layout.dart';
import '../components/lostly_link_row.dart';
import '../components/lostly_text_field.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return LostlyAuthLayout(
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
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
            ),
            child: const Text('Zaboravljena lozinka?'),
          ),
        ),
        const SizedBox(height: 32),
        ElevatedButton(onPressed: () {}, child: const Text('Prijavi se')),
        const SizedBox(height: 12),
        LostlyLinkRow(
          question: 'Novi ste na Lostlyju?',
          linkText: 'Kreirajte račun',
          onPressed: () => Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const RegisterScreen()),
          ),
        ),
      ],
    );
  }
}
