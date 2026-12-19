import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  // Base surfaces
  static const Color bg = Color(0xFF000000); // Pure black
  static const Color surface = Color(0xFF0F0F0F); // Very dark gray
  static const Color surfaceElevated = Color(0xFF1A1A1A);
  static const Color overlay = Color(0xB7000000); 

  // Accents (Monochrome)
  static const Color accentLight = Color(0xFFFFFFFF);
  static const Color accentDark = Color(0xFF333333);
  static const Color errorRed = Color(0xFFE5484D);
  static const Color ember = Color(0xFFFF5722); // Kept only for destructive actions, but minimally used

  // Pillar tags (All monochrome now)
  static const Color mental = textPrimary;
  static const Color spiritual = textPrimary;
  static const Color physical = textPrimary;
  static const Color work = textPrimary;

  // Recovery layer (Blended)
  static const Color recoveryRed = errorRed;

  // Text
  static const Color textPrimary = Color(0xFFEDEDED); 
  static const Color textMuted = Color(0xFF8B8B8B);
  static const Color textDisabled = Color(0xFF4A4A4A);

  // Gradients (Monochrome)
  static const LinearGradient monochromeGradient = LinearGradient(
    colors: [accentLight, textMuted],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient surfaceGradient3D = LinearGradient(
    colors: [Color(0xFF151515), Color(0xFF0A0A0A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Legacy variables for backward compatibility temporarily
  static const Color calmOrange = accentLight;
  static const Color calmRed = accentLight;
  static const Color calmYellow = accentLight;
  static const Color neonBlue = accentLight;
  static const Color neonCyan = accentLight;
  static const Color neonPurple = accentLight;
  static const Color neonSoftGlow = accentLight;
}

class AppRadius {
  static const double hero = 24.0;      // Soft, modern hero corners
  static const double card = 18.0;      // Clean rounded cards
  static const double button = 14.0;    // Ergonomic rounded buttons
  static const double pill = 100.0;     // Full capsule/pill
}

class AppTypography {
  // High-end minimalist font setup
  static TextStyle displayBlack({double size = 48, Color color = AppColors.textPrimary}) {
    return GoogleFonts.interTight(
      fontSize: size,
      fontWeight: FontWeight.w900,
      color: color,
      height: 1.1,
      letterSpacing: -1.0,
    );
  }

  static TextStyle displayBold({double size = 32, Color color = AppColors.textPrimary}) {
    return GoogleFonts.interTight(
      fontSize: size,
      fontWeight: FontWeight.w700,
      color: color,
      height: 1.15,
      letterSpacing: -0.5,
    );
  }

  static TextStyle body({double size = 15, FontWeight weight = FontWeight.w400, Color color = AppColors.textPrimary}) {
    return GoogleFonts.inter(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: 1.5,
    );
  }

  static TextStyle title({double size = 18, FontWeight weight = FontWeight.w600, Color color = AppColors.textPrimary}) {
    return GoogleFonts.inter(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: 1.3,
      letterSpacing: -0.2,
    );
  }

  static TextStyle mono({double size = 14, FontWeight weight = FontWeight.w500, Color color = AppColors.textPrimary}) {
    return GoogleFonts.jetBrainsMono(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: 1.3,
      letterSpacing: 0.5,
    );
  }
}

class AppTheme {
  static ThemeData getThemeData(Color accentColor) {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.bg,
      primaryColor: accentColor,
      colorScheme: ColorScheme.dark(
        primary: accentColor,
        secondary: accentColor.withValues(alpha: 0.8),
        surface: AppColors.surface,
        onSurface: AppColors.textPrimary,
        error: AppColors.errorRed,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
          textStyle: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.black),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.button)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.hero)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceElevated,
        contentTextStyle: TextStyle(color: Colors.white, fontSize: 14),
        actionTextColor: AppColors.accentLight,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
      ),
    );
  }

  static ThemeData get darkTheme => getThemeData(AppColors.accentLight);

  static BoxDecoration get cardDecoration3D {
    return BoxDecoration(
      gradient: AppColors.surfaceGradient3D,
      borderRadius: BorderRadius.circular(AppRadius.card),
      border: Border.all(color: Colors.white.withValues(alpha: 0.05), width: 1.0),
      // Removed heavy drop shadows per anti-slop guidelines
    );
  }

  static BoxDecoration innerGlowDecoration({
    Color glowColor = AppColors.accentLight,
    double borderRadius = AppRadius.card,
    Color bgColor = AppColors.surface,
    double borderWidth = 1.0,
  }) {
    return BoxDecoration(
      color: bgColor,
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(
        color: glowColor.withValues(alpha: 0.15),
        width: borderWidth,
      ),
      // Minimal inner/outer glow, mostly flat
    );
  }

  static Color getPrimaryColor(String? moodTheme) {
    // Completely monochrome overriding mood colors for now
    return AppColors.accentLight;
  }
}
