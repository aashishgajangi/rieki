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
  final surface = isDark ? const Color(0xFF111614) : const Color(0xFFF6F7F5);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme.copyWith(surface: surface),
    scaffoldBackgroundColor: surface,
    visualDensity: VisualDensity.standard,
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: isDark ? const Color(0xFF1A211E) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      filled: true,
      fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: isDark ? const Color(0xFF0C110F) : Colors.white,
      indicatorColor: scheme.primaryContainer,
    ),
    textTheme: const TextTheme().apply(
      fontFamilyFallback: const ['Noto Sans', 'Noto Sans Devanagari', 'Noto Sans CJK JP'],
    ),
  );
}

/// Tabular figures so columns of numbers line up.
const tabular = TextStyle(fontFeatures: [FontFeature.tabularFigures()]);
