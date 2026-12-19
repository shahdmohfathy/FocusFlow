import 'package:flutter/material.dart';

/// One selectable color theme. Every palette works in light and dark mode.
class AppPalette {
  final String id, name;
  final Color bg; // light-mode background
  final Color soft; // light accent
  final Color mid; // medium accent
  final Color deep; // dark accent / dark-mode cards
  final Color ink; // darkest, dark-mode background
  final Color tint; // pale tint
  const AppPalette({
    required this.id,
    required this.name,
    required this.bg,
    required this.soft,
    required this.mid,
    required this.deep,
    required this.ink,
    required this.tint,
  });
}

class AppTheme {
  // Original (Ocean) palette colors, kept for existing references
  static const moonlight = Color(0xFFF0ECDD);
  static const frostBlue = Color(0xFF8BA3C5);
  static const steel = Color(0xFF495B7D);
  static const storm = Color(0xFF23354D);
  static const oxford = Color(0xFF02122F);
  static const frostTint = Color(0xFFC5D2E3);

  static const ocean = AppPalette(
      id: 'ocean',
      name: 'Ocean',
      bg: moonlight,
      soft: frostBlue,
      mid: steel,
      deep: storm,
      ink: oxford,
      tint: frostTint);
  static const forest = AppPalette(
      id: 'forest',
      name: 'Forest',
      bg: Color(0xFFEEF3E8),
      soft: Color(0xFF9DBB93),
      mid: Color(0xFF4F6F52),
      deep: Color(0xFF2A4030),
      ink: Color(0xFF0F1F14),
      tint: Color(0xFFCBDDC4));
  static const sunset = AppPalette(
      id: 'sunset',
      name: 'Sunset',
      bg: Color(0xFFFCF0E6),
      soft: Color(0xFFF0A878),
      mid: Color(0xFFB85C38),
      deep: Color(0xFF6E2F1E),
      ink: Color(0xFF2A0E08),
      tint: Color(0xFFF6CDB0));
  static const berry = AppPalette(
      id: 'berry',
      name: 'Berry',
      bg: Color(0xFFF5ECF6),
      soft: Color(0xFFC69BD0),
      mid: Color(0xFF7A4A8C),
      deep: Color(0xFF4A2760),
      ink: Color(0xFF1D0B2B),
      tint: Color(0xFFE3CBEA));

  static const palettes = [ocean, forest, sunset, berry];

  static ThemeData get light => build(ocean, Brightness.light);
  static ThemeData get dark => build(ocean, Brightness.dark);

  static ThemeData build(AppPalette p, Brightness b) {
    final isDark = b == Brightness.dark;
    final cardColor = isDark ? p.deep : Colors.white;

    final scheme = ColorScheme.fromSeed(seedColor: p.deep, brightness: b).copyWith(
      surface: isDark ? p.ink : p.bg,
      onSurface: isDark ? p.bg : p.ink,
      primary: isDark ? p.soft : p.deep,
      onPrimary: isDark ? p.ink : Colors.white,
      primaryContainer: isDark ? p.mid : p.soft,
      onPrimaryContainer: isDark ? p.bg : p.ink,
      secondary: p.mid,
      onSecondary: Colors.white,
      secondaryContainer: isDark ? p.mid : p.soft,
      onSecondaryContainer: isDark ? p.bg : p.ink,
      tertiary: isDark ? p.bg : p.mid,
      onTertiary: isDark ? p.ink : Colors.white,
      tertiaryContainer: isDark ? p.deep : p.tint,
      onTertiaryContainer: isDark ? p.bg : p.ink,
      outlineVariant: isDark ? p.mid : p.soft,
    );
    final base = ThemeData(colorScheme: scheme, useMaterial3: true);

    return base.copyWith(
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
            fontSize: 20, fontWeight: FontWeight.w800, color: scheme.onSurface),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: isDark ? p.mid : p.soft),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: isDark ? p.bg : p.mid,
        foregroundColor: isDark ? p.ink : Colors.white,
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        side: BorderSide(color: isDark ? p.mid : p.soft),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: isDark ? p.mid : p.soft),
        ),
      ),
    );
  }
}
