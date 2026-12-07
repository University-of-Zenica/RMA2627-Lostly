import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../models/lostly_settings.dart';
import '../screens/splash_screen.dart';
import '../services/lostly_api_service.dart';
import '../theme/theme.dart';
import 'language.dart';

class LostlyApp extends StatefulWidget {
  const LostlyApp({super.key, this.apiService});

  final LostlyApiService? apiService;

  @override
  State<LostlyApp> createState() => _LostlyAppState();
}

class _LostlyAppState extends State<LostlyApp> {
  LostlyApiService get _api => widget.apiService ?? LostlyApiService.shared;

  @override
  void initState() {
    super.initState();
    _api.signedIn.addListener(_loadSettings);
    _loadSettings();
  }

  @override
  void didUpdateWidget(LostlyApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previous = oldWidget.apiService ?? LostlyApiService.shared;
    if (previous != _api) {
      previous.signedIn.removeListener(_loadSettings);
      _api.signedIn.addListener(_loadSettings);
      _loadSettings();
    }
  }

  @override
  void dispose() {
    _api.signedIn.removeListener(_loadSettings);
    super.dispose();
  }

  Future<void> _loadSettings() async {
    if (!_api.signedIn.value) return;
    try {
      await _api.getSettings();
    } on LostlyApiException {
      // Settings can be retried from the Settings screen.
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<LostlySettings>(
    valueListenable: _api.preferences,
    builder: (context, settings, _) => MaterialApp(
      title: 'Lostly',
      debugShowCheckedModeBanner: false,
      theme: LostlyTheme.light,
      darkTheme: LostlyTheme.dark,
      themeMode: switch (settings.themeMode) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      },
      locale: Locale(settings.language),
      supportedLocales: const [Locale('bs'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) =>
          LostlyLanguageScope(language: settings.language, child: child!),
      home: SplashScreen(apiService: _api),
    ),
  );
}
