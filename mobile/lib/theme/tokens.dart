import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';

/// Design tokens mirrored from the web app (frontend/src/index.css),
/// so the mobile client reads as the same product.
abstract final class AppColors {
  static const accent = Color(0xFF4F5AE8);
  static const accentPressed = Color(0xFF4049D4);
  static const accentSoft = Color(0xFFEEF0FE);
  // Accent used as text on light surfaces: darker for 4.5:1 contrast.
  static const accentInk = Color(0xFF3B45C4);

  static const page = Color(0xFFF7F8FC);
  static const card = Color(0xFFFFFFFF);
  static const subtle = Color(0xFFF4F5F9);
  static const hover = Color(0xFFF0F1F7);

  static const border = Color(0xFFEAECF2);
  static const borderStrong = Color(0xFFDCDFE9);

  static const textPrimary = Color(0xFF171A23);
  static const textSecondary = Color(0xFF5B6172);
  static const textMuted = Color(0xFF7D8396);

  static const success = Color(0xFF12B76A);
  static const successInk = Color(0xFF0B8A4F);
  static const successSoft = Color(0xFFE7F8F0);
  static const warning = Color(0xFFF5A524);
  static const warningInk = Color(0xFFB4730A);
  static const warningSoft = Color(0xFFFEF4E3);
  static const danger = Color(0xFFF04438);
  static const dangerInk = Color(0xFFC8281D);
  static const dangerSoft = Color(0xFFFDECEA);
}

abstract final class AppSpace {
  static const s4 = 4.0;
  static const s8 = 8.0;
  static const s12 = 12.0;
  static const s16 = 16.0;
  static const s20 = 20.0;
  static const s24 = 24.0;
  static const s32 = 32.0;
  static const s40 = 40.0;
  static const s48 = 48.0;
}

abstract final class AppRadius {
  static const xs = 6.0;
  static const control = 10.0;
  static const card = 16.0;
  static const panel = 20.0;
}

abstract final class AppMotion {
  static const curve = Cubic(0.22, 1, 0.36, 1);
  static const fast = Duration(milliseconds: 160);
  static const menu = Duration(milliseconds: 200);
  static const enter = Duration(milliseconds: 420);
  static const stagger = Duration(milliseconds: 50);
}

abstract final class AppShadow {
  static const card = [
    BoxShadow(color: Color(0x0A101828), blurRadius: 2, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x08101828), blurRadius: 3, offset: Offset(0, 1)),
  ];
  static const pop = [
    BoxShadow(color: Color(0x14101828), blurRadius: 24, offset: Offset(0, 8)),
  ];
}
