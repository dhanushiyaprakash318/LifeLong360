import 'package:flutter/material.dart';

/// LifeLine 360 design language.
/// Deep midnight base + teal "safe" state + coral "emergency" state.
/// Never use generic Material blue — the palette itself communicates status.
class AppColors {
  AppColors._();
  static const Color bgDeep = Color(0xFF0B0F14);
  static const Color bgSurface = Color(0xFF121821);
  static const Color bgCard = Color(0xFF1A222E);
  static const Color bgCardAlt = Color(0xFF212B38);

  static const Color safe = Color(0xFF2DD4BF);
  static const Color safeDim = Color(0xFF1F8F82);

  static const Color danger = Color(0xFFFF4D5E);
  static const Color dangerDim = Color(0xFF7A1F26);
  static const Color dangerGlow = Color(0x33FF4D5E);

  static const Color amberInfo = Color(0xFFFFB454);

  static const Color textPrimary = Color(0xFFEAF0F6);
  static const Color textSecondary = Color(0xFF8C99AB);
  static const Color textMuted = Color(0xFF5C6779);

  static const LinearGradient dangerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFB3222E), Color(0xFFFF4D5E)],
  );

  static const LinearGradient bgGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF0B0F14), Color(0xFF121821)],
  );
}

class AppRadii {
  AppRadii._();
  static const double sm = 12;
  static const double md = 20;
  static const double pill = 999;
}

class AppTheme {
  AppTheme._();
  static ThemeData get dark {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.bgDeep,
      colorScheme: base.colorScheme.copyWith(
        primary: AppColors.safe,
        secondary: AppColors.amberInfo,
        error: AppColors.danger,
        surface: AppColors.bgSurface,
      ),
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppColors.bgCard,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.md)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.safe,
          foregroundColor: AppColors.bgDeep,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.pill)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.bgCardAlt,
        contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.sm),
          borderSide: BorderSide.none,
        ),
        hintStyle: const TextStyle(color: AppColors.textMuted),
      ),
    );
  }
}
