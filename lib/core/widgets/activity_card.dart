import 'package:material_ui/material_ui.dart';
import '../models/activity.dart';
import '../models/app_settings.dart';
import '../services/formatters.dart';
import '../theme/kaden_colors.dart';
import '../theme/kaden_theme.dart';
import '../theme/kaden_typography.dart';
import 'kaden_map_view.dart';
import 'stat_block.dart';

/// Full-width flat Feed card: Title + Date/Shoe tag, 3-column tabular stats,
/// and edge-to-edge route polyline mini-map underneath.
class ActivityCard extends StatelessWidget {
  final Activity activity;
  final DistanceUnit unit;
  final String? shoeName;
  final VoidCallback onTap;

  const ActivityCard({
    super.key,
    required this.activity,
    required this.unit,
    this.shoeName,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = KadenPalette.of(context);
    return Material(
      color: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(KadenSpacing.cardRadius),
        side: BorderSide(color: p.border, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          activity.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: KadenTypography.cardTitle(p.textPrimary),
                        ),
                      ),
                      if (activity.hasPr) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: KadenColors.primaryOrange,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'PR',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${activity.type.label} · ${KadenFormatters.dateTime(activity.startedAt)}',
                        style: KadenTypography.bodyMuted(p.textSecondary),
                      ),
                      if (shoeName != null && shoeName!.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: p.surfaceElevated,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: p.border, width: 1),
                          ),
                          child: Text(
                            shoeName!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: p.textSecondary,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: StatBlock(
                          value: KadenFormatters.distanceValue(
                            activity.distanceM,
                            unit,
                          ),
                          unit: unit.shortLabel,
                          label: 'Distance',
                          size: StatBlockSize.card,
                        ),
                      ),
                      Expanded(
                        child: StatBlock(
                          value: KadenFormatters.pace(
                            activity.avgPaceSecPerKm,
                            unit,
                          ),
                          unit: '/${unit.shortLabel}',
                          label: 'Avg Pace',
                          size: StatBlockSize.card,
                        ),
                      ),
                      Expanded(
                        child: StatBlock(
                          value: KadenFormatters.duration(activity.movingTimeSec),
                          label: 'Time',
                          size: StatBlockSize.card,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (activity.trackPoints.length >= 2)
              SizedBox(
                height: 176,
                width: double.infinity,
                child: KadenMapView(
                  primaryRoute: activity.trackPoints,
                  interactive: false,
                  showEndpoints: true,
                  fitPadding: const EdgeInsets.all(22),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
