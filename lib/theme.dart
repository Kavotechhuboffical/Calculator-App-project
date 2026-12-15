import 'package:flutter/material.dart';

/// Colours taken from the reference calculator screenshot.
class CalcColors {
  CalcColors._();

  static const Color display = Color(0xFF111111);
  static const Color panel = Color(0xFF252525);
  static const Color blue = Color(0xFF2D72FF);
  static const Color digit = Color(0xFFE8E8E8);
  static const Color expression = Color(0xFFEFEFEF);
  static const Color preview = Color(0xFF8D8D8D);
  static const Color handle = Color(0xFF6A6A6A);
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
