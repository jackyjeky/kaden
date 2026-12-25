import 'package:material_ui/material_ui.dart';

class AppColors {
  // Brand — Electric Lime / Volt
  static const Color volt = Color(0xFFC8FF00);
  static const Color voltDeep = Color(0xFF8AD800);
  static const Color voltInkLight = Color(0xFF4D8A00);
  static const Color voltMuted = Color(0xFF6FD600);
  static const Color voltSoft = Color(0xFFD9FF4D);

  // Semantic accents
  static const Color emerald = Color(0xFF34D399);
  static const Color coral = Color(0xFFFB7185);
  static const Color cyan = Color(0xFF22D3EE);
  static const Color gold = Color(0xFFFACC15);
  static const Color amber = Color(0xFFF59E0B);

  // Dark Mode (Volt Carbon Pro — Default)
  static const Color darkScaffold = Color(0xFF0B0D10);
  static const Color darkCard = Color(0xFF14171D);
  static const Color darkElevated = Color(0xFF1C2028);
  static const Color darkBorder = Color(0xFF252A34);
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFF94A3B8);
  static const Color darkTextTertiary = Color(0xFF64748B);

  // Light Mode (Crisp Volt)
  static const Color lightScaffold = Color(0xFFF2F3F6);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightElevated = Color(0xFFF8F9FB);
  static const Color lightBorder = Color(0xFFE5E7EB);
  static const Color lightTextPrimary = Color(0xFF111318);
  static const Color lightTextSecondary = Color(0xFF5A6270);
  static const Color lightTextTertiary = Color(0xFF8B95A5);

  // 5 HR & Pace Zone colors
  static const List<Color> zoneColors = [
    Color(0xFF64748B), // Z1 Recovery
    Color(0xFF38BDF8), // Z2 Endurance
    Color(0xFFA3E635), // Z3 Tempo
    Color(0xFFFACC15), // Z4 Threshold
    Color(0xFFFB7185), // Z5 Anaerobic
  ];

  static Color zoneColor(int zoneIndex) {
    final idx = zoneIndex.clamp(0, zoneColors.length - 1);
    return zoneColors[idx];
  }

  static Color avatarPalette(int seed) {
    const palette = [
      Color(0xFF8AD800),
      Color(0xFF22D3EE),
      Color(0xFFFB7185),
      Color(0xFFFACC15),
      Color(0xFF34D399),
      Color(0xFFA78BFA),
      Color(0xFF38BDF8),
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
  });

  static const VoltPalette dark = VoltPalette(
    isDark: true,
    scaffold: AppColors.darkScaffold,
    card: AppColors.darkCard,
    elevated: AppColors.darkElevated,
    border: AppColors.darkBorder,
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    textTertiary: AppColors.darkTextTertiary,
    accent: AppColors.volt,
    accentText: AppColors.volt,
    accentFill: AppColors.volt,
    onAccentFill: AppColors.darkScaffold,
  );

  static const VoltPalette light = VoltPalette(
    isDark: false,
    scaffold: AppColors.lightScaffold,
    card: AppColors.lightCard,
    elevated: AppColors.lightElevated,
    border: AppColors.lightBorder,
    textPrimary: AppColors.lightTextPrimary,
    textSecondary: AppColors.lightTextSecondary,
    textTertiary: AppColors.lightTextTertiary,
    accent: AppColors.voltInkLight,
    accentText: AppColors.voltInkLight,
    accentFill: AppColors.volt,
    onAccentFill: AppColors.darkScaffold,
  );

  static VoltPalette of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}
