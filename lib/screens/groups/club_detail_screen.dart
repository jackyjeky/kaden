import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../services/formatters.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../widgets/voltrun_logo.dart';
import '../activity/activity_detail_screen.dart';

class ClubDetailScreen extends StatefulWidget {
  final String clubId;
  const ClubDetailScreen({super.key, required this.clubId});

  @override
  State<ClubDetailScreen> createState() => _ClubDetailScreenState();
}

class _ClubDetailScreenState extends State<ClubDetailScreen> {
  int _boardTab = 0; // 0: Distance, 1: Pace, 2: Elev

  @override
  Widget build(BuildContext context) {
    final state = VoltRunScope.of(context);
    final p = VoltPalette.of(context);
    final club = state.clubs.where((c) => c.id == widget.clubId).firstOrNull;
    if (club == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Club not found.')));
    }

    final board = List.of(club.leaderboard);
    if (_boardTab == 0) {
      board.sort((a, b) => b.weeklyKm.compareTo(a.weeklyKm));
    } else if (_boardTab == 1) {
      board.sort((a, b) => a.avgPaceSecPerKm.compareTo(b.avgPaceSecPerKm));
    } else {
      board.sort((a, b) => b.elevationM.compareTo(a.elevationM));
    }

    final acts = state.activities.where((a) => a.clubId == club.id).toList();
    final accent = Color(club.accentColorHex);

    return Scaffold(
      appBar: AppBar(title: Text(club.name)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            color: p.card,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(club.sportType.icon, color: accent, size: 30),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(club.name, style: Theme.of(context).textTheme.titleLarge),
                          Text('${NumberFormat.decimalPattern().format(club.memberCount)} members · ${club.location}',
                              style: TextStyle(color: p.textSecondary, fontSize: 13)),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: club.isJoined ? p.elevated : AppColors.volt,
                        foregroundColor: club.isJoined ? p.textPrimary : AppColors.darkScaffold,
                      ),
                      onPressed: () => state.toggleClubJoin(club.id),
                      child: Text(club.isJoined ? 'Joined' : 'Join'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(club.description, style: TextStyle(color: p.textSecondary, height: 1.4)),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: p.elevated,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: p.border),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.event_rounded, size: 16, color: accent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          club.weeklyEvent,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            color: p.card,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Weekly Leaderboard',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _tab('Distance', 0, p),
                    const SizedBox(width: 8),
                    _tab('Pace', 1, p),
                    const SizedBox(width: 8),
                    _tab('Elevation', 2, p),
                  ],
                ),
                const SizedBox(height: 10),
                for (int i = 0; i < board.length; i++)
                  Container(
                    color: board[i].isMe ? p.accent.withValues(alpha: 0.08) : Colors.transparent,
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                      leading: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 22,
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
                            initials: board[i].initials,
                            colorHex: board[i].avatarColorHex,
                            size: 34,
                          ),
                        ],
                      ),
                      title: Text(board[i].name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('${board[i].runsCount} runs this week'),
                      trailing: Text(
                        _boardTab == 0
                            ? Formatters.distance(board[i].weeklyKm * 1000, state.units, decimals: 1)
                            : _boardTab == 1
                                ? Formatters.pace(board[i].avgPaceSecPerKm, state.units)
                                : '+${Formatters.elevation(board[i].elevationM, state.units)}',
                        style: AppTheme.tabular(
                          TextStyle(fontWeight: FontWeight.w900, color: p.accent),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (acts.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              color: p.card,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Recent Club Activities',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  for (final a in acts.take(5))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(a.sportType.icon, color: p.accent),
                      title: Text(a.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('${a.athleteName} · ${Formatters.distance(a.distanceM, state.units)}'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => ActivityDetailScreen(activityId: a.id),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _tab(String label, int idx, VoltPalette p) {
    final active = _boardTab == idx;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _boardTab = idx),
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? p.accentFill : p.elevated,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: active ? p.onAccentFill : p.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
