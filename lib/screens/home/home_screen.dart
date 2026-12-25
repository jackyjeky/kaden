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
  const HomeScreen({super.key, required this.onOpenRecord});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _feedFilter = 0; // 0: Following, 1: You, 2: Clubs

  void _openQuickActions() {
    final p = VoltPalette.of(context);
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: p.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 16),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Quick Actions',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 12),
              _quickTile(
                Icons.radio_button_checked_rounded,
                'Record Live Activity',
                'Start GPS tracking or indoor demo simulator',
                AppColors.volt,
                () {
                  Navigator.pop(context);
                  widget.onOpenRecord();
                },
              ),
              _quickTile(
                Icons.upload_file_rounded,
                'Import GPX / TCX File',
                'Analyze real watch tracks or try a 1-tap sample GPX',
                AppColors.cyan,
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
                Icons.edit_note_rounded,
                'Log Manual Activity',
                'Add treadmill, race, or cross-training manually',
                AppColors.emerald,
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
    Color color,
    VoidCallback onTap,
  ) {
    final p = VoltPalette.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: color == AppColors.volt && !p.isDark ? AppColors.voltInkLight : color),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle, style: TextStyle(fontSize: 12, color: p.textSecondary)),
      trailing: const Icon(Icons.chevron_right_rounded),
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
        title: const VoltRunWordmark(logoSize: 28),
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
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppColors.volt,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$unread',
                      style: const TextStyle(
                        color: AppColors.darkScaffold,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.volt,
        backgroundColor: p.card,
        onRefresh: () async {
          await Future<void>.delayed(const Duration(milliseconds: 350));
          if (mounted) setState(() {});
        },
        child: CustomScrollView(
          slivers: [
            // Feed Filter Bar (Following / You / Clubs)
            SliverToBoxAdapter(
              child: Container(
                color: p.card,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Row(
                  children: [
                    _filterPill('Following', 0),
                    const SizedBox(width: 8),
                    _filterPill('You', 1),
                    const SizedBox(width: 8),
                    _filterPill('Clubs', 2),
                  ],
                ),
              ),
            ),

            // Weekly Pro Snapshot Strip
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.accent.withValues(alpha: 0.35)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _snapStat(
                        'THIS WEEK',
                        Formatters.distance(wk.distanceKm * 1000, state.units, decimals: 1),
                        p.accent,
                      ),
                    ),
                    _vDiv(p),
                    Expanded(
                      child: _snapStat(
                        'TIME',
                        Formatters.durationCompact(wk.movingTimeSec),
                        p.textPrimary,
                      ),
                    ),
                    _vDiv(p),
                    Expanded(
                      child: _snapStat(
                        'EFFORT',
                        '${wk.relativeEffort}',
                        AppColors.coral,
                      ),
                    ),
                  ],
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
                        Icon(Icons.directions_run_rounded, size: 48, color: p.textTertiary),
                        const SizedBox(height: 12),
                        const Text(
                          'No activities here yet',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Record a run or import a GPX file to kick off your feed.',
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

  Widget _filterPill(String label, int idx) {
    final p = VoltPalette.of(context);
    final active = _feedFilter == idx;
    return InkWell(
      onTap: () => setState(() => _feedFilter = idx),
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: active ? p.accentFill : p.elevated,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? p.accentFill : p.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: active ? p.onAccentFill : p.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _snapStat(String label, String value, Color valueColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.7,
            color: VoltPalette.of(context).textTertiary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTheme.tabular(
            TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900, color: valueColor),
          ),
        ),
      ],
    );
  }

  Widget _vDiv(VoltPalette p) =>
      Container(width: 1, height: 28, color: p.border);
}
