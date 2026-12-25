import 'package:material_ui/material_ui.dart';
import '../../services/formatters.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../activity/activity_detail_screen.dart';
import '../groups/club_detail_screen.dart';
import '../maps/segment_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _ctrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = VoltRunScope.of(context);
    final p = VoltPalette.of(context);
    final q = _query.trim().toLowerCase();

    final acts = q.isEmpty
        ? state.activities.take(4).toList()
        : state.activities
            .where((a) =>
                a.title.toLowerCase().contains(q) ||
                a.location.toLowerCase().contains(q) ||
                a.athleteName.toLowerCase().contains(q))
            .toList();
    final segs = q.isEmpty
        ? state.segments.take(3).toList()
        : state.segments
            .where((s) =>
                s.name.toLowerCase().contains(q) ||
                s.location.toLowerCase().contains(q))
            .toList();
    final clubs = q.isEmpty
        ? state.clubs.take(3).toList()
        : state.clubs
            .where((c) =>
                c.name.toLowerCase().contains(q) ||
                c.location.toLowerCase().contains(q))
            .toList();

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 12),
          child: TextField(
            controller: _ctrl,
            autofocus: true,
            onChanged: (v) => setState(() => _query = v),
            decoration: const InputDecoration(
              hintText: 'Search activities, segments, clubs...',
              prefixIcon: Icon(Icons.search_rounded),
              isDense: true,
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (acts.isNotEmpty) ...[
            _header('ACTIVITIES', p),
            for (final a in acts)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(a.sportType.icon, color: p.accent),
                title: Text(a.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  '${a.athleteName} · ${Formatters.distance(a.distanceM, state.units)} · ${a.location}',
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => ActivityDetailScreen(activityId: a.id),
                  ),
                ),
              ),
            const SizedBox(height: 12),
          ],
          if (segs.isNotEmpty) ...[
            _header('SEGMENTS', p),
            for (final s in segs)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.flag_rounded, color: AppColors.gold),
                title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  '${Formatters.distance(s.distanceM, state.units)} · ${s.location}',
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => SegmentDetailScreen(segmentId: s.id),
                  ),
                ),
              ),
            const SizedBox(height: 12),
          ],
          if (clubs.isNotEmpty) ...[
            _header('CLUBS', p),
            for (final c in clubs)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.groups_rounded, color: AppColors.cyan),
                title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${c.memberCount} members · ${c.location}'),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => ClubDetailScreen(clubId: c.id),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _header(String text, VoltPalette p) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.1,
            color: p.textTertiary,
          ),
        ),
      );
}
