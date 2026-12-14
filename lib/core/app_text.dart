// lib/core/theme/app_text.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppText {
  AppText._();

  static TextStyle get title => GoogleFonts.cinzel(
      fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.textDark);
  static TextStyle get subtitle => GoogleFonts.crimsonText(
      fontSize: 14, fontStyle: FontStyle.italic, color: AppColors.textMuted);
  static TextStyle get cardTitle => GoogleFonts.cinzel(
      fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textDark);
  static TextStyle get body => GoogleFonts.crimsonText(
      fontSize: 15, color: AppColors.textMuted);
  static TextStyle get bodyBold => GoogleFonts.crimsonText(
      fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textDark);
  static TextStyle get badge => GoogleFonts.crimsonText(
      fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textDark);
  static TextStyle get nav => GoogleFonts.crimsonText(
      fontSize: 13, fontWeight: FontWeight.w700);
}