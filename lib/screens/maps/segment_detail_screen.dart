import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../../models/segment.dart';
import '../../services/formatters.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../widgets/route_map_widget.dart';
import '../../widgets/voltrun_logo.dart';

class SegmentDetailScreen extends StatefulWidget {
  final String segmentId;
  const SegmentDetailScreen({super.key, required this.segmentId});

  @override
  State<SegmentDetailScreen> createState() => _SegmentDetailScreenState();
}

class _SegmentDetailScreenState extends State<SegmentDetailScreen> {
  LeaderboardFilter _filter = LeaderboardFilter.overall;

  List<SegmentEffort> _applyFilter(Segment seg) {
    final nowYear = DateTime.now().year;
    final list = seg.leaderboardEntries.where((e) {
      return switch (_filter) {
        LeaderboardFilter.overall => true,
        LeaderboardFilter.following => e.isFollowing || e.isMe,
        LeaderboardFilter.myResults => e.isMe,
        LeaderboardFilter.club => e.clubName == 'GBK Dawn Pacers',
        LeaderboardFilter.ageGroup => e.ageGroup == '25-34',
        LeaderboardFilter.thisYear => e.date.year == nowYear,
      };
    }).toList();
    list.sort((a, b) => a.timeSec.compareTo(b.timeSec));
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final state = VoltRunScope.of(context);
    final p = VoltPalette.of(context);
    final seg = state.getSegmentById(widget.segmentId);

    if (seg == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Segment')),
        body: const Center(child: Text('Segment not found.')),
      );
    }

    final entries = _applyFilter(seg);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Segment Leaderboard'),
        actions: [
          IconButton(
            icon: Icon(
              seg.isStarred ? Icons.star_rounded : Icons.star_outline_rounded,
              color: seg.isStarred ? AppColors.gold : p.textSecondary,
            ),
            onPressed: () => state.toggleSegmentStar(seg.id),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          RouteMapWidget(
            points: seg.points,
            height: 210,
            interactive: true,
          ),
          Container(
            color: p.card,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(seg.name, style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text('${seg.location} · ${seg.sportType.label}',
                    style: TextStyle(color: p.textSecondary)),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _mini('Distance', Formatters.distance(seg.distanceM, state.units, decimals: 2), p.accent),
                    _mini('Avg Grade', '${seg.avgGradePct}%', p.textPrimary),
                    _mini('Elev Gain', '+${Formatters.elevation(seg.elevationGainM, state.units)}', AppColors.emerald),
                    _mini('Attempts', '${seg.attemptsCount}', p.textPrimary),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _crownCard('KOM CROWN', seg.komName, Formatters.duration(seg.komTimeSec), AppColors.gold, p),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _crownCard('QOM CROWN', seg.qomName, Formatters.duration(seg.qomTimeSec), AppColors.coral, p),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            color: p.card,
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Text('Leaderboard', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      SizedBox(width: 8),
                      VoltRunProBadge(compact: true, label: 'FILTERS'),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      for (final f in LeaderboardFilter.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(f.label),
                            selected: _filter == f,
                            selectedColor: p.accentFill,
                            labelStyle: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: _filter == f ? p.onAccentFill : p.textSecondary,
                            ),
                            onSelected: (_) => setState(() => _filter = f),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                if (entries.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        'No efforts match this filter.',
                        style: TextStyle(color: p.textSecondary),
                      ),
                    ),
                  )
                else
                  for (int i = 0; i < entries.length; i++)
                    Container(
                      color: entries[i].isMe ? p.accent.withValues(alpha: 0.08) : Colors.transparent,
                      child: ListTile(
                        leading: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 24,
                              child: Text(
                                '${i + 1}',
                                style: AppTheme.tabular(
                                  TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: i == 0 ? AppColors.gold : p.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                            AthleteAvatar(
                              initials: entries[i].athleteInitials,
                              colorHex: entries[i].avatarColorHex,
                              size: 34,
                            ),
                          ],
                        ),
                        title: Row(
                          children: [
                            Flexible(
                              child: Text(
                                entries[i].athleteName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: entries[i].isMe ? FontWeight.w900 : FontWeight.w700,
                                ),
                              ),
                            ),
                            if (i == 0) ...[
                              const SizedBox(width: 4),
                              const Icon(Icons.workspace_premium_rounded, color: AppColors.gold, size: 16),
                            ],
                          ],
                        ),
                        subtitle: Text(
                          '${DateFormat('MMM d, y').format(entries[i].date)} · ${Formatters.pace(entries[i].paceSecPerKm, state.units)}',
                          style: TextStyle(fontSize: 11.5, color: p.textTertiary),
                        ),
                        trailing: Text(
                          Formatters.duration(entries[i].timeSec),
                          style: AppTheme.tabular(
                            TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: entries[i].isMe ? p.accent : p.textPrimary,
                            ),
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

  Widget _mini(String label, String val, Color color) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 10.5)),
          Text(
            val,
            style: AppTheme.tabular(
              TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: color),
            ),
          ),
        ],
      );

  Widget _crownCard(String tag, String name, String time, Color color, VoltPalette p) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.elevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.workspace_premium_rounded, size: 15, color: color),
              const SizedBox(width: 4),
              Text(tag, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: color)),
            ],
          ),
          const SizedBox(height: 4),
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
          Text(time, style: AppTheme.tabular(TextStyle(color: p.textSecondary, fontSize: 12.5, fontWeight: FontWeight.w700))),
        ],
      ),
    );
  }
}
