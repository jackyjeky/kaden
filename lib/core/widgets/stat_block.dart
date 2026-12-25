import 'package:material_ui/material_ui.dart';
import '../theme/kaden_colors.dart';
import '../theme/kaden_typography.dart';

enum StatBlockSize { hero, large, card, compact }

/// Kaden "Stat First, Label Second" block enforcing tabular numerals.
class StatBlock extends StatelessWidget {
  final String value;
  final String label;
  final String? unit;
  final StatBlockSize size;
  final Color? valueColor;
  final CrossAxisAlignment alignment;

  const StatBlock({
    super.key,
    required this.value,
    required this.label,
    this.unit,
    this.size = StatBlockSize.card,
    this.valueColor,
    this.alignment = CrossAxisAlignment.start,
  });

  @override
  Widget build(BuildContext context) {
    final p = KadenPalette.of(context);
    final color = valueColor ?? p.textPrimary;
    final TextStyle style = switch (size) {
      StatBlockSize.hero => KadenTypography.heroStat(color),
      StatBlockSize.large => KadenTypography.largeStat(color),
      StatBlockSize.card => KadenTypography.cardStat(color),
      StatBlockSize.compact => KadenTypography.compactStat(color),
    };
    final TextStyle unitStyle = KadenTypography.tabular(
      TextStyle(
        fontSize: size == StatBlockSize.hero ? 18 : 12,
        fontWeight: FontWeight.w600,
        color: p.textSecondary,
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: alignment,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: alignment == CrossAxisAlignment.center
              ? Alignment.center
              : Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(value, style: style),
              if (unit != null && unit!.isNotEmpty) ...[
                const SizedBox(width: 3),
                Text(unit!, style: unitStyle),
              ],
            ],
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: KadenTypography.statLabel(p.textSecondary),
        ),
      ],
    );
  }
}
