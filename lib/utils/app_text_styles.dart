import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:remainder_nst/utils/app_colors.dart';

class AppTextStyles {
  // Google Fonts Text Styles
  static TextStyle get poppins => GoogleFonts.poppins();

  // Headers
  static TextStyle get headerLarge => GoogleFonts.poppins(
    fontSize: 28,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );

  static TextStyle get headerMedium => GoogleFonts.poppins(
    fontSize: 24,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static TextStyle get headerSmall => GoogleFonts.poppins(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  // Body Text
  static TextStyle get bodyLarge => GoogleFonts.poppins(
    fontSize: 18,
    fontWeight: FontWeight.normal,
    color: AppColors.textPrimary,
  );

  static TextStyle get bodyMedium => GoogleFonts.poppins(
    fontSize: 16,
    fontWeight: FontWeight.normal,
    color: AppColors.textPrimary,
  );

  static TextStyle get bodySmall => GoogleFonts.poppins(
    fontSize: 14,
    fontWeight: FontWeight.normal,
    color: AppColors.textSecondary,
  );

  // Buttons
  static TextStyle get buttonLarge => GoogleFonts.poppins(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );

  static TextStyle get buttonMedium => GoogleFonts.poppins(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: Colors.white,
  );

  // Captions and Overlines
  static TextStyle get caption => GoogleFonts.poppins(
    fontSize: 12,
    fontWeight: FontWeight.normal,
    color: AppColors.textSecondary,
  );

  static TextStyle get overline => GoogleFonts.poppins(
    fontSize: 10,
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
    letterSpacing: 0.5,
  );

  // Special Cases
  static TextStyle get welcomeSubtitle =>
      GoogleFonts.poppins(fontSize: 16, color: AppColors.textSecondary);

  static TextStyle get drawerHeaderTitle => GoogleFonts.poppins(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );

  static TextStyle get drawerHeaderSubtitle => GoogleFonts.poppins(
    fontSize: 14,
    color: Colors.white.withValues(alpha: 0.8),
  );

  static TextStyle get statValue => GoogleFonts.poppins(
    fontSize: 24,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
  );

  static TextStyle get statLabel =>
      GoogleFonts.poppins(fontSize: 12, color: AppColors.textSecondary);

  // Project Card
  static TextStyle get projectTitle => GoogleFonts.poppins(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  static TextStyle get projectStatus =>
      GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w500);

  static TextStyle get projectMeta =>
      GoogleFonts.poppins(fontSize: 12, color: AppColors.textSecondary);
}
