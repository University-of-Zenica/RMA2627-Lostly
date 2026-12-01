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
    textTheme: const TextTheme(
      bodyMedium: TextStyle(color: LostlyColors.text),
      bodySmall: TextStyle(color: LostlyColors.mutedText),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: LostlyColors.signal,
        foregroundColor: LostlyColors.text,
        minimumSize: const Size.fromHeight(56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: LostlyColors.text,
        minimumSize: const Size.fromHeight(56),
        side: const BorderSide(color: LostlyColors.graphite),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
  );
}
