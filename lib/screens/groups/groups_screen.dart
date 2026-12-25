import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../models/activity.dart';
import '../../models/social.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import 'club_detail_screen.dart';

class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key});

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  void _openCreateClub() {
    final nameCtrl = TextEditingController();
    final locCtrl = TextEditingController(text: 'Jakarta, ID');
    final descCtrl = TextEditingController();
    SportType sport = SportType.run;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('Create Club'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Club Name')),
              const SizedBox(height: 10),
              TextField(controller: locCtrl, decoration: const InputDecoration(labelText: 'City / Area')),
              const SizedBox(height: 10),
              TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Description')),
              const SizedBox(height: 10),
              DropdownButtonFormField<SportType>(
                initialValue: sport,
                decoration: const InputDecoration(labelText: 'Sport'),
                items: SportType.values
                    .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialog(() => sport = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                await VoltRunScope.of(context).createClub(
                  name: nameCtrl.text,
                  location: locCtrl.text,
                  description: descCtrl.text,
                  sportType: sport,
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = VoltRunScope.of(context);
    final p = VoltPalette.of(context);
    final joinedChallenges = state.challenges.where((c) => c.isJoined).toList();
    final joinedClubs = state.clubs.where((c) => c.isJoined).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Groups'),
        actions: [
          IconButton(
            tooltip: 'Create Club',
            icon: const Icon(Icons.add_circle_outline_rounded),
            onPressed: _openCreateClub,
          ),
          const SizedBox(width: 4),
        ],
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'Active'),
            Tab(text: 'Challenges'),
            Tab(text: 'Clubs'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              _sectionHeader('Active Challenges', p),
              if (joinedChallenges.isEmpty)
                Container(
                  color: p.card,
                  padding: const EdgeInsets.all(20),
                  child: Text('Join a challenge in the Challenges tab.',
                      style: TextStyle(color: p.textSecondary)),
                )
              else
                for (final c in joinedChallenges) _challengeRow(c, state, p),
              const SizedBox(height: 8),
              _sectionHeader('My Clubs', p),
              for (final cl in joinedClubs) _clubRow(cl, state, p),
            ],
          ),
          ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              const SizedBox(height: 8),
              for (final c in state.challenges) _challengeRow(c, state, p),
            ],
          ),
          ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              const SizedBox(height: 8),
              for (final cl in state.clubs) _clubRow(cl, state, p),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title, VoltPalette p) => Container(
        color: p.card,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: p.textPrimary,
          ),
        ),
      );

  Widget _challengeRow(Challenge c, VoltRunState state, VoltPalette p) {
    final color = Color(c.accentColorHex);
    final pct = (c.completionRatio * 100).round();
    final progressStr = switch (c.metric) {
      ChallengeMetric.distanceKm || ChallengeMetric.singleRunKm =>
        '${c.currentProgress.toStringAsFixed(1)} / ${c.targetValue.toStringAsFixed(c.targetValue % 1 == 0 ? 0 : 1)} km',
      ChallengeMetric.elevationM =>
        '${c.currentProgress.round()} / ${c.targetValue.round()} m',
      ChallengeMetric.activitiesCount =>
        '${c.currentProgress.round()} / ${c.targetValue.round()} runs',
    };

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: p.card,
        border: Border(bottom: BorderSide(color: p.border, width: 0.75)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  c.badgeLabel,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w800,
                    fontSize: 11.5,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.title,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${NumberFormat.decimalPattern().format(c.participantsCount)} athletes · ${c.daysRemaining}d left',
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                  ],
                ),
              ),
              if (c.isCompleted)
                const Icon(Icons.emoji_events_rounded, color: AppColors.gold, size: 22)
              else
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: c.isJoined ? p.elevated : p.accentFill,
                    foregroundColor: c.isJoined ? p.textPrimary : p.onAccentFill,
                    side: BorderSide(color: c.isJoined ? p.border : p.accentFill),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => state.toggleChallengeJoin(c.id),
                  child: Text(
                    c.isJoined ? 'Joined' : 'Join',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(c.subtitle, style: TextStyle(fontSize: 12.5, color: p.textSecondary)),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: c.completionRatio,
              minHeight: 6,
              backgroundColor: p.elevated,
              valueColor: AlwaysStoppedAnimation<Color>(c.isCompleted ? p.accent : color),
            ),
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Text(
                progressStr,
                style: AppTheme.tabular(
                  TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.textPrimary),
                ),
              ),
              const Spacer(),
              Text(
                c.isCompleted ? 'Completed' : '$pct%',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: c.isCompleted ? p.accent : p.textTertiary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _clubRow(Club cl, VoltRunState state, VoltPalette p) {
    final color = Color(cl.accentColorHex);
    return Material(
      color: p.card,
      child: Container(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: p.border, width: 0.75)),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(cl.sportType.icon, color: color, size: 22),
          ),
          title: Text(cl.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          subtitle: Text(
            '${NumberFormat.decimalPattern().format(cl.memberCount)} members · ${cl.location}\n${cl.weeklyEvent}',
            style: TextStyle(fontSize: 12, color: p.textSecondary),
          ),
          isThreeLine: true,
          trailing: OutlinedButton(
            style: OutlinedButton.styleFrom(
              backgroundColor: cl.isJoined ? p.elevated : p.accentFill,
              foregroundColor: cl.isJoined ? p.textPrimary : p.onAccentFill,
              side: BorderSide(color: cl.isJoined ? p.border : p.accentFill),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onPressed: () => state.toggleClubJoin(cl.id),
            child: Text(
              cl.isJoined ? 'Joined' : 'Join',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => ClubDetailScreen(clubId: cl.id),
            ),
          ),
        ),
      ),
    );
  }
}
