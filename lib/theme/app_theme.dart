import 'package:flutter/material.dart';

class AppTheme {
  // Deep Teal - primary color signifying trust
  static const Color primaryColor = Color(0xFF006D77);
  static const Color accentColor = Color(0xFF83C5BE);
  static const Color backgroundColor = Color(0xFFF8F9FA);
  static const Color textDark = Color(0xFF2B2D42);
  static const Color textLight = Color(0xFF8D99AE);
  static const Color white = Colors.white;

  static ThemeData get lightTheme {
    return ThemeData(
      primaryColor: primaryColor,
      scaffoldBackgroundColor: backgroundColor,
      fontFamily: 'CustomAppFont',
      colorScheme: const ColorScheme.light(
        primary: primaryColor,
        secondary: accentColor,
        surface: backgroundColor,
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(fontFamily: 'CustomAppFont', color: textDark),
        displayMedium: TextStyle(fontFamily: 'CustomAppFont', color: textDark),
        displaySmall: TextStyle(fontFamily: 'CustomAppFont', color: textDark),
        headlineLarge: TextStyle(fontFamily: 'CustomAppFont', color: textDark),
        headlineMedium: TextStyle(fontFamily: 'CustomAppFont', color: textDark),
        headlineSmall: TextStyle(fontFamily: 'CustomAppFont', color: textDark),
        titleLarge: TextStyle(fontFamily: 'CustomAppFont', color: textDark, fontWeight: FontWeight.bold),
        bodyLarge: TextStyle(fontFamily: 'CustomAppFont', color: textDark),
        bodyMedium: TextStyle(fontFamily: 'CustomAppFont', color: textDark),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: primaryColor),
        titleTextStyle: TextStyle(
          color: textDark,
          fontSize: 20,
          fontWeight: FontWeight.bold,
          fontFamily: 'CustomAppFont',
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 16),
          textStyle: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            fontFamily: 'CustomAppFont',
          ),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primaryColor,
        foregroundColor: white,
      ),
    );
  }
}
