import 'package:material_ui/material_ui.dart';
import '../models/activity.dart';
import '../models/app_settings.dart';
import '../services/formatters.dart';
import '../theme/kaden_colors.dart';
import '../theme/kaden_theme.dart';
import '../theme/kaden_typography.dart';
import 'kaden_map_view.dart';

/// Modern Strava-style dark Activity Feed card:
/// Avatar + Name + Timestamp/Shoe, bold Title, label-on-TOP / tabular stat BELOW,
/// and edge-to-edge CartoDB Dark Matter route preview map with `#FC4C02` polyline.
class ActivityCard extends StatelessWidget {
  final Activity activity;
  final DistanceUnit unit;
  final String athleteName;
  final String athleteInitials;
  final Color athleteAvatarColor;
  final String? shoeName;
  final VoidCallback onTap;

  const ActivityCard({
    super.key,
    required this.activity,
    required this.unit,
    this.athleteName = 'Kaden Athlete',
    this.athleteInitials = 'KA',
    this.athleteAvatarColor = KadenColors.primaryOrange,
    this.shoeName,
    required this.onTap,
  });

  IconData _sportIcon(ActivityType type) {
    return switch (type) {
      ActivityType.run => Icons.directions_run_rounded,
      ActivityType.trail => Icons.terrain_rounded,
      ActivityType.ride => Icons.directions_bike_rounded,
      ActivityType.walk => Icons.directions_walk_rounded,
      ActivityType.hike => Icons.hiking_rounded,
      ActivityType.interval => Icons.timer_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final p = KadenPalette.of(context);
    final distText = KadenFormatters.distanceWithUnit(activity.distanceM, unit);
    final paceText = KadenFormatters.pace(
      activity.avgPaceSecPerKm,
      unit,
      withUnit: true,
    );
    final timeText = KadenFormatters.compactDuration(activity.movingTimeSec);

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
                  // Athlete Header Row
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: athleteAvatarColor,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          athleteInitials.length > 2
                              ? athleteInitials.substring(0, 2)
                              : athleteInitials,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              athleteName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Row(
                              children: [
                                Icon(
                                  _sportIcon(activity.type),
                                  size: 13,
                                  color: p.textSecondary,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    '${KadenFormatters.relativeDateTime(activity.startedAt)} • Kaden'
                                    '${shoeName != null && shoeName!.isNotEmpty ? ' • $shoeName' : ''}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: p.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (activity.hasPr) ...[
                        const SizedBox(width: 6),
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
                              letterSpacing: 0.5,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Bold Activity Title
                  Text(
                    activity.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: p.textPrimary,
                    ),
                  ),
                  if (activity.notes.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      activity.notes,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: KadenTypography.bodyMuted(p.textSecondary),
                    ),
                  ],
                  const SizedBox(height: 14),
                  // Strava-style 3-column stats: muted label TOP, bold white tabular BELOW
                  Row(
                    children: [
                      Expanded(
                        child: _FeedMetricColumn(
                          label: 'Distance',
                          value: distText,
                          p: p,
                        ),
                      ),
                      Expanded(
                        child: _FeedMetricColumn(
                          label: 'Pace',
                          value: paceText,
                          p: p,
                        ),
                      ),
                      Expanded(
                        child: _FeedMetricColumn(
                          label: 'Time',
                          value: timeText,
                          p: p,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (activity.trackPoints.length >= 2)
              SizedBox(
                height: 184,
                width: double.infinity,
                child: KadenMapView(
                  primaryRoute: activity.trackPoints,
                  interactive: false,
                  showEndpoints: true,
                  fitPadding: const EdgeInsets.all(24),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FeedMetricColumn extends StatelessWidget {
  final String label;
  final String value;
  final KadenPalette p;

  const _FeedMetricColumn({
    required this.label,
    required this.value,
    required this.p,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: p.textSecondary,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: KadenTypography.tabular(
              TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: p.textPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
