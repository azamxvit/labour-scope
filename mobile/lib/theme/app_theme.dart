import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'tokens.dart';

abstract final class AppText {
  static TextStyle get _base => GoogleFonts.inter(color: AppColors.textPrimary);
  static TextStyle get _mono => GoogleFonts.jetBrainsMono(color: AppColors.textMuted);

  static TextStyle get display =>
      _base.copyWith(fontSize: 30, height: 1.15, fontWeight: FontWeight.w600, letterSpacing: -0.4);
  static TextStyle get title =>
      _base.copyWith(fontSize: 22, height: 1.2, fontWeight: FontWeight.w600, letterSpacing: -0.2);
  static TextStyle get section => _base.copyWith(fontSize: 17, height: 1.3, fontWeight: FontWeight.w600);
  static TextStyle get body => _base.copyWith(fontSize: 15, height: 1.45);
  static TextStyle get bodyStrong => body.copyWith(fontWeight: FontWeight.w500);
  static TextStyle get secondary =>
      _base.copyWith(fontSize: 14, height: 1.45, color: AppColors.textSecondary);
  static TextStyle get label =>
      _base.copyWith(fontSize: 13, height: 1.3, fontWeight: FontWeight.w500, color: AppColors.textSecondary);
  static TextStyle get caption => _base.copyWith(fontSize: 12, height: 1.35, color: AppColors.textMuted);
  static TextStyle get mono => _mono.copyWith(fontSize: 12, height: 1.35);
  static TextStyle get figure => _base.copyWith(
        fontSize: 56,
        height: 1,
        fontWeight: FontWeight.w600,
        letterSpacing: -1.6,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}

ThemeData buildAppTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      primary: AppColors.accent,
      surface: AppColors.card,
      error: AppColors.danger,
    ),
    scaffoldBackgroundColor: AppColors.page,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      fontFamily: GoogleFonts.inter().fontFamily,
      bodyColor: AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.accent,
      selectionColor: AppColors.accentSoft,
      selectionHandleColor: AppColors.accent,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    }),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.textPrimary,
      contentTextStyle: AppText.secondary.copyWith(color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.control)),
    ),
  );
}
