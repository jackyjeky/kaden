import 'package:material_ui/material_ui.dart';

/// Kaden OLED-first modern design-system color tokens.
class KadenColors {
  KadenColors._();

  // Brand accents
  static const Color primaryOrange = Color(0xFFFC4C02);
  static const Color secondaryCoral = Color(0xFFFF7A33);
  static const Color orangeSoftDark = Color(0xFF2B1810);
  static const Color orangeSoftLight = Color(0xFFFFEFE8);

  // Dark Mode (Default — Pure OLED Black).
  // Surface tokens follow BitChord's dark scheme (Theme.kt): pure black
  // background, #0D0D0F surface, #1C1C1E surface variant, #2C2C2E outline.
  static const Color darkScaffold = Color(0xFF000000);
  static const Color darkSurface = Color(0xFF0D0D0F);
  static const Color darkSurfaceElevated = Color(0xFF1C1C1E);
  static const Color darkNavPill = Color(0xFF1C1C1E);
  static const Color darkBorder = Color(0xFF2C2C2E);
  static const Color darkButtonBorder = Color(0xFF3A3A3E);
  static const Color darkTextPrimary = Color(0xFFFFFFFF);

  // Light Mode — BitChord's light scheme in Theme.kt (white background,
  // #F7F7F9 surface, #F2F2F7 surface variant, #E5E5EA outline).
  static const Color lightScaffold = Color(0xFFFFFFFF);
  static const Color lightSurface = Color(0xFFF7F7F9);
  static const Color lightSurfaceElevated = Color(0xFFF2F2F7);
  static const Color lightBorder = Color(0xFFE5E5EA);
  static const Color lightTextPrimary = Color(0xFF111114);
  static const Color lightTextSecondary = Color(0xFF6E6E73);

  // Shared muted label & semantic tokens
  static const Color mutedSlate = Color(0xFF8E8E93);
  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);
  static const Color locationBlue = Color(0xFF0A84FF);
  static const Color paceBlue = Color(0xFF38BDF8);
  static const Color workoutBlue = Color(0xFF3B82F6);
  static const Color workoutLightBlue = Color(0xFF60A5FA);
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
    textSecondary: KadenColors.mutedSlate,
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
