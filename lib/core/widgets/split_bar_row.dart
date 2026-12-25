import 'package:material_ui/material_ui.dart';
import '../models/activity.dart';
import '../models/app_settings.dart';
import '../services/formatters.dart';
import '../theme/kaden_colors.dart';
import '../theme/kaden_typography.dart';

/// Horizontal split bar row: longer bar = faster pace; fastest split in #FC4C02.
class SplitBarRow extends StatelessWidget {
  final ActivitySplit split;
  final DistanceUnit unit;
  final double barFraction;
  final bool isFastest;

  const SplitBarRow({
    super.key,
    required this.split,
    required this.unit,
    required this.barFraction,
    required this.isFastest,
  });

  @override
  Widget build(BuildContext context) {
    final p = KadenPalette.of(context);
    final label = split.isPartial
        ? (split.distanceM / 1000.0).toStringAsFixed(2)
        : '${split.index}';
    final eleVal = split.elevationDeltaM.round();
    final eleText = eleVal > 0 ? '+$eleVal m' : '$eleVal m';
    final barColor =
        isFastest ? KadenColors.primaryOrange : KadenColors.secondaryCoral.withValues(alpha: p.isDark ? 0.55 : 0.72);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              label,
              style: KadenTypography.tabular(
                TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: p.textSecondary,
                ),
              ),
            ),
          ),
          SizedBox(
            width: 50,
            child: Text(
              KadenFormatters.pace(split.paceSecPerKm, unit),
              style: KadenTypography.tabular(
                TextStyle(
                  fontSize: 14,
                  fontWeight: isFastest ? FontWeight.w800 : FontWeight.w700,
                  color: isFastest ? KadenColors.primaryOrange : p.textPrimary,
                ),
              ),
            ),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: barFraction.clamp(0.18, 1.0),
                child: Container(
                  height: 16,
                  decoration: BoxDecoration(
                    color: barColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 48,
            child: Text(
              eleText,
              textAlign: TextAlign.right,
              style: KadenTypography.tabular(
                TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: p.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
