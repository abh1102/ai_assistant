import 'package:flutter/material.dart';

class AppTheme {
  static const midnight = Color(0xFF080D1F);
  static const surface = Color(0xFF11182E);
  static const electricBlue = Color(0xFF4D8DFF);
  static const violet = Color(0xFF8B67FF);
  static const cyan = Color(0xFF67D4FF);

  static final ThemeData dark = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: midnight,
    colorScheme: const ColorScheme.dark(
      primary: electricBlue,
      secondary: violet,
      surface: surface,
      onSurface: Colors.white,
    ),
    textTheme: const TextTheme(
      headlineSmall: TextStyle(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
      ),
      titleMedium: TextStyle(fontWeight: FontWeight.w700),
      bodyLarge: TextStyle(height: 1.4),
      bodyMedium: TextStyle(height: 1.4),
    ),
  );
}
