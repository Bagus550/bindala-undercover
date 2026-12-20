import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  // Primary — Deep Teal (CTA utama, giliran aktif, Civilian / aman)
  static const primary = Color(0xFF005C55);
  static const onPrimary = Color(0xFFFFFFFF);
  static const primaryContainer = Color(0xFF0F766E);
  static const onPrimaryContainer = Color(0xFFA3FAEF);

  // Secondary — Rose Crimson (Undercover, eliminasi, voting berisiko)
  static const secondary = Color(0xFFBA0035);
  static const onSecondary = Color(0xFFFFFFFF);
  static const secondaryContainer = Color(0xFFE21E49);
  static const onSecondaryContainer = Color(0xFFFFFBFF);

  // Tertiary — Burnt Ochre (Mr. White / kondisi khusus)
  static const tertiary = Color(0xFF7F4025);
  static const onTertiary = Color(0xFFFFFFFF);
  static const tertiaryContainer = Color(0xFF9C573A);
  static const onTertiaryContainer = Color(0xFFFFE5DB);

  // Error
  static const error = Color(0xFFBA1A1A);
  static const onError = Color(0xFFFFFFFF);
  static const errorContainer = Color(0xFFFFDAD6);
  static const onErrorContainer = Color(0xFF93000A);

  // Paper Neutrals & Surfaces (Editorial Neo-Flat)
  static const background = Color(0xFFF7F9FB);
  static const onBackground = Color(0xFF191C1E);
  static const surface = Color(0xFFF7F9FB);
  static const surfaceContainerLowest = Color(0xFFFFFFFF);
  static const surfaceContainerLow = Color(0xFFF2F4F6);
  static const surfaceContainer = Color(0xFFECEEF0);
  static const surfaceContainerHigh = Color(0xFFE6E8EA);
  static const surfaceContainerHighest = Color(0xFFE0E3E5);
  static const onSurface = Color(0xFF191C1E);
  static const surfaceVariant = Color(0xFFD9E5E2);
  static const onSurfaceVariant = Color(0xFF3E4947);
  static const outline = Color(0xFF6E7977);
  static const outlineVariant = Color(0xFFBDC9C6);
  static const inverseSurface = Color(0xFF2D3133);
  static const inverseOnSurface = Color(0xFFEFF1F3);
}
