import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color jeilBlue = Color(0xFF1E3A8A);
  static const Color blue800 = Color(0xFF1E40AF);
  static const Color blue600 = Color(0xFF2563EB);
  static const Color blue100 = Color(0xFFDBEAFE);
  static const Color blue50 = Color(0xFFEFF6FF);

  static const Color jeilOrange = Color(0xFFF97316);
  static const Color orange700 = Color(0xFFC2410C);
  static const Color orange100 = Color(0xFFFFEDD5);
  static const Color orange50 = Color(0xFFFFF7ED);

  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE2E8F0);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF64748B);

  static const Color success = Color(0xFF059669);
  static const Color successBg = Color(0xFFECFDF5);
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerBg = Color(0xFFFEF2F2);

  static const Color amber800 = Color(0xFF92400E);
  static const Color amber100 = Color(0xFFFEF3C7);
}

class AppCategoryStyle {
  AppCategoryStyle._();

  static IconData icon(String category) {
    switch (category) {
      case 'Soto':
        return Icons.ramen_dining_rounded;
      case 'Minuman':
        return Icons.local_drink_rounded;
      default:
        return Icons.restaurant_rounded;
    }
  }

  static Color bgColor(String category) {
    switch (category) {
      case 'Soto':
        return AppColors.orange100;
      case 'Minuman':
        return AppColors.blue100;
      default:
        return AppColors.amber100;
    }
  }

  static Color fgColor(String category) {
    switch (category) {
      case 'Soto':
        return AppColors.orange700;
      case 'Minuman':
        return AppColors.jeilBlue;
      default:
        return AppColors.amber800;
    }
  }
}

ThemeData buildKasirJeilsTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.jeilBlue,
      primary: AppColors.jeilBlue,
      secondary: AppColors.jeilOrange,
      surface: AppColors.surface,
      error: AppColors.danger,
    ),
    scaffoldBackgroundColor: AppColors.background,
  );

  return base.copyWith(
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.jeilBlue,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardTheme(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.blue600, width: 1.8),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 11.5,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          color: selected ? AppColors.orange700 : AppColors.textSecondary,
        );
      }),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.jeilBlue,
      contentTextStyle: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 13,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
