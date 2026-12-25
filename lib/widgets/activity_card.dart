import 'package:material_ui/material_ui.dart';
import '../models/activity.dart';
import '../models/athlete.dart';
import '../services/analytics_engine.dart';
import '../services/formatters.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'kudos_button.dart';
import 'route_map_widget.dart';
import 'voltrun_logo.dart';

class ActivityCard extends StatefulWidget {
  final Activity activity;
  final UnitSystem units;
  final List<PrivacyZone> privacyZones;
  final VoidCallback onOpenDetail;
  final VoidCallback onToggleKudos;
  final VoidCallback onOpenComments;
  final VoidCallback onOpenShare;
  final VoidCallback? onDelete;

  const ActivityCard({
    super.key,
    required this.activity,
    required this.units,
    required this.privacyZones,
    required this.onOpenDetail,
    required this.onToggleKudos,
    required this.onOpenComments,
    required this.onOpenShare,
    this.onDelete,
  });

  @override
  State<ActivityCard> createState() => _ActivityCardState();
}

class _ActivityCardState extends State<ActivityCard> {
  final PageController _pageCtrl = PageController();
  int _slideIdx = 0;

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = VoltPalette.of(context);
    final a = widget.activity;
    final visiblePoints = AnalyticsEngine.applyPrivacyZones(
      a.routePoints,
      widget.privacyZones,
      hideStartEnd: a.hideStartEnd,
    );
    final achievements = a.prCount + a.komCount;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      color: p.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 6, 8),
            child: Row(
              children: [
                AthleteAvatar(
                  initials: a.athleteInitials,
                  colorHex: a.athleteAvatarColorHex,
                  size: 38,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        a.athleteName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Row(
                        children: [
                          Icon(a.sportType.icon, size: 13, color: p.textSecondary),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              '${Formatters.relativeDate(a.startedAt)} · ${a.location}',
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
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_horiz_rounded, color: p.textSecondary),
                  onSelected: (val) {
                    if (val == 'detail') widget.onOpenDetail();
                    if (val == 'share') widget.onOpenShare();
                    if (val == 'delete') widget.onDelete?.call();
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'detail', child: Text('View Analysis')),
                    const PopupMenuItem(value: 'share', child: Text('Share')),
                    if (widget.onDelete != null)
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete Activity', style: TextStyle(color: AppColors.coral)),
                      ),
                  ],
                ),
              ],
            ),
          ),

          // Title + caption + clean 3-column Strava metrics
          InkWell(
            onTap: widget.onOpenDetail,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    a.title,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.35,
                      color: p.textPrimary,
                    ),
                  ),
                  if (a.description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      a.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        color: p.textPrimary.withValues(alpha: 0.85),
                        height: 1.35,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _metricCol(
                          'Distance',
                          Formatters.distance(a.distanceM, widget.units),
                          p,
                        ),
                      ),
                      Expanded(
                        child: _metricCol(
                          a.sportType == SportType.ride ? 'Avg Speed' : 'Pace',
                          a.sportType == SportType.ride
                              ? Formatters.speed(a.distanceM, a.movingTimeSec, widget.units)
                              : Formatters.pace(a.avgPaceSecPerKm, widget.units),
                          p,
                        ),
                      ),
                      Expanded(
                        child: _metricCol(
                          a.elevationGainM >= 80 ? 'Elev Gain' : 'Time',
                          a.elevationGainM >= 80
                              ? Formatters.elevation(a.elevationGainM, widget.units)
                              : Formatters.durationCompact(a.movingTimeSec),
                          p,
                        ),
                      ),
                    ],
                  ),
                  if (achievements > 0) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(
                          Icons.military_tech_outlined,
                          size: 16,
                          color: AppColors.gold,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$achievements achievement${achievements == 1 ? '' : 's'}',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Full-bleed clean map carousel
          if (visiblePoints.length >= 2)
            Column(
              children: [
                SizedBox(
                  height: 230,
                  child: PageView(
                    controller: _pageCtrl,
                    onPageChanged: (i) => setState(() => _slideIdx = i),
                    children: [
                      GestureDetector(
                        onTap: widget.onOpenDetail,
                        child: RouteMapWidget(
                          points: visiblePoints,
                          height: 230,
                          interactive: false,
                        ),
                      ),
                      // Slide 2: Clean Pro Analysis Snapshot
                      GestureDetector(
                        onTap: widget.onOpenDetail,
                        child: Container(
                          color: p.elevated,
                          padding: const EdgeInsets.all(20),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'RELATIVE EFFORT',
                                      style: TextStyle(
                                        color: p.textTertiary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.6,
                                      ),
                                    ),
                                    Text(
                                      '${a.relativeEffort}',
                                      style: AppTheme.tabular(
                                        TextStyle(
                                          color: p.accent,
                                          fontSize: 32,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'GAP ${Formatters.pace(a.gapSecPerKm, widget.units)}',
                                      style: AppTheme.tabular(
                                        TextStyle(
                                          color: p.textPrimary,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Avg HR ${a.avgHr} bpm · ${a.avgCadence} spm',
                                      style: TextStyle(
                                        color: p.textSecondary,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(
                                width: 118,
                                height: 118,
                                child: CustomPaint(
                                  painter: MiniRoutePainter(
                                    points: visiblePoints,
                                    color: p.accent,
                                    strokeWidth: 3.2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    2,
                    (i) => AnimatedContainer(
                      duration: AppSpacing.fast,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: _slideIdx == i ? p.accent : p.border,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ],
            ),

          // Kudos + comments summary row
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Row(
              children: [
                if (a.kudosCount > 0) ...[
                  SizedBox(
                    width: 50,
                    height: 22,
                    child: Stack(
                      children: [
                        for (int i = 0; i < 3; i++)
                          Positioned(
                            left: i * 13.0,
                            child: Container(
                              width: 22,
                              height: 22,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: AppColors.avatarPalette(i + a.id.hashCode),
                                shape: BoxShape.circle,
                                border: Border.all(color: p.card, width: 1.8),
                              ),
                              child: Text(
                                _kudosInitial(a, i),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 7.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      a.kudosNames.isNotEmpty
                          ? '${a.kudosNames.first}${a.kudosCount > 1 ? ' and ${a.kudosCount - 1} others' : ''} gave kudos'
                          : '${a.kudosCount} gave kudos',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, color: p.textSecondary),
                    ),
                  ),
                ] else
                  const Spacer(),
                if (a.comments.isNotEmpty)
                  GestureDetector(
                    onTap: widget.onOpenComments,
                    child: Text(
                      '${a.comments.length} comment${a.comments.length == 1 ? '' : 's'}',
                      style: TextStyle(fontSize: 12.5, color: p.textSecondary),
                    ),
                  ),
              ],
            ),
          ),

          Divider(height: 1, color: p.border),

          // Exact Strava 3-icon bottom bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            child: Row(
              children: [
                Expanded(
                  child: Center(
                    child: KudosButton(
                      liked: a.likedByMe,
                      count: a.kudosCount,
                      onTap: widget.onToggleKudos,
                    ),
                  ),
                ),
                Expanded(
                  child: InkWell(
                    onTap: widget.onOpenComments,
                    borderRadius: BorderRadius.circular(999),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 19,
                            color: p.textSecondary,
                          ),
                          if (a.comments.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            Text(
                              '${a.comments.length}',
                              style: AppTheme.tabular(
                                TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: p.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: InkWell(
                    onTap: widget.onOpenShare,
                    borderRadius: BorderRadius.circular(999),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Icon(
                        Icons.ios_share_rounded,
                        size: 19,
                        color: p.textSecondary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _kudosInitial(Activity a, int idx) {
    if (idx < a.kudosNames.length) {
      final parts = a.kudosNames[idx].split(' ');
      if (parts.length >= 2) {
        return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
      }
      return parts.first[0].toUpperCase();
    }
    const fallbacks = ['RW', 'DK', 'BS'];
    return fallbacks[idx % fallbacks.length];
  }

  Widget _metricCol(String label, String value, VoltPalette p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            color: p.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.tabular(
            TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.35,
              color: p.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
