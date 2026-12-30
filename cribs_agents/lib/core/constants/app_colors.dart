import 'package:flutter/material.dart';
import 'app_dimens.dart';

/// Centralized Cribs Agents color palette aligned with Cribs Arena / Sendalli flat surfaces.
class AppColors {
  AppColors._();

  // Brand Primary
  static const Color primary = Color(0xFF006BC2);
  static const Color primaryDark = Color(0xFF005196);
  static const Color primaryLight = Color(0xFFEBF5FF);
  static const Color primaryAccent = Color(0xFF0284C7);

  // Neutral Surfaces
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Colors.white;
  static const Color surfaceSubtle = Color(0xFFF1F5F9);
  static const Color surfaceMuted = surfaceSubtle;
  static const Color overlay = Color(0x73000000);
  static const Color clientCardTint = Color(0xFFE0F7FA);

  // Typography Hierarchy
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color textInverse = Colors.white;

  // Hairline Borders & Dividers
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderMedium = Color(0xFFCBD5E1);
  static const Color borderFocus = primary;

  static BorderSide get hairlineBorder =>
      const BorderSide(color: border, width: AppDimens.borderWidth);

  static BorderSide get mediumBorder =>
      const BorderSide(color: borderMedium, width: AppDimens.borderWidthMedium);

  // Semantic Feedback Colors
  static const Color success = Color(0xFF15803D);
  static const Color successLight = Color(0xFFDCFCE7);
  static const Color warning = Color(0xFFD97706);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerLight = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF2563EB);
  static const Color infoLight = Color(0xFFDBEAFE);

  // Soft Top Vignette Fade
  static const LinearGradient topFadeGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0x1F006BC2),
      Color(0x06006BC2),
      Colors.white,
    ],
    stops: [0.0, 0.5, 1.0],
  );
}
