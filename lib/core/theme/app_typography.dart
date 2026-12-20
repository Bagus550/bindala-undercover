import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

abstract final class AppTypography {
  static const String _outfit = 'Outfit';
  static const String _hanken = 'Hanken Grotesk';
  static const String _geistMono = 'Geist Mono';

  static const TextStyle displayLg = TextStyle(
    fontFamily: _outfit,
    fontSize: 40,
    fontWeight: FontWeight.w600,
    height: 44 / 40,
    letterSpacing: -0.5,
    color: AppColors.onSurface,
  );

  static const TextStyle displayLgMobile = TextStyle(
    fontFamily: _outfit,
    fontSize: 32,
    fontWeight: FontWeight.w600,
    height: 36 / 32,
    letterSpacing: -0.25,
    color: AppColors.onSurface,
  );

  static const TextStyle headlineLg = TextStyle(
    fontFamily: _outfit,
    fontSize: 28,
    fontWeight: FontWeight.w600,
    height: 34 / 28,
    letterSpacing: -0.25,
    color: AppColors.onSurface,
  );

  static const TextStyle headlineMd = TextStyle(
    fontFamily: _outfit,
    fontSize: 22,
    fontWeight: FontWeight.w600,
    height: 28 / 22,
    letterSpacing: 0,
    color: AppColors.onSurface,
  );

  static const TextStyle titleMd = TextStyle(
    fontFamily: _outfit,
    fontSize: 18,
    fontWeight: FontWeight.w500,
    height: 24 / 18,
    letterSpacing: 0,
    color: AppColors.onSurface,
  );

  static const TextStyle bodyLg = TextStyle(
    fontFamily: _hanken,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 24 / 16,
    letterSpacing: 0,
    color: AppColors.onSurface,
  );

  static const TextStyle bodyMd = TextStyle(
    fontFamily: _hanken,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 20 / 14,
    letterSpacing: 0,
    color: AppColors.onSurface,
  );

  static const TextStyle labelLg = TextStyle(
    fontFamily: _hanken,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 20 / 14,
    letterSpacing: 0,
    color: AppColors.onSurface,
  );

  static const TextStyle labelSm = TextStyle(
    fontFamily: _hanken,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 16 / 12,
    letterSpacing: 0,
    color: AppColors.onSurface,
  );

  static const TextStyle monoLg = TextStyle(
    fontFamily: _geistMono,
    fontSize: 24,
    fontWeight: FontWeight.w500,
    height: 28 / 24,
    letterSpacing: 0,
    fontFeatures: [FontFeature.tabularFigures()],
    color: AppColors.onSurface,
  );

  static const TextStyle monoSm = TextStyle(
    fontFamily: _geistMono,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 16 / 12,
    letterSpacing: 0,
    fontFeatures: [FontFeature.tabularFigures()],
    color: AppColors.onSurface,
  );
}
