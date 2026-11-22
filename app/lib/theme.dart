import 'package:flutter/material.dart';

/// Design tokens. Calm, premium, high-contrast numbers.
class RiekiColors {
  static const seed = Color(0xFF1F5C4A); // deep forest green
  static const accent = Color(0xFFE0A030); // turmeric
  static const profit = Color(0xFF1E8E5A);
  static const loss = Color(0xFFC0392B);
}

ThemeData buildTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: RiekiColors.seed,
    brightness: brightness,
    tertiary: RiekiColors.accent,
  );
  final isDark = brightness == Brightness.dark;
  final surface = isDark ? const Color(0xFF121413) : const Color(0xFFF7F6F3);
  // No mint fills: highlights use a warm neutral "stone" with deep green text.
  final stone = isDark ? const Color(0xFF2B2E2C) : const Color(0xFFECE9E2);
  final stoneStrong = isDark ? const Color(0xFF363A37) : const Color(0xFFE2DED4);
  final ink = isDark ? const Color(0xFFCFE3D9) : const Color(0xFF1B4A3C);
  final colors = scheme.copyWith(
    surface: surface,
    primaryContainer: stone,
    onPrimaryContainer: ink,
    secondaryContainer: stoneStrong,
    onSecondaryContainer: ink,
    tertiaryContainer: isDark ? const Color(0xFF3A3222) : const Color(0xFFF5E9D3),
    onTertiaryContainer: isDark ? const Color(0xFFF2D9A6) : const Color(0xFF6B4A12),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    scaffoldBackgroundColor: surface,
    visualDensity: VisualDensity.standard,
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: isDark ? const Color(0xFF1A1C1B) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.6)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      // Help and error texts wrap instead of being cut off ("…").
      helperMaxLines: 3,
      errorMaxLines: 3,
      filled: true,
      fillColor: isDark ? const Color(0xFF1E2120) : const Color(0xFFF0EEE9),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: isDark ? const Color(0xFF0E100F) : Colors.white,
      indicatorColor: stoneStrong,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: isDark ? const Color(0xFF0E100F) : Colors.white,
      indicatorColor: stoneStrong,
    ),
    chipTheme: ChipThemeData(
      selectedColor: stoneStrong,
      side: BorderSide(color: colors.outlineVariant),
    ),
    textTheme: const TextTheme().apply(
      fontFamilyFallback: const ['Noto Sans', 'Noto Sans Devanagari', 'Noto Sans CJK JP'],
    ),
  );
}

/// Tabular figures so columns of numbers line up.
const tabular = TextStyle(fontFeatures: [FontFeature.tabularFigures()]);
