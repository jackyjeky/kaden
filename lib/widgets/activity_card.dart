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

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      color: p.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
            child: Row(
              children: [
                AthleteAvatar(
                  initials: a.athleteInitials,
                  colorHex: a.athleteAvatarColorHex,
                  size: 40,
                  showProRing: a.athleteIsPro,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              a.athleteName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: p.textPrimary,
                              ),
                            ),
                          ),
                          if (a.athleteIsPro) ...[
                            const SizedBox(width: 5),
                            Icon(Icons.bolt_rounded, size: 14, color: p.accent),
                          ],
                        ],
                      ),
                      const SizedBox(height: 1),
                      Row(
                        children: [
                          Icon(a.sportType.icon, size: 12.5, color: p.textTertiary),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              '${Formatters.relativeDate(a.startedAt)} · ${a.location}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: p.textTertiary,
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
                    const PopupMenuItem(value: 'share', child: Text('Share Card')),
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

          // Title + caption + metrics (tappable)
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
                      fontSize: 17.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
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
                        fontSize: 13.5,
                        color: p.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  // 3-column Strava metric strip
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
                          'Time',
                          Formatters.durationCompact(a.movingTimeSec),
                          p,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Achievement chips
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (a.runType != RunType.none)
                        _badge(a.runType.label, a.runType.badgeColor),
                      if (a.komCount > 0)
                        _badge('${a.komCount} KOM', AppColors.gold, icon: Icons.workspace_premium_rounded),
                      if (a.prCount > 0)
                        _badge('${a.prCount} PR', AppColors.volt, icon: Icons.military_tech_rounded),
                      _badge('RE ${a.relativeEffort}', AppColors.coral, icon: Icons.local_fire_department_rounded),
                      if (a.elevationGainM >= 15)
                        _badge(
                          '+${Formatters.elevation(a.elevationGainM, widget.units)}',
                          AppColors.emerald,
                          icon: Icons.trending_up_rounded,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Swipeable Map + Pro Snapshot Carousel
          if (visiblePoints.length >= 2)
            Column(
              children: [
                SizedBox(
                  height: 205,
                  child: PageView(
                    controller: _pageCtrl,
                    onPageChanged: (i) => setState(() => _slideIdx = i),
                    children: [
                      GestureDetector(
                        onTap: widget.onOpenDetail,
                        child: Stack(
                          children: [
                            RouteMapWidget(
                              points: visiblePoints,
                              height: 205,
                              interactive: false,
                            ),
                            if (a.hideStartEnd)
                              Positioned(
                                top: 8,
                                right: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.65),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.shield_outlined, size: 12, color: AppColors.volt),
                                      SizedBox(width: 4),
                                      Text(
                                        'Privacy Zone',
                                        style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      // Slide 2: Pro Stats Poster Snapshot
                      GestureDetector(
                        onTap: widget.onOpenDetail,
                        child: Container(
                          color: const Color(0xFF0E1217),
                          padding: const EdgeInsets.all(20),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'PRO SNAPSHOT',
                                      style: TextStyle(
                                        color: AppColors.volt,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 1.4,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'GAP ${Formatters.pace(a.gapSecPerKm, widget.units, withUnit: false)}',
                                      style: AppTheme.tabular(
                                        const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Avg HR ${a.avgHr} bpm · ${a.avgCadence} spm',
                                      style: const TextStyle(color: AppColors.darkTextSecondary, fontSize: 12.5),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'Tap for interactive charts & flyby →',
                                      style: TextStyle(
                                        color: AppColors.volt.withValues(alpha: 0.9),
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(
                                width: 110,
                                height: 110,
                                child: CustomPaint(
                                  painter: MiniRoutePainter(points: visiblePoints, strokeWidth: 3.5),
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
                      width: _slideIdx == i ? 16 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: _slideIdx == i ? p.accent : p.border,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ),
              ],
            ),

          // Kudos summary row
          if (a.kudosCount > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Row(
                children: [
                  SizedBox(
                    width: 44,
                    height: 20,
                    child: Stack(
                      children: [
                        for (int i = 0; i < 3; i++)
                          Positioned(
                            left: i * 11.0,
                            child: Container(
                              width: 19,
                              height: 19,
                              decoration: BoxDecoration(
                                color: AppColors.avatarPalette(i + a.id.hashCode),
                                shape: BoxShape.circle,
                                border: Border.all(color: p.card, width: 1.5),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      a.kudosNames.isNotEmpty
                          ? '${a.kudosNames.first}${a.kudosCount > 1 ? ' and ${a.kudosCount - 1} others' : ''} gave kudos'
                          : '${a.kudosCount} athletes gave kudos',
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                  ),
                ],
              ),
            ),

          Divider(height: 1, color: p.border),

          // Action bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                KudosButton(
                  liked: a.likedByMe,
                  count: a.kudosCount,
                  onTap: widget.onToggleKudos,
                ),
                InkWell(
                  onTap: widget.onOpenComments,
                  borderRadius: BorderRadius.circular(999),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(
                      children: [
                        Icon(Icons.chat_bubble_outline_rounded, size: 18, color: p.textSecondary),
                        const SizedBox(width: 6),
                        Text(
                          '${a.comments.length}',
                          style: AppTheme.tabular(
                            TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: p.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                InkWell(
                  onTap: widget.onOpenShare,
                  borderRadius: BorderRadius.circular(999),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Icon(Icons.share_outlined, size: 18, color: p.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricCol(String label, String value, VoltPalette p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11, color: p.textTertiary, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 1),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.tabular(
            TextStyle(
              fontSize: 18.5,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: p.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _badge(String text, Color color, {IconData? icon}) {
    final p = VoltPalette.of(context);
    final effective = (!p.isDark && color == AppColors.volt)
        ? AppColors.voltInkLight
        : color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: effective.withValues(alpha: p.isDark ? 0.14 : 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: effective.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11.5, color: effective),
            const SizedBox(width: 3),
          ],
          Text(
            text,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: effective,
            ),
          ),
        ],
      ),
    );
  }
}
