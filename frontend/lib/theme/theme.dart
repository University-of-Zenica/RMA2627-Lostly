import 'package:flutter/material.dart';

import 'colors.dart';

abstract final class LostlyTheme {
  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      brightness: brightness,
      seedColor: LostlyColors.signal,
      primary: LostlyColors.signal,
      onPrimary: LostlyColors.graphite,
      secondary: dark ? const Color(0xFF86D4B4) : LostlyColors.found,
      error: dark ? const Color(0xFFFFA593) : LostlyColors.lost,
      surface: dark ? const Color(0xFF17191D) : LostlyColors.canvas,
      surfaceContainer: dark ? const Color(0xFF23272E) : Colors.white,
      surfaceContainerHigh: dark
          ? const Color(0xFF2B3038)
          : const Color(0xFFE2E7EA),
      onSurface: dark ? const Color(0xFFF3F5F7) : LostlyColors.text,
      onSurfaceVariant: dark ? const Color(0xFFB7C0CB) : LostlyColors.mutedText,
      outlineVariant: dark ? const Color(0xFF444D59) : const Color(0xFFD6DDE2),
    );
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Barlow',
      scaffoldBackgroundColor: scheme.surface,
      colorScheme: scheme,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        scrolledUnderElevation: 0,
      ),
      textTheme: TextTheme(
        displaySmall: TextStyle(
          fontFamily: 'Barlow Condensed',
          fontSize: 44,
          height: 1,
          fontWeight: FontWeight.w800,
          color: scheme.onSurface,
        ),
        bodyMedium: TextStyle(color: scheme.onSurface),
        bodySmall: TextStyle(color: scheme.onSurfaceVariant),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainer,
        enabledBorder: _inputBorder(
          dark ? scheme.outlineVariant : LostlyColors.border,
        ),
        focusedBorder: _inputBorder(
          dark ? scheme.primary : LostlyColors.graphite,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.onSurface,
          textStyle: const TextStyle(
            fontFamily: 'Barlow',
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size.fromHeight(56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Barlow',
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          minimumSize: const Size.fromHeight(56),
          side: BorderSide(
            color: dark ? scheme.outlineVariant : LostlyColors.graphite,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Barlow',
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  static OutlineInputBorder _inputBorder(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: color, width: 1.5),
  );
}
