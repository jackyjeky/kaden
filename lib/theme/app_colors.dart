import 'package:material_ui/material_ui.dart';

class AppColors {
  // Brand — Volt Sport Green (Strava-orange contrast equivalent) & Electric Volt
  static const Color volt = Color(0xFFC8FF00);
  static const Color voltSport = Color(0xFF5CB800);
  static const Color voltSportDark = Color(0xFF9CE600);
  static const Color voltDeep = Color(0xFF4A9600);
  static const Color voltInkLight = Color(0xFF489100);
  static const Color voltMuted = Color(0xFF6FD600);
  static const Color voltSoft = Color(0xFFEBF8D6);

  // Semantic accents
  static const Color emerald = Color(0xFF22A06B);
  static const Color coral = Color(0xFFDF3E53);
  static const Color cyan = Color(0xFF0088CC);
  static const Color gold = Color(0xFFC48B00);
  static const Color amber = Color(0xFFD97706);

  // Light Mode (Default — Iconic Crisp Strava Look)
  static const Color lightScaffold = Color(0xFFF0F0F5);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightElevated = Color(0xFFF5F5F8);
  static const Color lightBorder = Color(0xFFE5E5EA);
  static const Color lightTextPrimary = Color(0xFF18181B);
  static const Color lightTextSecondary = Color(0xFF6D6D78);
  static const Color lightTextTertiary = Color(0xFF8E8E98);

  // Dark Mode (Authentic Strava Dark Mode)
  static const Color darkScaffold = Color(0xFF000000);
  static const Color darkCard = Color(0xFF19191C);
  static const Color darkElevated = Color(0xFF242428);
  static const Color darkBorder = Color(0xFF2C2C32);
  static const Color darkTextPrimary = Color(0xFFFFFFFF);
  static const Color darkTextSecondary = Color(0xFF9898A2);
  static const Color darkTextTertiary = Color(0xFF6E6E78);

  // 5 HR & Pace Zone colors
  static const List<Color> zoneColors = [
    Color(0xFF8E8E98), // Z1 Recovery
    Color(0xFF2D9CDB), // Z2 Endurance
    Color(0xFF5CB800), // Z3 Tempo
    Color(0xFFF2B705), // Z4 Threshold
    Color(0xFFE03E52), // Z5 Anaerobic
  ];

  static Color zoneColor(int zoneIndex) {
    final idx = zoneIndex.clamp(0, zoneColors.length - 1);
    return zoneColors[idx];
  }

  static Color avatarPalette(int seed) {
    const palette = [
      Color(0xFF4A9600),
      Color(0xFF0088CC),
      Color(0xFFDF3E53),
      Color(0xFFC48B00),
      Color(0xFF22A06B),
      Color(0xFF6E56CF),
      Color(0xFF0D9488),
    ];
    return palette[seed.abs() % palette.length];
  }
}

class VoltPalette {
  final bool isDark;
  final Color scaffold;
  final Color card;
  final Color elevated;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color accent;
  final Color accentText;
  final Color accentFill;
  final Color onAccentFill;
  final Color accentSoft;

  const VoltPalette({
    required this.isDark,
    required this.scaffold,
    required this.card,
    required this.elevated,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.accent,
    required this.accentText,
    required this.accentFill,
    required this.onAccentFill,
    required this.accentSoft,
  });

  static const VoltPalette light = VoltPalette(
    isDark: false,
    scaffold: AppColors.lightScaffold,
    card: AppColors.lightCard,
    elevated: AppColors.lightElevated,
    border: AppColors.lightBorder,
    textPrimary: AppColors.lightTextPrimary,
    textSecondary: AppColors.lightTextSecondary,
    textTertiary: AppColors.lightTextTertiary,
    accent: AppColors.voltSport,
    accentText: AppColors.voltSport,
    accentFill: AppColors.voltSport,
    onAccentFill: Colors.white,
    accentSoft: AppColors.voltSoft,
  );

  static const VoltPalette dark = VoltPalette(
    isDark: true,
    scaffold: AppColors.darkScaffold,
    card: AppColors.darkCard,
    elevated: AppColors.darkElevated,
    border: AppColors.darkBorder,
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    textTertiary: AppColors.darkTextTertiary,
    accent: AppColors.voltSportDark,
    accentText: AppColors.voltSportDark,
    accentFill: AppColors.voltSportDark,
    onAccentFill: Color(0xFF0D0F12),
    accentSoft: Color(0xFF233010),
  );

  static VoltPalette of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}
