import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// One type family across the product, with a clear size and weight hierarchy.
abstract final class AppTypography {
  static TextTheme textTheme({required bool onDark}) {
    final Color primary = onDark
        ? AppColors.textPrimary
        : AppColors.textOnCream;
    final Color secondary = onDark
        ? AppColors.textSecondary
        : BandArColors.light.muted;

    final TextStyle display = GoogleFonts.plusJakartaSans(
      color: primary,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.6,
      height: 1.15,
    );
    final TextStyle body = GoogleFonts.plusJakartaSans(
      color: primary,
      fontWeight: FontWeight.w500,
      height: 1.45,
    );

    return TextTheme(
      displayLarge: display.copyWith(fontSize: displayLg),
      displayMedium: display.copyWith(fontSize: displayMd),
      displaySmall: display.copyWith(fontSize: displaySm),
      headlineLarge: display.copyWith(
        fontSize: headlineLg,
        letterSpacing: -0.4,
      ),
      headlineMedium: display.copyWith(
        fontSize: headlineMd,
        letterSpacing: -0.3,
      ),
      headlineSmall: display.copyWith(
        fontSize: headlineSm,
        letterSpacing: -0.2,
      ),
      titleLarge: body.copyWith(fontSize: titleLg, fontWeight: FontWeight.w700),
      titleMedium: body.copyWith(
        fontSize: titleMd,
        fontWeight: FontWeight.w700,
      ),
      titleSmall: body.copyWith(fontSize: titleSm, fontWeight: FontWeight.w600),
      bodyLarge: body.copyWith(fontSize: bodyLg, color: primary),
      bodyMedium: body.copyWith(fontSize: bodyMd, color: primary),
      bodySmall: body.copyWith(fontSize: bodySm, color: secondary, height: 1.4),
      labelLarge: body.copyWith(
        fontSize: labelLg,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.1,
      ),
      labelMedium: body.copyWith(
        fontSize: labelMd,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
      labelSmall: body.copyWith(
        fontSize: labelSm,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      ),
    );
  }

  static const double brand = 32;
  static const double brandCompact = 24;
  static const double brandShell = 20;
  static const double chartLabel = 12;
  static const double kpi = 32;
  static const double displayLg = 40;
  static const double displayMd = 34;
  static const double displaySm = 28;
  static const double headlineLg = 26;
  static const double headlineMd = 22;
  static const double headlineSm = 20;
  static const double titleLg = 17;
  static const double titleMd = 15;
  static const double titleSm = 14;
  static const double bodyLg = 15;
  static const double bodyMd = 14;
  static const double bodySm = 12.5;
  static const double labelLg = 14;
  static const double labelMd = 12.5;
  static const double labelSm = 11.5;

  static TextStyle brandMark({double fontSize = brand, Color? color}) {
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.8,
      height: 1,
      color: color ?? AppColors.charcoal,
    );
  }

  static TextStyle chartLabelStyle(Color color) {
    return GoogleFonts.plusJakartaSans(
      fontSize: chartLabel,
      fontWeight: FontWeight.w600,
      color: color,
    );
  }

  static TextStyle kpiStyle(Color color) {
    return GoogleFonts.plusJakartaSans(
      fontSize: kpi,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.8,
      height: 1.05,
      color: color,
    );
  }
}
