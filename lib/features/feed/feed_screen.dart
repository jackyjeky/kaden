import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/models/activity.dart';
import '../../core/providers/kaden_providers.dart';
import '../../core/theme/kaden_colors.dart';
import '../../core/theme/kaden_theme.dart';
import '../../core/theme/kaden_typography.dart';
import '../../core/widgets/activity_card.dart';
import '../activity_detail/activity_detail_screen.dart';

enum _FeedFilter { all, runs, trails, prs }

class FeedScreen extends ConsumerStatefulWidget {
  const FeedScreen({super.key});

  @override
  ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen> {
  _FeedFilter _filter = _FeedFilter.all;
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

  List<Activity> _applyFilter(List<Activity> all) {
    return switch (_filter) {
      _FeedFilter.all => all,
      _FeedFilter.runs =>
        all.where((a) => a.type == ActivityType.run).toList(),
      _FeedFilter.trails =>
        all.where((a) => a.type == ActivityType.trail).toList(),
      _FeedFilter.prs => all.where((a) => a.hasPr).toList(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final p = KadenPalette.of(context);
    final activities = ref.watch(activitiesProvider);
    final shoes = ref.watch(shoesProvider);
    final settings = ref.watch(settingsProvider);
    final shoeNames = {for (final s in shoes) s.id: '${s.brand} ${s.name}'.trim()};
    final filtered = _applyFilter(activities);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.asset(
                'assets/icon/kaden_icon.png',
                width: 26,
                height: 26,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 9),
            const Text(
              'KADEN',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.4,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Record Run',
            onPressed: () => ref.read(selectedTabProvider.notifier).select(2),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: KadenSpacing.screenH,
                vertical: 8,
              ),
              children: [
                _chip('All', _FeedFilter.all),
                const SizedBox(width: 8),
                _chip('Runs', _FeedFilter.runs),
                const SizedBox(width: 8),
                _chip('Trails', _FeedFilter.trails),
                const SizedBox(width: 8),
                _chip('PRs', _FeedFilter.prs),
              ],
            ),
          ),
          Expanded(
            child: activities.isEmpty
                ? _buildEmptyState(p)
                : filtered.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'No activities match this filter yet.',
                            style: KadenTypography.bodyMuted(p.textSecondary),
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          KadenSpacing.screenH,
                          4,
                          KadenSpacing.screenH,
                          20,
                        ),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: KadenSpacing.sectionGap),
                        itemBuilder: (context, index) {
                          final act = filtered[index];
                          return ActivityCard(
                            activity: act,
                            unit: settings.unit,
                            shoeName: act.shoeId != null
                                ? shoeNames[act.shoeId!]
                                : null,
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

  Widget _chip(String label, _FeedFilter value) {
    final selected = _filter == value;
    final p = KadenPalette.of(context);
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: selected ? Colors.white : p.textPrimary,
        ),
      ),
      selected: selected,
      showCheckmark: false,
      selectedColor: KadenColors.primaryOrange,
      backgroundColor: p.surface,
      side: BorderSide(
        color: selected ? KadenColors.primaryOrange : p.border,
        width: 1,
      ),
      onSelected: (_) => setState(() => _filter = value),
    );
  }

  Widget _buildEmptyState(KadenPalette p) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: KadenSpacing.flatCard(p),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: p.accentSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.directions_run_rounded,
                  color: KadenColors.primaryOrange,
                  size: 30,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'No runs logged yet',
                style: KadenTypography.cardTitle(p.textPrimary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Track your first offline GPS run with unlocked pace, GAP, splits, and share cards — zero account required.',
                style: KadenTypography.bodyMuted(p.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () =>
                      ref.read(selectedTabProvider.notifier).select(2),
                  icon: const Icon(Icons.radio_button_checked, size: 18),
                  label: const Text('Start a Run'),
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
        ),
      ),
    );
  }
}
