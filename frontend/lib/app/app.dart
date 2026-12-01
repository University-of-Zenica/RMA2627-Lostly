import 'package:flutter/material.dart';

import '../screens/splash_screen.dart';
import '../theme/theme.dart';

class LostlyApp extends StatelessWidget {
  const LostlyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lostly',
      debugShowCheckedModeBanner: false,
      theme: LostlyTheme.light,
      home: const SplashScreen(),
    );
  }
}
