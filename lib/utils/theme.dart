import 'package:flutter/material.dart';

class AppTheme {
  // ── Flip 7 (blue/white) palette ───────────────────────────────────────────
  static const Color f7Primary   = Color(0xFF1565C0); // strong blue
  static const Color f7Secondary = Color(0xFF00C853); // vivid green accent
  static const Color f7Bg        = Color(0xFF0D1B3E); // deep navy
  static const Color f7Card      = Color(0xFF0F2A5A); // navy card
  static const Color f7Surface   = Color(0xFF122060); // slightly lighter navy

  // ── With a Vengeance (dark fire) palette ──────────────────────────────────
  static const Color wvPrimary   = Color(0xFFCC1100); // deep red
  static const Color wvSecondary = Color(0xFFFF6600); // fire orange
  static const Color wvBg        = Color(0xFF1A0000); // near-black red
  static const Color wvCard      = Color(0xFF2A0500); // dark ember
  static const Color wvSurface   = Color(0xFF330800); // slightly lighter

  // ── Neutral / Home (pre-selection) ────────────────────────────────────────
  static const Color neutralBg   = Color(0xFF12121E);

  static ThemeData get flip7Theme => _buildTheme(
        primary:    f7Primary,
        secondary:  f7Secondary,
        background: f7Bg,
        cardColor:  f7Card,
      );

  static ThemeData get vengeanceTheme => _buildTheme(
        primary:    wvPrimary,
        secondary:  wvSecondary,
        background: wvBg,
        cardColor:  wvCard,
      );

  static ThemeData _buildTheme({
    required Color primary,
    required Color secondary,
    required Color background,
    required Color cardColor,
  }) {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.dark(
        primary: primary,
        secondary: secondary,
        surface: background,
        onPrimary: Colors.white,
        onSecondary: Colors.black,
        onSurface: Colors.white,
      ),
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 4,
        titleTextStyle: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: Colors.white,
          letterSpacing: 1.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: secondary,
          side: BorderSide(color: secondary, width: 2),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white10,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primary),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: secondary, width: 2),
        ),
        labelStyle: const TextStyle(color: Colors.white70),
        hintStyle: const TextStyle(color: Colors.white38),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: primary.withValues(alpha: 0.3),
        selectedColor: primary,
        labelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      dividerTheme: const DividerThemeData(color: Colors.white24),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 48, fontWeight: FontWeight.w900, color: Colors.white,
        ),
        displayMedium: TextStyle(
          fontSize: 36, fontWeight: FontWeight.bold, color: Colors.white,
        ),
        headlineLarge: TextStyle(
          fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white,
        ),
        headlineMedium: TextStyle(
          fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white,
        ),
        titleLarge: TextStyle(
          fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white,
        ),
        titleMedium: TextStyle(
          fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white,
        ),
        bodyLarge:  TextStyle(fontSize: 16, color: Colors.white),
        bodyMedium: TextStyle(fontSize: 14, color: Colors.white70),
        labelLarge: TextStyle(
          fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white,
        ),
      ),
    );
  }

  // ── Card number chip colors (used in round_entry_screen) ──────────────────
  static Color cardChipColor(int value, bool selected) {
    if (!selected) return Colors.white12;
    if (value == 0)   return Colors.purple;
    if (value <= 3)   return Colors.blue.shade700;
    if (value <= 6)   return Colors.green.shade700;
    if (value <= 9)   return Colors.orange.shade700;
    return Colors.red.shade700;
  }
}
