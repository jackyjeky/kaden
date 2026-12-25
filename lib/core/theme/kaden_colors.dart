import 'package:material_ui/material_ui.dart';

/// Kaden design-system color tokens.
///
/// Zero heavy shadows, crisp hairline borders, Electric Orange `#FC4C02`
/// primary accent, and Warm Coral `#FF7A33` secondary highlight.
class KadenColors {
  KadenColors._();

  // Brand accents
  static const Color primaryOrange = Color(0xFFFC4C02);
  static const Color secondaryCoral = Color(0xFFFF7A33);
  static const Color orangeSoftDark = Color(0xFF2B1810);
  static const Color orangeSoftLight = Color(0xFFFFEFE8);

  // Dark Mode (Default)
  static const Color darkScaffold = Color(0xFF121214);
  static const Color darkSurface = Color(0xFF1C1C20);
  static const Color darkSurfaceElevated = Color(0xFF242429);
  static const Color darkBorder = Color(0xFF2C2C32);
  static const Color darkTextPrimary = Color(0xFFFFFFFF);

  // Light Mode
  static const Color lightScaffold = Color(0xFFF5F5F7);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFECECF0);
  static const Color lightBorder = Color(0xFFE5E5EA);
  static const Color lightTextPrimary = Color(0xFF111114);

  // Shared muted label & semantic tokens
  static const Color mutedSlate = Color(0xFF8E8E93);
  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);
  static const Color paceBlue = Color(0xFF38BDF8);
  static const Color routeGuide = Color(0xFF06B6D4);
}

/// Active theme-resolved color palette for Kaden widgets.
@immutable
class KadenPalette {
  final bool isDark;
  final Color scaffold;
  final Color surface;
  final Color surfaceElevated;
  final Color border;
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
    required this.border,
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
    border: KadenColors.darkBorder,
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
    border: KadenColors.lightBorder,
    textPrimary: KadenColors.lightTextPrimary,
    textSecondary: KadenColors.mutedSlate,
    accent: KadenColors.primaryOrange,
    accentSecondary: KadenColors.secondaryCoral,
    accentSoft: KadenColors.orangeSoftLight,
  );

  static KadenPalette of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}
