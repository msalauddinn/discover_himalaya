import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// Typography definitions for Discover Himalaya: Misty Highlands theme.
/// Primary font: Plus Jakarta Sans
class AppTypography {
  const AppTypography._();

  static const String fontFamily = 'Plus Jakarta Sans';

  // ==========================================
  // CUSTOM GAME / DISPLAY STYLES
  // ==========================================

  /// Hero headings: 32px, ExtraBold 800
  static TextStyle get heroHeading => GoogleFonts.plusJakartaSans(
        fontSize: 32,
        fontWeight: FontWeight.w800,
        color: AppColors.fogWhite,
        letterSpacing: -0.5,
        height: 1.25,
      );

  /// Screen titles: 26px, Bold 700
  static TextStyle get screenTitle => GoogleFonts.plusJakartaSans(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        color: AppColors.fogWhite,
        letterSpacing: -0.3,
        height: 1.3,
      );

  /// Section headings: 20px, SemiBold 600
  static TextStyle get sectionHeading => GoogleFonts.plusJakartaSans(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: AppColors.fogWhite,
        height: 1.35,
      );

  /// Card titles: 16px, SemiBold 600
  static TextStyle get cardTitle => GoogleFonts.plusJakartaSans(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: AppColors.fogWhite,
        height: 1.4,
      );

  /// Body text: 14px, Regular 400
  static TextStyle get bodyText => GoogleFonts.plusJakartaSans(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: AppColors.cloudGrey,
        height: 1.5,
      );

  /// Supporting text: 12px, Regular 400
  static TextStyle get supportingText => GoogleFonts.plusJakartaSans(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: AppColors.mistySage,
        height: 1.4,
      );

  /// Small labels: 11px, Bold 700
  static TextStyle get smallLabel => GoogleFonts.plusJakartaSans(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: AppColors.mistySage,
        letterSpacing: 0.5,
      );

  /// Timer: 32px, ExtraBold 800
  static TextStyle get timer => GoogleFonts.plusJakartaSans(
        fontSize: 32,
        fontWeight: FontWeight.w800,
        color: AppColors.goldenSun,
        letterSpacing: 0.5,
      );

  /// XP rewards: 36px, ExtraBold 800
  static TextStyle get xpReward => GoogleFonts.plusJakartaSans(
        fontSize: 36,
        fontWeight: FontWeight.w800,
        color: AppColors.goldenSun,
        letterSpacing: -0.5,
      );

  /// Button text: 14px, Bold 700
  static TextStyle get buttonText => GoogleFonts.plusJakartaSans(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: AppColors.fogWhite,
        letterSpacing: 0.2,
      );

  // ==========================================
  // MATERIAL 3 TEXT THEME
  // ==========================================

  /// Builds a complete Material 3 TextTheme utilizing Plus Jakarta Sans
  /// mapped to the design system scale.
  static TextTheme createTextTheme() {
    return TextTheme(
      // 32px, ExtraBold 800 (Hero Headings / Timers)
      displayLarge: heroHeading,
      displayMedium: timer,
      displaySmall: xpReward,

      // Screen & section headlines
      headlineLarge: heroHeading,
      headlineMedium: screenTitle,
      headlineSmall: GoogleFonts.plusJakartaSans(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: AppColors.fogWhite,
      ),

      // Titles
      titleLarge: sectionHeading,
      titleMedium: cardTitle,
      titleSmall: GoogleFonts.plusJakartaSans(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppColors.mistySage,
      ),

      // Body text
      bodyLarge: GoogleFonts.plusJakartaSans(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        color: AppColors.cloudGrey,
      ),
      bodyMedium: bodyText,
      bodySmall: supportingText,

      // Labels & Buttons
      labelLarge: buttonText,
      labelMedium: GoogleFonts.plusJakartaSans(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: AppColors.mistySage,
      ),
      labelSmall: smallLabel,
    );
  }
}
