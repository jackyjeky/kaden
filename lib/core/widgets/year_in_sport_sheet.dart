import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../models/app_settings.dart';
import '../providers/kaden_providers.dart';
import '../services/analytics_engine.dart';
import '../services/formatters.dart';
import '../theme/kaden_colors.dart';
import '../theme/kaden_theme.dart';
import '../theme/kaden_typography.dart';

/// 100% Free, Zero-Paywall local "Year In Sport" recap modal sheet.
class YearInSportSheet extends ConsumerWidget {
  const YearInSportSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = KadenPalette.of(context);
    final acts = ref.watch(activitiesProvider);
    final unit = ref.watch(settingsProvider).unit;
    final year = DateTime.now().year;
    final summary = AnalyticsEngine.computeYearInSport(acts, year: year);
    final totalDistDisplay = unit == DistanceUnit.mi
        ? summary.totalDistanceKm * 0.621371
        : summary.totalDistanceKm;
    final longestDisplay = unit == DistanceUnit.mi
        ? summary.longestRunKm * 0.621371
        : summary.longestRunKm;
    final hours = (summary.totalMovingTimeSec / 3600.0).toStringAsFixed(1);

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: p.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF2B1810), Color(0xFF1A1426)],
                ),
                border: Border.all(
                  color: KadenColors.primaryOrange.withValues(alpha: 0.55),
                  width: 1.2,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        color: KadenColors.primaryOrange,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$year YEAR IN SPORT',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                          color: KadenColors.secondaryCoral,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${totalDistDisplay.toStringAsFixed(1)} ${unit.shortLabel}',
                      style: KadenTypography.heroStat(Colors.white),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '100% local SQLite recap · zero subscription required',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.72),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _metricTile(
                    p,
                    label: 'ACTIVITIES',
                    value: '${summary.totalRuns}',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _metricTile(
                    p,
                    label: 'HOURS',
                    value: '${hours}h',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _metricTile(
                    p,
                    label: 'LONGEST',
                    value: '${longestDisplay.toStringAsFixed(1)} ${unit.shortLabel}',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _metricTile(
                    p,
                    label: 'ELEV GAIN',
                    value: KadenFormatters.elevation(
                      summary.totalElevationGainM,
                      unit,
                      signed: true,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _metricTile(
                    p,
                    label: 'ACTIVE DAYS',
                    value: '${summary.activeDays}',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _metricTile(
                    p,
                    label: 'BEST PACE',
                    value: KadenFormatters.pace(
                      summary.fastestPaceSecPerKm,
                      unit,
                      withUnit: true,
                    ),
                  ),
                ),
              ],
            ),
            if (summary.prs.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Personal Records in $year',
                style: KadenTypography.sectionTitle(p.textPrimary),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final pr in summary.prs)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: p.surfaceElevated,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: p.border),
                      ),
                      child: Text(
                        '${pr.label} · ${KadenFormatters.duration(pr.timeSec)}',
                        style: KadenTypography.tabular(
                          TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricTile(
    KadenPalette p, {
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: KadenSpacing.flatCard(p, fill: p.surfaceElevated),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: KadenTypography.statLabel(p.textSecondary)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: KadenTypography.cardStat(p.textPrimary)),
          ),
        ],
      ),
    );
  }
}
