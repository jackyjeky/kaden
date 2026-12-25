import 'package:material_ui/material_ui.dart';
import '../../models/activity.dart';
import '../../services/formatters.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../widgets/activity_card.dart';
import '../../widgets/comments_sheet.dart';
import '../../widgets/share_card_sheet.dart';
import '../../widgets/voltrun_logo.dart';
import '../activity/activity_detail_screen.dart';
import '../activity/import_gpx_screen.dart';
import '../activity/manual_activity_screen.dart';
import 'notifications_screen.dart';
import 'search_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onOpenRecord;
  final VoidCallback? onOpenYou;

  const HomeScreen({
    super.key,
    required this.onOpenRecord,
    this.onOpenYou,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _feedFilter = 0; // 0: Following, 1: You, 2: Clubs

  static const List<String> _filterLabels = ['Following', 'You', 'Clubs'];

  void _openFeedSwitcher() {
    final p = VoltPalette.of(context);
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 10, 0, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: p.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 10),
              for (int i = 0; i < _filterLabels.length; i++)
                ListTile(
                  title: Text(
                    _filterLabels[i],
                    style: TextStyle(
                      fontWeight: _feedFilter == i ? FontWeight.w800 : FontWeight.w600,
                      color: _feedFilter == i ? p.accent : p.textPrimary,
                    ),
                  ),
                  trailing: _feedFilter == i
                      ? Icon(Icons.check_rounded, color: p.accent)
                      : null,
                  onTap: () {
                    setState(() => _feedFilter = i);
                    Navigator.pop(context);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _openQuickActions() {
    final p = VoltPalette.of(context);
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: p.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 14),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Create Activity',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 8),
              _quickTile(
                Icons.radio_button_checked_rounded,
                'Record Activity',
                'Track your run, ride, or walk with GPS',
                p,
                () {
                  Navigator.pop(context);
                  widget.onOpenRecord();
                },
              ),
              _quickTile(
                Icons.upload_file_rounded,
                'Import GPX / TCX',
                'Upload watch files or load a sample run',
                p,
                () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const ImportGpxScreen(),
                    ),
                  );
                },
              ),
              _quickTile(
                Icons.edit_outlined,
                'Manual Entry',
                'Log treadmill, race, or cross-training',
                p,
                () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const ManualActivityScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _quickTile(
    IconData icon,
    String title,
    String subtitle,
    VoltPalette p,
    VoidCallback onTap,
  ) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: p.elevated,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: p.accent, size: 21),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
      subtitle: Text(subtitle, style: TextStyle(fontSize: 12.5, color: p.textSecondary)),
      trailing: Icon(Icons.chevron_right_rounded, color: p.textTertiary),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = VoltRunScope.of(context);
    final p = VoltPalette.of(context);
    final List<Activity> feed = switch (_feedFilter) {
      1 => state.ownActivities,
      2 => state.clubActivities,
      _ => state.activities,
    };
    final wk = state.currentWeekSummary;
    final unread = state.unreadNotificationsCount;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: InkWell(
          onTap: _openFeedSwitcher,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const VoltRunLogo(size: 24),
                const SizedBox(width: 8),
                Text(
                  _feedFilter == 0 ? 'Home' : _filterLabels[_feedFilter],
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(Icons.keyboard_arrow_down_rounded, color: p.textPrimary, size: 22),
              ],
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Search',
            icon: const Icon(Icons.search_rounded),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const SearchScreen()),
            ),
          ),
          IconButton(
            tooltip: 'Quick Add',
            icon: const Icon(Icons.add_circle_outline_rounded),
            onPressed: _openQuickActions,
          ),
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                tooltip: 'Notifications',
                icon: const Icon(Icons.notifications_none_rounded),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const NotificationsScreen(),
                  ),
                ),
              ),
              if (unread > 0)
                Positioned(
                  right: 10,
                  top: 11,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: p.accent,
                      shape: BoxShape.circle,
                      border: Border.all(color: p.card, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        color: p.accent,
        backgroundColor: p.card,
        onRefresh: () async {
          await Future<void>.delayed(const Duration(milliseconds: 300));
          if (mounted) setState(() {});
        },
        child: CustomScrollView(
          slivers: [
            // Edge-to-edge Strava "Your Weekly Snapshot" flat cell
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: p.card,
                  child: InkWell(
                    onTap: widget.onOpenYou,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 14, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              AthleteAvatar(
                                initials: state.athlete.initials,
                                colorHex: state.athlete.avatarColorHex,
                                size: 28,
                              ),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Text(
                                  'Your Weekly Snapshot',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                              Icon(Icons.chevron_right_rounded, color: p.textTertiary, size: 20),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: _snapStat(
                                  'Activities',
                                  '${wk.activityCount}',
                                  p,
                                ),
                              ),
                              Expanded(
                                child: _snapStat(
                                  'Time',
                                  Formatters.durationCompact(wk.movingTimeSec),
                                  p,
                                ),
                              ),
                              Expanded(
                                child: _snapStat(
                                  'Distance',
                                  Formatters.distance(
                                    wk.distanceKm * 1000,
                                    state.units,
                                    decimals: 1,
                                  ),
                                  p,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            if (feed.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.directions_run_rounded, size: 44, color: p.textTertiary),
                        const SizedBox(height: 12),
                        const Text(
                          'No activities here yet',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Record an activity or import a GPX file to see it in your feed.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: p.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverList.builder(
                itemCount: feed.length,
                itemBuilder: (context, i) {
                  final act = feed[i];
                  return ActivityCard(
                    activity: act,
                    units: state.units,
                    privacyZones: state.settings.privacyZones,
                    onOpenDetail: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => ActivityDetailScreen(activityId: act.id),
                      ),
                    ),
                    onToggleKudos: () => state.toggleKudos(act.id),
                    onOpenComments: () => showCommentsSheet(context, act.id),
                    onOpenShare: () =>
                        showShareCardSheet(context, act, state.units),
                    onDelete: act.isOwnActivity
                        ? () async {
                            await state.deleteActivity(act.id);
                          }
                        : null,
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _snapStat(String label, String value, VoltPalette p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: p.textSecondary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTheme.tabular(
            TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
        ),
      ],
    );
  }
}
