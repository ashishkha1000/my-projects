import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AppColors {
  static const primary = Color(0xFF0B8A7A); // teal
  static const primaryDark = Color(0xFF066457);
  static const accent = Color(0xFFFF8A50);
  static const bg = Color(0xFFF4F7F8);
  static const text = Color(0xFF1B2A30);
  static const muted = Color(0xFF6B7C85);
  static const steps = Color(0xFF2E7DFF);
  static const sleep = Color(0xFF6C5CE7);
  static const water = Color(0xFF00A8E8);
  static const success = Color(0xFF2EAD5B);
  static const warning = Color(0xFFF2A007);
  static const danger = Color(0xFFE5484D);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: AppColors.primary,
    secondary: AppColors.accent,
    surface: Colors.white,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.bg,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.bg,
      foregroundColor: AppColors.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(color: AppColors.text, fontSize: 20, fontWeight: FontWeight.w700),
    ),
    cardTheme: CardTheme(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFDCE3E6))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFDCE3E6))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary, width: 1.6)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      side: const BorderSide(color: Color(0xFFDCE3E6)),
    ),
  );
}

final money = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
final fmtDate = DateFormat('d MMM yyyy');
final fmtDay = DateFormat('EEE, d MMM');
final fmtTime = DateFormat('h:mm a');
final fmtDateTime = DateFormat('d MMM yyyy, h:mm a');
final fmtNum = NumberFormat.decimalPattern('en_IN');

String fmtHours(double h) {
  final mins = (h * 60).round();
  return '${mins ~/ 60}h ${(mins % 60).toString().padLeft(2, '0')}m';
}
