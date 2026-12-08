import 'package:flutter/material.dart';

/// Colours with meaning in a trading UI.
class MarketColors {
  static const up = Color(0xFF22C55E);
  static const down = Color(0xFFEF4444);
  static const flat = Color(0xFF94A3B8);
  static const background = Color(0xFF0B1220);
  static const surface = Color(0xFF121A2B);
  static const surfaceHigh = Color(0xFF1A2438);
  static const divider = Color(0xFF223049);
  static const muted = Color(0xFF8A97AD);
  static const accent = Color(0xFF3B82F6);

  static Color forSign(int sign) => sign > 0 ? up : (sign < 0 ? down : flat);
}

/// Tabular figures keep digits the same width, so ticking numbers don't jiggle.
const List<FontFeature> kTabular = [FontFeature.tabularFigures()];

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: MarketColors.accent,
    brightness: Brightness.dark,
    surface: MarketColors.surface,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: MarketColors.background,
    dividerColor: MarketColors.divider,
    appBarTheme: const AppBarTheme(
      backgroundColor: MarketColors.background,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: MarketColors.surface,
      indicatorColor: Color(0x333B82F6),
    ),
    cardTheme: CardTheme(
      color: MarketColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: MarketColors.surfaceHigh,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
    ),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: MarketColors.surface),
  );
}
