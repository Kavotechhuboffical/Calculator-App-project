import 'package:flutter/material.dart';

/// Kavo Tech Hub colours. No gradients.
class CalcColors {
  CalcColors._();

  static const Color gold = Color(0xFFB8842E);

  static const Color display = Color(0xFF0D2D42);
  static const Color panel = Color(0xFF0A2334);
  static const Color blue = Color(0xFF1BB3A6);
  static const Color digit = Color(0xFFF4F1EA);
  static const Color expression = Color(0xFFF4F1EA);
  static const Color preview = Color(0xFF8FA6B5);
  static const Color handle = Color(0xFF4A6577);
  static const Color error = Color(0xFFFF7A7A);
}

ThemeData buildTheme() {
  return ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
    scaffoldBackgroundColor: CalcColors.display,
    colorScheme: const ColorScheme.dark(
      primary: CalcColors.blue,
      surface: CalcColors.panel,
    ),
  );
}
