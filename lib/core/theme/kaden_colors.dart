import 'package:material_ui/material_ui.dart';

/// Kaden color tokens aligned to Strava's design system
/// (design-md/fitness/strava/DESIGN.md — color palette & roles).
///
/// Strava Orange (#FC4C02) is the only chromatic accent; the rest is a
/// careful gradient from white through warm/cool grays to true text black.
/// Dark mode uses a coal black canvas (#0F0F0F) instead of pure black.
class KadenColors {
  KadenColors._();

  // Strava Orange — the only accent.
  static const Color primaryOrange = Color(0xFFFC4C02);
  static const Color orangePressed = Color(0xFFD44002);
  static const Color orangeHalo = Color(0x4DFC5200); // rgba(252,76,2,0.3)

  // Secondary accents kept for existing call sites; mapped to Strava's
  // pressed orange / warm surface tokens.
  static const Color secondaryCoral = orangePressed;
  static const Color orangeSoftDark = Color(0xFF1A1A1A);
  static const Color orangeSoftLight = Color(0xFFF5F4F2);

  // Dark Mode (coal black canvas).
  static const Color darkScaffold = Color(0xFF0F0F0F);
  static const Color darkSurface = Color(0xFF1A1A1A);
  static const Color darkSurfaceElevated = Color(0xFF262626);
  static const Color darkNavPill = Color(0xFF1A1A1A);
  static const Color darkBorder = Color(0xFF2A2A2A);
  static const Color darkButtonBorder = Color(0xFF2A2A2A);
  static const Color darkTextPrimary = Color(0xFFF2F2F2);
  static const Color darkTextSecondary = Color(0xFFA0A0A0);

  // Light Mode.
  static const Color lightScaffold = Color(0xFFFFFFFF);
  static const Color lightSurface = Color(0xFFF5F4F2);
  static const Color lightSurfaceElevated = Color(0xFFF0F0F0);
  static const Color lightBorder = Color(0xFFE5E5E5);
  static const Color lightTextPrimary = Color(0xFF0E0E0E);
  static const Color lightTextSecondary = Color(0xFF666666);

  // Shared muted label & semantic tokens (Strava semantic set).
  static const Color mutedSlate = Color(0xFF666666);
  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);
  static const Color locationBlue = Color(0xFF0060D0);
  static const Color paceBlue = Color(0xFF3B82F6);
  static const Color workoutBlue = Color(0xFF3B82F6);
  static const Color workoutLightBlue = Color(0xFF9A9A9A);
  static const Color routeGuide = Color(0xFF06B6D4);
  static const Color recapPurple = Color(0xFF8B5CF6);
}

/// Active theme-resolved color palette for Kaden widgets.
@immutable
class KadenPalette {
  final bool isDark;
  final Color scaffold;
  final Color surface;
  final Color surfaceElevated;
  final Color navPill;
  final Color border;
  final Color buttonBorder;
  final Color textPrimary;
  final Color textSecondary;
  final Color accent;
  final Color accentSecondary;
  final Color accentSoft;

  const KadenPalette({
    required this.isDark,
    required this.scaffold,
    required this.surface,
    required this.surfaceElevated,
    required this.navPill,
    required this.border,
    required this.buttonBorder,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
    required this.accentSecondary,
    required this.accentSoft,
  });

  static const KadenPalette dark = KadenPalette(
    isDark: true,
    scaffold: KadenColors.darkScaffold,
    surface: KadenColors.darkSurface,
    surfaceElevated: KadenColors.darkSurfaceElevated,
    navPill: KadenColors.darkNavPill,
    border: KadenColors.darkBorder,
    buttonBorder: KadenColors.darkButtonBorder,
    textPrimary: KadenColors.darkTextPrimary,
    textSecondary: KadenColors.darkTextSecondary,
    accent: KadenColors.primaryOrange,
    accentSecondary: KadenColors.secondaryCoral,
    accentSoft: KadenColors.orangeSoftDark,
  );

  static const KadenPalette light = KadenPalette(
    isDark: false,
    scaffold: KadenColors.lightScaffold,
    surface: KadenColors.lightSurface,
    surfaceElevated: KadenColors.lightSurfaceElevated,
    navPill: KadenColors.lightSurfaceElevated,
    border: KadenColors.lightBorder,
    buttonBorder: KadenColors.lightBorder,
    textPrimary: KadenColors.lightTextPrimary,
    textSecondary: KadenColors.lightTextSecondary,
    accent: KadenColors.primaryOrange,
    accentSecondary: KadenColors.secondaryCoral,
    accentSoft: KadenColors.orangeSoftLight,
  );

  static KadenPalette of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}
