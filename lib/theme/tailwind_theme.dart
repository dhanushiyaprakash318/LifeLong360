import 'package:flutter/material.dart';

/// Tailwind CSS Design Tokens translated for Flutter
class Tailwind {
  // Tailwind Color Palette
  static const slate950 = Color(0xFF020617);
  static const slate900 = Color(0xFF0F172A);
  static const slate800 = Color(0xFF1E293B);
  static const slate700 = Color(0xFF334155);
  static const slate600 = Color(0xFF475569);
  static const slate400 = Color(0xFF94A3B8);
  static const slate200 = Color(0xFFE2E8F0);

  static const rose600 = Color(0xFFE11D48);
  static const rose500 = Color(0xFFF43F5E);
  static const rose950 = Color(0xFF4C0519);

  static const emerald500 = Color(0xFF10B981);
  static const emerald600 = Color(0xFF059669);
  static const emerald400 = Color(0xFF34D399);

  static const cyan500 = Color(0xFF06B6D4);
  static const cyan400 = Color(0xFF22D3EE);

  static const violet600 = Color(0xFF7C3AED);
  static const violet500 = Color(0xFF8B5CF6);

  static const amber500 = Color(0xFFF59E0B);
  static const amber400 = Color(0xFFFBBF24);

  // Gradient presets
  static const gradientBackground = LinearGradient(
    colors: [slate950, slate900],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const gradientSos = LinearGradient(
    colors: [rose600, Color(0xFF9F1239)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const gradientEmergencyCard = LinearGradient(
    colors: [violet600, Color(0xFF4C1D95)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const gradientSafe = LinearGradient(
    colors: [emerald600, Color(0xFF065F46)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Senior Adaptation Config
  static double fontSizeMultiplier(bool seniorMode) => seniorMode ? 1.35 : 1.0;
  static double touchTargetMin(bool seniorMode) => seniorMode ? 60.0 : 48.0;

  static TextStyle heading1({bool seniorMode = false, Color color = Colors.white}) =>
      TextStyle(
        fontSize: 26 * fontSizeMultiplier(seniorMode),
        fontWeight: FontWeight.w900,
        color: color,
        letterSpacing: -0.5,
      );

  static TextStyle heading2({bool seniorMode = false, Color color = Colors.white}) =>
      TextStyle(
        fontSize: 20 * fontSizeMultiplier(seniorMode),
        fontWeight: FontWeight.bold,
        color: color,
        letterSpacing: -0.3,
      );

  static TextStyle body({bool seniorMode = false, Color color = slate400}) =>
      TextStyle(
        fontSize: 14 * fontSizeMultiplier(seniorMode),
        fontWeight: seniorMode ? FontWeight.w600 : FontWeight.normal,
        color: color,
        height: 1.4,
      );

  static TextStyle badge({bool seniorMode = false, Color color = Colors.white}) =>
      TextStyle(
        fontSize: 12 * fontSizeMultiplier(seniorMode),
        fontWeight: FontWeight.w800,
        color: color,
        letterSpacing: 0.5,
      );
}
