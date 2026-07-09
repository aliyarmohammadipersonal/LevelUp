import 'package:flutter/material.dart';

/// پالت رنگی استخراج‌شده از موکاپ‌های طراحی LevelUp
class AppColors {
  static const primary = Color(0xFF3B82F6); // آبی اصلی
  static const primaryLight = Color(0xFF60A5FA); // آبی روشن
  static const primarySoft = Color(0xFFDBEAFE); // آبی خیلی روشن (بک‌گراند کارت‌ها)
  static const surface = Color(0xFFFFFFFF); // سفید
  static const background = Color(0xFFF8FAFC);
  static const dark = Color(0xFF0F172A); // پس‌زمینه تیره / متن اصلی

  // رنگ‌های وضعیت برای ماکروها و پیشرفت
  static const success = Color(0xFF22C55E);
  static const warning = Color(0xFFF59E0B);
  static const danger = Color(0xFFEF4444);
  static const protein = Color(0xFF3B82F6);
  static const carbs = Color(0xFFF59E0B);
  static const fat = Color(0xFFEC4899);
}

class AppTheme {
  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        surface: AppColors.surface,
        brightness: Brightness.light,
      ),
      fontFamily: 'Vazirmatn', // فونت فارسی پیشنهادی؛ باید در assets اضافه شود
      textTheme: const TextTheme(
        headlineMedium: TextStyle(fontWeight: FontWeight.bold, color: AppColors.dark),
        titleLarge: TextStyle(fontWeight: FontWeight.w600, color: AppColors.dark),
        bodyMedium: TextStyle(fontWeight: FontWeight.normal, color: AppColors.dark),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.dark,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.surface,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: Color(0xFF94A3B8),
        showUnselectedLabels: true,
      ),
    );
  }
}
