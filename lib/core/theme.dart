import 'package:flutter/material.dart';

class AppTheme {
  static const Color primaryColor = Color(0xFF1583A8); // Teal-Blue
  static const Color secondaryColor = Color(0xFFE0F2FE); // Light Pastel Blue
  static const Color alertColor = Color(0xFFC2410C); // Warm Orange-Red/Alert
  static const Color backgroundColor = Color(0xFFFAF6F0); // Warm Cream
  static const Color textColor = Color(0xFF2C1E1B); // Soft Charcoal-Brown

  // Pastel Card Backgrounds
  static const Color healthCardBg = Color(0xFFD7EAFB);
  static const Color checkupCardBg = Color(0xFFFDE2E4);
  static const Color medicationCardBg = Color(0xFFE2F0D9);

  static ThemeData get lightTheme {
    return ThemeData(
      primaryColor: primaryColor,
      scaffoldBackgroundColor: backgroundColor,
      appBarTheme: const AppBarTheme(
        backgroundColor: backgroundColor,
        foregroundColor: textColor,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: textColor),
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: textColor,
        ),
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: textColor),
        bodyLarge: TextStyle(fontSize: 20, color: textColor),
        bodyMedium: TextStyle(fontSize: 18, color: textColor),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24), // Pill-shaped buttons
          ),
          elevation: 0,
        ),
      ),
      colorScheme: ColorScheme.fromSwatch().copyWith(
        primary: primaryColor,
        secondary: secondaryColor,
        error: alertColor,
        surface: backgroundColor,
      ),
    );
  }
}
