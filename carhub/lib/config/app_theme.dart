import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  // Brand
  static const Color primary    = Color(0xFFFF6B35);
  static const Color primaryDark= Color(0xFFE55A20);
  static const Color secondary  = Color(0xFFFFB74D);

  // Backgrounds
  static const Color bg         = Color(0xFF0A0E1A);
  static const Color surface    = Color(0xFF141826);
  static const Color surfaceAlt = Color(0xFF1C2233);
  static const Color card       = Color(0xFF1A1F35);

  // Text
  static const Color textPrimary   = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFB0BAD0);
  static const Color textHint      = Color(0xFF6B7694);

  // Status
  static const Color success = Color(0xFF4CAF50);
  static const Color warning = Color(0xFFFFC107);
  static const Color error   = Color(0xFFEF5350);
  static const Color info    = Color(0xFF42A5F5);

  // Status badge colors
  static Color statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':   return warning;
      case 'confirmed': return info;
      case 'delivered': return Color(0xFF7E57C2);
      case 'returned':  return success;
      case 'rejected':  return error;
      case 'cancelled': return textHint;
      case 'available': return success;
      case 'booked':    return warning;
      case 'unavailable': return error;
      case 'approved':  return success;
      case 'open':      return error;
      case 'in_review': return warning;
      case 'resolved':  return success;
      default:          return textHint;
    }
  }
}

class AppTheme {
  static ThemeData get dark => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.primary,
      secondary: AppColors.secondary,
      surface: AppColors.surface,
      error: AppColors.error,
    ),
    textTheme: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
      centerTitle: true,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size(double.infinity, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surfaceAlt,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF2A3050), width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      labelStyle: const TextStyle(color: AppColors.textSecondary),
      hintStyle: const TextStyle(color: AppColors.textHint),
      prefixIconColor: AppColors.textHint,
    ),
    cardTheme: CardThemeData(
      color: AppColors.card,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: AppColors.surface,
      selectedItemColor: AppColors.primary,
      unselectedItemColor: AppColors.textHint,
      type: BottomNavigationBarType.fixed,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surfaceAlt,
      selectedColor: AppColors.primary.withOpacity(0.2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      side: BorderSide.none,
      labelStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
      secondaryLabelStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
      brightness: Brightness.dark,
      padding: EdgeInsets.zero,
    ),
  );
}
