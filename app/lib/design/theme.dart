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

/// Shared spacing, insets and shape scale for all presentation surfaces.
abstract final class Space {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const section = 40.0;
  static const page = xl;
  static const card = lg;
  static const field = lg;
  static const cardInsets = EdgeInsets.all(card);
}

abstract final class Corners {
  static const control = 12.0;
  static const surface = 16.0;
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
        onSurfaceVariant: dark ? Palette.muted : const Color(0xFF66718C),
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
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 1.35,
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
      bodyLarge: TextStyle(fontSize: 16, height: 1.5, color: scheme.onSurface),
      bodyMedium: TextStyle(fontSize: 14, height: 1.5, color: scheme.onSurface),
      bodySmall: TextStyle(
        fontSize: 12,
        height: 1.6,
        color: dark ? Palette.muted : const Color(0xFF66718C),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF10192A) : const Color(0xFFEEEEF8),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: Space.lg,
        vertical: Space.lg,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Corners.control),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Corners.control),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Corners.control),
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Corners.control),
        borderSide: BorderSide(color: scheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Corners.control),
        borderSide: BorderSide(color: scheme.error, width: 2),
      ),
    ),
    listTileTheme: ListTileThemeData(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: Space.card,
        vertical: Space.sm,
      ),
      minVerticalPadding: Space.md,
      horizontalTitleGap: Space.lg,
      iconColor: scheme.onSurfaceVariant,
      titleTextStyle: TextStyle(
        fontFamily: 'NotoSansSC',
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      subtitleTextStyle: TextStyle(
        fontFamily: 'NotoSansSC',
        fontSize: 12,
        height: 1.5,
        color: scheme.onSurfaceVariant,
      ),
    ),
    expansionTileTheme: ExpansionTileThemeData(
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: Space.lg),
      shape: const Border(),
      collapsedShape: const Border(),
      textColor: scheme.onSurface,
      collapsedTextColor: scheme.onSurface,
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Corners.control),
        ),
        textStyle: const TextStyle(
          fontFamily: 'NotoSansSC',
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Corners.control),
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? const Color(0xFF344460) : const Color(0xFF394669),
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, thickness: 1),
  );
}
