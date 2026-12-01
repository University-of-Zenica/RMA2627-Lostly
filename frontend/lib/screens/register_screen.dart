import 'package:flutter/material.dart';

import '../components/lostly_auth_layout.dart';
import '../components/lostly_link_row.dart';
import '../components/lostly_text_field.dart';
import '../theme/colors.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  bool _acceptedTerms = false;

  @override
  Widget build(BuildContext context) {
    return LostlyAuthLayout(
      title: 'Kreirajte račun',
      subtitle: 'Ljudi koji pronađu vaš predmet vidjet će samo vaše ime.',
      children: [
        const LostlyTextField(
          label: 'Ime i prezime',
          icon: Icons.badge_outlined,
          keyboardType: TextInputType.name,
        ),
        const SizedBox(height: 16),
        const LostlyTextField(
          label: 'Email',
          icon: Icons.mail_outline,
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 16),
        const LostlyTextField(
          label: 'Lozinka',
          icon: Icons.lock_outline,
          isPassword: true,
          hint: 'Najmanje 8 znakova. Broj je čini jačom.',
        ),
        const SizedBox(height: 8),
        CheckboxListTile(
          value: _acceptedTerms,
          onChanged: (value) => setState(() => _acceptedTerms = value!),
          title: const Text(
            'Prihvatam Uslove korištenja i Politiku privatnosti',
          ),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          activeColor: LostlyColors.graphite,
          checkColor: LostlyColors.signal,
        ),
        const SizedBox(height: 24),
        ElevatedButton(onPressed: () {}, child: const Text('Kreiraj račun')),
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
