import 'package:material_ui/material_ui.dart';
import 'kaden_colors.dart';

/// Kaden typography system enforcing tabular numerals for all metrics.
class KadenTypography {
  KadenTypography._();

  static const List<FontFeature> tabularFeatures = [
    FontFeature.tabularFigures(),
  ];

  /// Enforces fixed-width tabular numerals so live counters never shift.
  static TextStyle tabular(TextStyle base) {
    return base.copyWith(fontFeatures: tabularFeatures);
  }

  static TextStyle heroStat(Color color) => tabular(
        TextStyle(
          fontSize: 48,
          height: 1.05,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.4,
          color: color,
        ),
      );

  static TextStyle largeStat(Color color) => tabular(
        TextStyle(
          fontSize: 30,
          height: 1.1,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.8,
          color: color,
        ),
      );

  // BitChord sets every weight one cut lighter than asked (its measured
  // Apple Music correction): titles that ask for Bold draw Semibold.
  // Applied here to Kaden's title/stat styles the same way.
  static TextStyle cardStat(Color color) => tabular(
        TextStyle(
          fontSize: 24,
          height: 1.12,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.5,
          color: color,
        ),
      );

  static TextStyle compactStat(Color color) => tabular(
        TextStyle(
          fontSize: 16,
          height: 1.15,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
          color: color,
        ),
      );

  static TextStyle statLabel([Color color = KadenColors.mutedSlate]) =>
      TextStyle(
        fontSize: 11,
        height: 1.2,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.8,
        color: color,
      );

  static TextStyle sectionTitle(Color color) => TextStyle(
        fontSize: 16,
        height: 1.25,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        color: color,
      );

  static TextStyle cardTitle(Color color) => TextStyle(
        fontSize: 18,
        height: 1.25,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
        color: color,
      );

  // BitChord opens small body text up (+0.2/+0.3 tracking at 14–16sp).
  static TextStyle body(Color color) => TextStyle(
        fontSize: 14,
        height: 1.4,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.3,
        color: color,
      );

  static TextStyle bodyMuted([Color color = KadenColors.mutedSlate]) =>
      TextStyle(
        fontSize: 13,
        height: 1.35,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.3,
        color: color,
      );
}
