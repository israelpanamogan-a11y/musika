import 'package:flutter/material.dart';

/// Musika brand tokens — taken from `old files/static/css/style.css`.
class MusikaColors {
  static const bg = Color(0xFF0C0E0D);
  static const bgSoft = Color(0xFF111413);
  static const panel = Color(0xFF161A18);
  static const card = Color(0xFF191E1B);
  static const border = Color(0xFF272C29);
  static const borderSoft = Color(0xFF202522);
  static const green = Color(0xFF35D97E);
  static const greenStrong = Color(0xFF27C96E);
  static const greenInk = Color(0xFF06281A);
  static const mint = Color(0xFFE9F5EE);
  static const text = Color(0xFFF2F5F3);
  static const muted = Color(0xFF9BA5A0);
  static const muted2 = Color(0xFF6F7A75);
  static const red = Color(0xFFE5484D);
  static const amber = Color(0xFFF5A524);
  static const blue = Color(0xFF4F83F1);
}

ThemeData musikaTheme() {
  final scheme = ColorScheme.dark(
    primary: MusikaColors.green,
    secondary: MusikaColors.greenStrong,
    surface: MusikaColors.card,
    error: MusikaColors.red,
    onPrimary: MusikaColors.greenInk,
    onSurface: MusikaColors.text,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: MusikaColors.bg,
    fontFamily: 'Inter',
    textTheme: const TextTheme(
      headlineLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: MusikaColors.text, letterSpacing: -0.02),
      headlineMedium: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: MusikaColors.text),
      titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: MusikaColors.text),
      titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: MusikaColors.text),
      bodyLarge: TextStyle(fontSize: 15, color: MusikaColors.text),
      bodyMedium: TextStyle(fontSize: 14, color: MusikaColors.muted),
      labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: MusikaColors.bg,
      foregroundColor: MusikaColors.text,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: const CardThemeData(
      color: MusikaColors.card,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16)), side: BorderSide(color: MusikaColors.border)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: MusikaColors.bgSoft,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: MusikaColors.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: MusikaColors.border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: MusikaColors.green)),
      labelStyle: const TextStyle(color: MusikaColors.muted),
      hintStyle: const TextStyle(color: MusikaColors.muted2),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: MusikaColors.green,
        foregroundColor: MusikaColors.greenInk,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: MusikaColors.text,
        side: const BorderSide(color: MusikaColors.border),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: MusikaColors.green),
    ),
    chipTheme: const ChipThemeData(
      backgroundColor: MusikaColors.panel,
      selectedColor: MusikaColors.green,
      side: BorderSide(color: MusikaColors.border),
    ),
  );
}
