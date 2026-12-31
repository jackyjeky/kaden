import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'kaden_colors.dart';

/// Kaden typography aligned to Strava's hierarchy
/// (design-md/fitness/strava/DESIGN.md — "Typography Rules").
///
/// Font: Hanken Grotesk (closest open match to Strava's Boathouse,
/// chosen per design-md measurements: Hanken Grotesk ≈1% width error).
/// Numbers keep tabular figures everywhere (pace, distance, elapsed,
/// kudos count) via [tabular].
class KadenTypography {
  KadenTypography._();

  static const List<FontFeature> tabularFeatures = [
    FontFeature.tabularFigures(),
  ];

  static TextStyle tabular(TextStyle base) {
    return base.copyWith(fontFeatures: tabularFeatures);
  }

  /// Hero Stat (Activity Detail): 44pt, Black(900), 1.0, -0.6.
  static TextStyle heroStat(Color color) => tabular(
        GoogleFonts.hankenGrotesk(
          textStyle: const TextStyle(
            fontSize: 44,
            height: 1.0,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.6,
          ),
        ).copyWith(color: color),
      );

  /// Large Nav Title: 28pt, Bold(700), 1.1, -0.4.
  static TextStyle largeStat(Color color) => tabular(
        GoogleFonts.hankenGrotesk(
          textStyle: const TextStyle(
            fontSize: 28,
            height: 1.1,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
          ),
        ).copyWith(color: color),
      );

  /// Stat Number (3-up grid value): 17pt, Bold(700), 1.1, 0.
  static TextStyle cardStat(Color color) => tabular(
        GoogleFonts.hankenGrotesk(
          textStyle: const TextStyle(
            fontSize: 17,
            height: 1.1,
            fontWeight: FontWeight.w700,
            letterSpacing: 0,
          ),
        ).copyWith(color: color),
      );

  /// Secondary button / athlete name: 15pt, Semibold(600), 1.0, -0.1.
  static TextStyle compactStat(Color color) => tabular(
        GoogleFonts.hankenGrotesk(
          textStyle: const TextStyle(
            fontSize: 15,
            height: 1.0,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.1,
          ),
        ).copyWith(color: color),
      );

  /// Stat labels: 11pt, Semibold(600), 1.2, +0.6 (UPPERCASE in usage).
  static TextStyle statLabel([Color color = KadenColors.mutedSlate]) =>
      tabular(
        GoogleFonts.hankenGrotesk(
          textStyle: const TextStyle(
            fontSize: 11,
            height: 1.2,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.6,
          ),
        ).copyWith(color: color),
      );

  /// Section headers: 13pt, Bold(700), 1.2, +0.5 (UPPERCASE in usage).
  static TextStyle sectionTitle(Color color) => tabular(
        GoogleFonts.hankenGrotesk(
          textStyle: const TextStyle(
            fontSize: 13,
            height: 1.2,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ).copyWith(color: color),
      );

  /// Activity title: 17pt, Semibold(600), 1.2, -0.2.
  static TextStyle cardTitle(Color color) => tabular(
        GoogleFonts.hankenGrotesk(
          textStyle: const TextStyle(
            fontSize: 17,
            height: 1.2,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
        ).copyWith(color: color),
      );

  /// Body: 15pt, Regular(400), 1.4, -0.2.
  static TextStyle body(Color color) => tabular(
        GoogleFonts.hankenGrotesk(
          textStyle: const TextStyle(
            fontSize: 15,
            height: 1.4,
            fontWeight: FontWeight.w400,
            letterSpacing: -0.2,
          ),
        ).copyWith(color: color),
      );

  /// Body small: 13pt, Regular(400), 1.4, -0.1.
  static TextStyle bodyMuted([Color color = KadenColors.mutedSlate]) =>
      tabular(
        GoogleFonts.hankenGrotesk(
          textStyle: const TextStyle(
            fontSize: 13,
            height: 1.4,
            fontWeight: FontWeight.w400,
            letterSpacing: -0.1,
          ),
        ).copyWith(color: color),
      );
}
