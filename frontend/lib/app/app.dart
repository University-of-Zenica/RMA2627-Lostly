import 'package:flutter/material.dart';

import '../screens/splash_screen.dart';
import '../services/lostly_api_service.dart';
import '../theme/theme.dart';

class LostlyApp extends StatelessWidget {
  const LostlyApp({super.key, this.apiService});

  final LostlyApiService? apiService;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lostly',
      debugShowCheckedModeBanner: false,
      theme: LostlyTheme.light,
      home: SplashScreen(apiService: apiService),
    );
  }
}
