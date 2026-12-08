import 'package:flutter/material.dart';

/// Design tokens for LevelUp's approved monochrome identity.
class AppColors {
  static const background = Color(0xFF08090B);
  static const surface = Color(0xFF111317);
  static const surfaceRaised = Color(0xFF191C21);
  static const line = Color(0xFF2A2D33);
  static const selected = Color(0xFF292B30);

  static const primary = Color(0xFFF4F1E8);
  static const primaryLight = Color(0xFFD2D4D8);
  static const primarySoft = selected;
  static const dark = primary; // Kept as a compatibility name for existing screens.
  static const muted = Color(0xFFA4A7AF);
  static const subtle = Color(0xFF858991);

  // Status and chart values remain grayscale; labels/icons carry meaning too.
  static const success = Color(0xFFD2D4D8);
  static const warning = Color(0xFFA4A7AF);
  static const danger = Color(0xFFF4F1E8);
  static const protein = Color(0xFFF4F1E8);
  static const carbs = Color(0xFFA4A7AF);
  static const fat = Color(0xFF666A73);
}

class AppTheme {
  static ThemeData get dark {
    const colorScheme = ColorScheme.dark(
      primary: AppColors.primary,
      onPrimary: AppColors.background,
      secondary: AppColors.muted,
      onSecondary: AppColors.background,
      surface: AppColors.surface,
      onSurface: AppColors.primary,
      error: AppColors.primaryLight,
      onError: AppColors.background,
    );

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.line),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      dividerColor: AppColors.line,
      fontFamily: 'Peyda',
      textTheme: const TextTheme(
        displayLarge: TextStyle(color: AppColors.primary),
        displayMedium: TextStyle(color: AppColors.primary),
        displaySmall: TextStyle(color: AppColors.primary),
        headlineLarge: TextStyle(color: AppColors.primary),
        headlineMedium: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
        headlineSmall: TextStyle(color: AppColors.primary),
        titleLarge: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
        titleMedium: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
        titleSmall: TextStyle(color: AppColors.primary),
        bodyLarge: TextStyle(color: AppColors.primary),
        bodyMedium: TextStyle(color: AppColors.primary),
        bodySmall: TextStyle(color: AppColors.muted),
        labelLarge: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600),
        labelMedium: TextStyle(color: AppColors.muted),
        labelSmall: TextStyle(color: AppColors.muted),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.primary,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: const CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
          side: BorderSide(color: AppColors.line),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        titleTextStyle: const TextStyle(
          color: AppColors.primary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: const TextStyle(color: AppColors.muted, height: 1.6),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceRaised,
        labelStyle: const TextStyle(color: AppColors.muted),
        hintStyle: const TextStyle(color: AppColors.subtle),
        enabledBorder: inputBorder,
        border: inputBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.3),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.background,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.background,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.primary),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.background,
        elevation: 0,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: AppColors.line,
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.selected,
        elevation: 0,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
    );
  }
}
