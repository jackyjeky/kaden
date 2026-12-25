import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/models/activity.dart';
import '../../core/models/analytics_models.dart';
import '../../core/providers/kaden_providers.dart';
import '../../core/services/analytics_engine.dart';
import '../../core/services/gpx_service.dart';
import '../../core/theme/kaden_colors.dart';
import '../../core/theme/kaden_theme.dart';
import '../../core/theme/kaden_typography.dart';
import '../../core/widgets/activity_card.dart';
import '../../core/widgets/year_in_sport_sheet.dart';
import '../activity_detail/activity_detail_screen.dart';
import '../you/settings_sheet.dart';

enum _FeedFilter { all, runs, trails, rides, prs }

class FeedScreen extends ConsumerStatefulWidget {
  const FeedScreen({super.key});

  @override
  ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen> {
  _FeedFilter _filter = _FeedFilter.all;
  String _searchQuery = '';
  bool _loadingSample = false;

  Future<void> _loadSample() async {
    setState(() => _loadingSample = true);
    try {
      await KadenDataActions(ref).loadSampleDataset();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sample runs, routes & shoes loaded.')),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingSample = false);
    }
  }

  Future<void> _importGpxActivity() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['gpx', 'xml'],
      );
      if (files.isEmpty) return;
      final bytes = await files.first.readAsBytes();
      final xml = utf8.decode(bytes);
      final settings = ref.read(settingsProvider);
      final act = GpxService.importActivityGpx(
        xml,
        fallbackTitle: files.first.name.replaceAll('.gpx', ''),
        weightKg: settings.weightKg,
        shoeId: settings.defaultShoeId,
      );
      await ref.read(activitiesProvider.notifier).save(act);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Imported GPX run: ${act.title}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('GPX import failed: $e')),
        );
      }
    }
  }

  void _openAddSheet() {
    final p = KadenPalette.of(context);
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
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
              ListTile(
                leading: const Icon(
                  Icons.radio_button_checked,
                  color: KadenColors.primaryOrange,
                ),
                title: const Text('Start Live GPS Workout'),
                subtitle: const Text('Open Workout hub to record'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  ref.read(selectedTabProvider.notifier).select(2);
                },
              ),
              ListTile(
                leading: Icon(Icons.upload_file_rounded, color: p.textPrimary),
                title: const Text('Import .gpx Activity'),
                subtitle: const Text('Load a track from watch or file'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _importGpxActivity();
                },
              ),
              ListTile(
                leading: Icon(Icons.auto_graph_rounded, color: p.textPrimary),
                title: const Text('Load Sample Dataset'),
                subtitle: const Text('Preview feed, charts, and routes'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _loadSample();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openSearchDialog() {
    final ctrl = TextEditingController(text: _searchQuery);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Search Activities'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Title, sport, or notes...',
            prefixIcon: Icon(Icons.search_rounded),
          ),
          onSubmitted: (v) {
            setState(() => _searchQuery = v.trim());
            Navigator.of(ctx).pop();
          },
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() => _searchQuery = '');
              Navigator.of(ctx).pop();
            },
            child: const Text('Clear'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() => _searchQuery = ctrl.text.trim());
              Navigator.of(ctx).pop();
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    ).then((_) => ctrl.dispose());
  }

  void _openSettings() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const SettingsSheet(),
    );
  }

  void _openYearInSport() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const YearInSportSheet(),
    );
  }

  Future<void> _shareStreak(StreakInfo streak) async {
    final weeks = streak.currentStreakWeeks;
    final label = weeks == 1 ? '1 Week' : '$weeks Weeks';
    try {
      await SharePlus.instance.share(
        ShareParams(
          text:
              'My Kaden running streak: $label (${streak.runsThisWeek} runs this week)!',
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Streak: $label (${streak.runsThisWeek} runs)')),
        );
      }
    }
  }

  List<Activity> _applyFilter(List<Activity> all) {
    final byType = switch (_filter) {
      _FeedFilter.all => all,
      _FeedFilter.runs =>
        all.where((a) => a.type == ActivityType.run).toList(),
      _FeedFilter.trails =>
        all.where((a) => a.type == ActivityType.trail).toList(),
      _FeedFilter.rides =>
        all.where((a) => a.type == ActivityType.ride).toList(),
      _FeedFilter.prs => all.where((a) => a.hasPr).toList(),
    };
    if (_searchQuery.isEmpty) return byType;
    final q = _searchQuery.toLowerCase();
    return byType
        .where(
          (a) =>
              a.title.toLowerCase().contains(q) ||
              a.notes.toLowerCase().contains(q) ||
              a.type.label.toLowerCase().contains(q),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final p = KadenPalette.of(context);
    final activities = ref.watch(activitiesProvider);
    final shoes = ref.watch(shoesProvider);
    final settings = ref.watch(settingsProvider);
    final shoeNames = {for (final s in shoes) s.id: '${s.brand} ${s.name}'.trim()};
    final filtered = _applyFilter(activities);
    final streak = AnalyticsEngine.computeStreakInfo(activities);
    final year = DateTime.now().year;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.asset(
                'assets/icon/kaden_icon.png',
                width: 24,
                height: 24,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'KADEN',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.6,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Import or Log',
            onPressed: _openAddSheet,
            icon: const Icon(Icons.add_rounded, size: 25),
          ),
          IconButton(
            tooltip: 'Search',
            onPressed: _openSearchDialog,
            icon: Icon(
              _searchQuery.isEmpty
                  ? Icons.search_rounded
                  : Icons.manage_search_rounded,
              color: _searchQuery.isEmpty
                  ? p.textPrimary
                  : KadenColors.primaryOrange,
            ),
          ),
          IconButton(
            tooltip: 'Settings',
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_outlined, size: 22),
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          // Top "Your streak" section + Year In Sport banner + Filter chips
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              KadenSpacing.screenH,
              14,
              KadenSpacing.screenH,
              0,
            ),
            sliver: SliverList.list(
              children: [
                _buildStreakCard(p, streak),
                const SizedBox(height: 12),
                _buildYearInSportBanner(p, year),
                const SizedBox(height: 12),
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _chip('All', _FeedFilter.all),
                      const SizedBox(width: 8),
                      _chip('Runs', _FeedFilter.runs),
                      const SizedBox(width: 8),
                      _chip('Trails', _FeedFilter.trails),
                      const SizedBox(width: 8),
                      _chip('Rides', _FeedFilter.rides),
                      const SizedBox(width: 8),
                      _chip('PRs', _FeedFilter.prs),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
          if (activities.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                KadenSpacing.screenH,
                0,
                KadenSpacing.screenH,
                28,
              ),
              sliver: SliverToBoxAdapter(child: _buildEmptyState(p)),
            )
          else if (filtered.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Center(
                  child: Text(
                    'No activities match this filter yet.',
                    style: KadenTypography.bodyMuted(p.textSecondary),
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                KadenSpacing.screenH,
                0,
                KadenSpacing.screenH,
                24,
              ),
              sliver: SliverList.separated(
                itemCount: filtered.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final act = filtered[index];
                  return ActivityCard(
                    activity: act,
                    unit: settings.unit,
                    athleteName: settings.displayName,
                    athleteInitials: settings.avatarInitials,
                    athleteAvatarColor: Color(settings.avatarColorValue),
                    shoeName: act.shoeId != null ? shoeNames[act.shoeId!] : null,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              ActivityDetailScreen(activityId: act.id),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStreakCard(KadenPalette p, StreakInfo streak) {
    final weeks = streak.currentStreakWeeks;
    final weekLabel = weeks == 1 ? '1 Week' : '$weeks Weeks';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: KadenSpacing.flatCard(p),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Your streak',
                  style: KadenTypography.sectionTitle(p.textPrimary),
                ),
              ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => _shareStreak(streak),
                child: const Text(
                  'Share',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              // Flame icon + streak week count
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.local_fire_department_rounded,
                    color: KadenColors.primaryOrange,
                    size: 28,
                  ),
                  Text(
                    weekLabel,
                    style: KadenTypography.tabular(
                      TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 10),
              // 7-day horizontal strip (M T W T F S S)
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final day in streak.weekDays)
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              day.dayLetter,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: day.isToday
                                    ? p.textPrimary
                                    : p.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Container(
                              width: 28,
                              height: 28,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: day.hasRun
                                    ? (p.isDark ? Colors.white : p.textPrimary)
                                    : Colors.transparent,
                                shape: BoxShape.circle,
                                border: day.isToday && !day.hasRun
                                    ? Border.all(
                                        color: p.textPrimary,
                                        width: 1.8,
                                      )
                                    : null,
                              ),
                              child: day.hasRun
                                  ? Icon(
                                      Icons.directions_run_rounded,
                                      size: 16,
                                      color: p.isDark
                                          ? Colors.black
                                          : Colors.white,
                                    )
                                  : Text(
                                      '${day.dayNumber}',
                                      style: KadenTypography.tabular(
                                        TextStyle(
                                          fontSize: 11,
                                          fontWeight: day.isToday
                                              ? FontWeight.w800
                                              : FontWeight.w500,
                                          color: day.isToday
                                              ? p.textPrimary
                                              : p.textSecondary,
                                        ),
                                      ),
                                    ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildYearInSportBanner(KadenPalette p, int year) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const Key('year_in_sport_banner'),
        borderRadius: BorderRadius.circular(16),
        onTap: _openYearInSport,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: p.isDark
                  ? const [Color(0xFF1F1614), Color(0xFF1A1624)]
                  : const [Color(0xFFFFF4EE), Color(0xFFF3EEFF)],
            ),
            border: Border.all(
              color: KadenColors.primaryOrange.withValues(alpha: 0.45),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: KadenColors.primaryOrange.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  size: 18,
                  color: KadenColors.primaryOrange,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'See your Year In Sport',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: p.textPrimary,
                      ),
                    ),
                    Text(
                      'View your $year Recap · 100% Free',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: p.textSecondary),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, _FeedFilter value) {
    final selected = _filter == value;
    final p = KadenPalette.of(context);
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: selected ? Colors.white : p.textPrimary,
        ),
      ),
      selected: selected,
      showCheckmark: false,
      selectedColor: KadenColors.primaryOrange,
      backgroundColor: p.surface,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      visualDensity: VisualDensity.compact,
      side: BorderSide(
        color: selected ? KadenColors.primaryOrange : p.border,
        width: 1,
      ),
      onSelected: (_) => setState(() => _filter = value),
    );
  }

  Widget _buildEmptyState(KadenPalette p) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: KadenSpacing.flatCard(p),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: p.accentSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.directions_run_rounded,
              color: KadenColors.primaryOrange,
              size: 28,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'No runs logged yet',
            style: KadenTypography.cardTitle(p.textPrimary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'Record your first real GPS workout or load sample data to explore Kaden.',
            style: KadenTypography.bodyMuted(p.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () =>
                  ref.read(selectedTabProvider.notifier).select(2),
              icon: const Icon(Icons.play_arrow_rounded, size: 20),
              label: const Text('Start a Workout'),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _loadingSample ? null : _loadSample,
              icon: _loadingSample
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_graph_rounded, size: 18),
              label: const Text('Load Sample Run'),
            ),
          ),
        ],
      ),
    );
  }
}
