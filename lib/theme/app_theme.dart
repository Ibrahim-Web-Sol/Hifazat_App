import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  // Primary (Neon Pink for buttons and toggles)
  static const Color primary = Color(0xFFFF2A7A);
  static const Color primaryForeground = Color(0xFFFFFFFF);

  // Backgrounds (Monochromatic Light Pink Theme)
  static const Color background = Color(0xFFFFF0F5); // Bohut halka barfaabi pink
  static const Color cardBackground = Color(0xFFFFE4E1); // Cards ke liye thora sa gehra pink
  static const Color inputBackground = Color(0xFFFFF5F8); // Text fields ke liye
  static const Color switchBackground = Color(0xFFFFB6C1); // Inactive switch ka color

  // Text Colors (High Contrast for Readability)
  static const Color foreground = Color(0xFF6B0036); // Gehra Maroon/Pink (Headings ke liye)
  static const Color mutedForeground = Color(0xFFC2185B); // Darmiyana Pink (Subtitles ke liye)

  // Semantics
  static const Color success = Color(0xFF10B981);
  static const Color successForeground = Color(0xFFFFFFFF);
  static const Color destructive = Color(0xFFE8593C);
  static const Color destructiveForeground = Color(0xFFFFFFFF);

  // Borders & Effects
  static Color border = const Color(0xFFFF2A7A).withOpacity(0.15);
  static const Color focusRing = Color(0xFFFF2A7A);

  // Gradients / Charts (Ye colors missing thay, inhein wapas daal diya hai)
  static const Color chart1 = Color(0xFFFF2A7A);
  static const Color chart2 = Color(0xFFF472B6);
  static const Color chart3 = Color(0xFFFB7185);
  static const Color chart4 = Color(0xFFFBBF24); 
  static const Color chart5 = Color(0xFFA78BFA);
}

class AppSpacing {
  static const double half = 2.0;
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double base = 16.0;
  static const double lg = 20.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;
  static const double xxxl = 48.0;
}

class AppRadius {
  static const double sm = 10.0;
  static const double md = 12.0; 
  static const double lg = 14.0;
  static const double xl = 18.0;
  static const double xxl = 24.0; // Modern gol edges
  static const double xxxl = 32.0; 
  static const double full = 9999.0;
}

class AppTheme {
  static ThemeData get lightPinkTheme {
    // Modern Poppins Font
    final baseTextTheme = GoogleFonts.poppinsTextTheme();

    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.background,
      
      colorScheme: ColorScheme.light(
        primary: AppColors.primary,
        onPrimary: AppColors.primaryForeground,
        surface: AppColors.cardBackground,
        onSurface: AppColors.foreground,
        onSurfaceVariant: AppColors.mutedForeground,
        error: AppColors.destructive,
        onError: AppColors.destructiveForeground,
        outline: AppColors.border,
      ),

      // TYPOGRAPHY (Poppins font apply kiya gaya hai)
      textTheme: baseTextTheme.copyWith(
        displayLarge: GoogleFonts.poppins(fontSize: 72, fontWeight: FontWeight.w700, color: AppColors.foreground),
        displayMedium: GoogleFonts.poppins(fontSize: 48, fontWeight: FontWeight.w700, color: AppColors.foreground),
        displaySmall: GoogleFonts.poppins(fontSize: 30, fontWeight: FontWeight.w700, color: AppColors.foreground),
        headlineLarge: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.foreground),
        headlineMedium: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w600, color: AppColors.foreground),
        headlineSmall: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.foreground),
        titleLarge: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.foreground),
        bodyLarge: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w400, color: AppColors.foreground),
        bodyMedium: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w400, color: AppColors.foreground),
        labelLarge: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.primaryForeground),
        labelSmall: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.mutedForeground),
      ),

      // CARD STYLES (CardThemeData fix kar diya)
      cardTheme: CardThemeData(
        color: AppColors.cardBackground,
        elevation: 0, // Flat design
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xxl),
          side: BorderSide(color: Colors.white.withOpacity(0.5), width: 1.5), // Glassmorphism white border
        ),
      ),

      // BUTTON STYLES
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.primaryForeground,
          elevation: 4, 
          shadowColor: AppColors.primary.withOpacity(0.4),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.base, vertical: 16.0),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xxl)),
          textStyle: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),

      // SWITCH (TOGGLE) STYLES
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.selected)) return AppColors.primary; // ON hoga to Neon Pink
          return AppColors.switchBackground; // OFF hoga to Light Pink
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),

      // APP BAR
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppColors.foreground),
        titleTextStyle: GoogleFonts.poppins(color: AppColors.foreground, fontSize: 20, fontWeight: FontWeight.w600),
      ),
    );
  }
}