import 'package:flutter/material.dart';

import 'colors.dart';

abstract final class LostlyTheme {
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    fontFamily: 'Barlow',
    scaffoldBackgroundColor: LostlyColors.canvas,
    colorScheme: ColorScheme.fromSeed(
      seedColor: LostlyColors.signal,
      primary: LostlyColors.signal,
      secondary: LostlyColors.found,
      error: LostlyColors.lost,
      surface: LostlyColors.canvas,
      onPrimary: LostlyColors.text,
      onSurface: LostlyColors.text,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: LostlyColors.canvas,
      scrolledUnderElevation: 0,
    ),
    textTheme: const TextTheme(
      displaySmall: TextStyle(
        fontFamily: 'Barlow Condensed',
        fontSize: 44,
        height: 1,
        fontWeight: FontWeight.w800,
        color: LostlyColors.text,
      ),
      bodyMedium: TextStyle(color: LostlyColors.text),
      bodySmall: TextStyle(color: LostlyColors.mutedText),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: LostlyColors.white,
      enabledBorder: _inputBorder(LostlyColors.border),
      focusedBorder: _inputBorder(LostlyColors.graphite),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: LostlyColors.text,
        textStyle: const TextStyle(
          fontFamily: 'Barlow',
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: LostlyColors.signal,
        foregroundColor: LostlyColors.text,
        minimumSize: const Size.fromHeight(56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(
          fontFamily: 'Barlow',
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: LostlyColors.text,
        minimumSize: const Size.fromHeight(56),
        side: const BorderSide(color: LostlyColors.graphite),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(
          fontFamily: 'Barlow',
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );

  static OutlineInputBorder _inputBorder(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: color, width: 1.5),
  );
}
