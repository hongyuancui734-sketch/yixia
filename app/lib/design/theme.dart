import 'package:flutter/material.dart';

abstract final class Palette {
  static const background = Color(0xFF0C1220);
  static const surface = Color(0xFF151E30);
  static const line = Color(0xFF263248);
  static const accent = Color(0xFFA4A3FF);
  static const mint = Color(0xFF7FCDB8);
  static const muted = Color(0xFF92A0BA);
  static const ink = Color(0xFFE3E9F5);
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF7774D7),
        brightness: brightness,
      ).copyWith(
        primary: dark ? Palette.accent : const Color(0xFF5C52B8),
        surface: dark ? Palette.surface : const Color(0xFFF5F5FC),
        onSurface: dark ? Palette.ink : const Color(0xFF20283D),
        outlineVariant: dark ? Palette.line : const Color(0xFFDADDE9),
      );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: 'NotoSansSC',
    scaffoldBackgroundColor: dark
        ? Palette.background
        : const Color(0xFFFAFAFF),
    textTheme: TextTheme(
      headlineLarge: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        letterSpacing: -1,
        color: scheme.onSurface,
      ),
      headlineMedium: TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      bodyLarge: TextStyle(fontSize: 15, height: 1.6, color: scheme.onSurface),
      bodyMedium: TextStyle(fontSize: 13, height: 1.6, color: scheme.onSurface),
      bodySmall: TextStyle(
        fontSize: 11,
        height: 1.6,
        color: dark ? Palette.muted : const Color(0xFF66718C),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF10192A) : const Color(0xFFEEEEF8),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(
          fontFamily: 'NotoSansSC',
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? const Color(0xFF344460) : const Color(0xFF394669),
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, thickness: 1),
  );
}
