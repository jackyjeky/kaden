import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/activity.dart';
import '../models/athlete.dart';
import '../services/analytics_engine.dart';
import '../services/formatters.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Touch-scrubbable multi-metric Strava Pro chart synced live to RouteMapWidget.
class SyncedActivityChart extends StatefulWidget {
  final Activity activity;
  final UnitSystem units;
  final int? activeIndex;
  final ValueChanged<int?>? onScrubIndexChanged;

  const SyncedActivityChart({
    super.key,
    required this.activity,
    required this.units,
    this.activeIndex,
    this.onScrubIndexChanged,
  });

  @override
  State<SyncedActivityChart> createState() => _SyncedActivityChartState();
}

class _SyncedActivityChartState extends State<SyncedActivityChart> {
  bool _showEle = true;
  bool _showPace = true;
  bool _showGap = true;
  bool _showHr = true;
  int? _localIndex;

  List<TrackPoint> get _pts => widget.activity.routePoints;

  void _updateScrub(double localX, double width) {
    if (_pts.length < 2) return;
    final ratio = (localX / math.max(width, 1.0)).clamp(0.0, 1.0);
    final idx = (ratio * (_pts.length - 1)).round().clamp(0, _pts.length - 1);
    if (idx != _localIndex) {
      setState(() => _localIndex = idx);
      widget.onScrubIndexChanged?.call(idx);
    }
  }

  List<double> _smoothSeries(List<double> values, {int radius = 5}) {
    if (values.length < 3) return values;
    return List<double>.generate(values.length, (i) {
      final start = math.max(0, i - radius);
      final end = math.min(values.length - 1, i + radius);
      double sum = 0;
      double weightSum = 0;
      for (int j = start; j <= end; j++) {
        final w = (radius + 1 - (j - i).abs()).toDouble();
        sum += values[j] * w;
        weightSum += w;
      }
      return sum / weightSum;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = VoltPalette.of(context);
    final idx = widget.activeIndex ?? _localIndex;
    final activePt = (idx != null && idx >= 0 && idx < _pts.length)
        ? _pts[idx]
        : null;

    // Derive instantaneous pace & GAP arrays, then smooth for readability
    final rawPaces = <double>[];
    final rawGaps = <double>[];
    for (int i = 0; i < _pts.length; i++) {
      if (i == 0) {
        rawPaces.add(widget.activity.avgPaceSecPerKm);
        rawGaps.add(widget.activity.gapSecPerKm);
        continue;
      }
      final prev = _pts[i - 1];
      final curr = _pts[i];
      final dist = AnalyticsEngine.distanceMeters(
        prev.lat,
        prev.lng,
        curr.lat,
        curr.lng,
      );
      final dt = math.max(1, curr.timestampSec - prev.timestampSec);
      final instPace = dist >= 1.5
          ? ((dt / dist) * 1000.0).clamp(180.0, 720.0)
          : rawPaces.last;
      final blended = rawPaces.last * 0.72 + instPace * 0.28;
      final grade = dist >= 1.5 ? (curr.elevationM - prev.elevationM) / dist : 0.0;
      rawPaces.add(blended);
      rawGaps.add(AnalyticsEngine.calculateGapSecPerKm(blended, grade));
    }
    final paces = _smoothSeries(rawPaces, radius: 5);
    final gaps = _smoothSeries(rawGaps, radius: 5);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            _metricToggle('Elevation', p.textSecondary, _showEle,
                () => setState(() => _showEle = !_showEle)),
            _metricToggle('Pace', p.accent, _showPace,
                () => setState(() => _showPace = !_showPace)),
            _metricToggle('GAP', AppColors.cyan, _showGap,
                () => setState(() => _showGap = !_showGap)),
            _metricToggle('HR', AppColors.coral, _showHr,
                () => setState(() => _showHr = !_showHr)),
          ],
        ),
        const SizedBox(height: 10),
        if (activePt != null && idx != null)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: p.elevated,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: p.accent.withValues(alpha: 0.45)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _hudItem('TIME', Formatters.duration(activePt.timestampSec), p.textPrimary),
                _hudItem('PACE', Formatters.pace(paces[idx], widget.units, withUnit: false), p.accent),
                _hudItem('GAP', Formatters.pace(gaps[idx], widget.units, withUnit: false), AppColors.cyan),
                _hudItem('ELEV', Formatters.elevation(activePt.elevationM, widget.units), p.textSecondary),
                _hudItem('HR', '${activePt.heartRate > 0 ? activePt.heartRate : widget.activity.avgHr}', AppColors.coral),
              ],
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              'Drag across the chart to sync with the map route above',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        LayoutBuilder(
          builder: (context, constraints) {
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragDown: (d) =>
                  _updateScrub(d.localPosition.dx, constraints.maxWidth),
              onHorizontalDragUpdate: (d) =>
                  _updateScrub(d.localPosition.dx, constraints.maxWidth),
              onTapDown: (d) =>
                  _updateScrub(d.localPosition.dx, constraints.maxWidth),
              onHorizontalDragEnd: (_) {
                setState(() => _localIndex = null);
                widget.onScrubIndexChanged?.call(null);
              },
              child: Container(
                height: 190,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: p.elevated.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.border),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CustomPaint(
                    painter: _SyncedChartPainter(
                      points: _pts,
                      paces: paces,
                      gaps: gaps,
                      showEle: _showEle,
                      showPace: _showPace,
                      showGap: _showGap,
                      showHr: _showHr,
                      activeIndex: idx,
                      isDark: p.isDark,
                      paceColor: p.accent,
                      borderColor: p.border,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _hudItem(String label, String value, Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
        Text(
          value,
          style: AppTheme.tabular(
            TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color),
          ),
        ),
      ],
    );
  }

  Widget _metricToggle(
    String label,
    Color color,
    bool active,
    VoidCallback onTap,
  ) {
    final p = VoltPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? color.withValues(alpha: 0.16) : p.elevated,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active ? color.withValues(alpha: 0.7) : p.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: active ? color : p.textTertiary,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: active ? p.textPrimary : p.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SyncedChartPainter extends CustomPainter {
  final List<TrackPoint> points;
  final List<double> paces;
  final List<double> gaps;
  final bool showEle;
  final bool showPace;
  final bool showGap;
  final bool showHr;
  final int? activeIndex;
  final bool isDark;
  final Color paceColor;
  final Color borderColor;

  const _SyncedChartPainter({
    required this.points,
    required this.paces,
    required this.gaps,
    required this.showEle,
    required this.showPace,
    required this.showGap,
    required this.showHr,
    required this.activeIndex,
    required this.isDark,
    required this.paceColor,
    required this.borderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    const padV = 18.0;
    const padH = 8.0;
    final w = size.width - padH * 2;
    final h = size.height - padV * 2;

    // Horizontal guide lines
    final gridPaint = Paint()
      ..color = borderColor.withValues(alpha: 0.65)
      ..strokeWidth = 0.8;
    for (int i = 1; i <= 3; i++) {
      final y = padV + h * (i / 4);
      canvas.drawLine(Offset(padH, y), Offset(size.width - padH, y), gridPaint);
    }

    double xAt(int i) => padH + (i / (points.length - 1)) * w;

    if (showEle) {
      final eles = points.map((e) => e.elevationM).toList();
      final minE = eles.reduce(math.min);
      final maxE = math.max(eles.reduce(math.max), minE + 5);
      final fill = Path()..moveTo(xAt(0), size.height);
      final stroke = Path();
      for (int i = 0; i < eles.length; i++) {
        final norm = (eles[i] - minE) / (maxE - minE);
        final y = padV + h * (1.0 - norm * 0.72);
        fill.lineTo(xAt(i), y);
        if (i == 0) {
          stroke.moveTo(xAt(i), y);
        } else {
          stroke.lineTo(xAt(i), y);
        }
      }
      fill
        ..lineTo(xAt(eles.length - 1), size.height)
        ..close();
      canvas.drawPath(
        fill,
        Paint()
          ..color = (isDark ? Colors.white : Colors.black)
              .withValues(alpha: 0.09),
      );
      canvas.drawPath(
        stroke,
        Paint()
          ..color = (isDark ? Colors.white : Colors.black)
              .withValues(alpha: 0.25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }

    void drawLine(List<double> values, Color color,
        {bool invert = false,
        bool dashed = false,
        double width = 2.2,
        double minSpan = 1.0}) {
      if (values.length < 2) return;
      final rawMin = values.reduce(math.min);
      final rawMax = values.reduce(math.max);
      final center = (rawMin + rawMax) / 2.0;
      final halfSpan = math.max((rawMax - rawMin) / 2.0, minSpan / 2.0);
      final minV = center - halfSpan;
      final maxV = center + halfSpan;
      final path = Path();
      for (int i = 0; i < values.length; i++) {
        double norm = (values[i] - minV) / (maxV - minV);
        if (invert) norm = 1.0 - norm;
        final y = padV + h * (0.9 - norm * 0.8);
        if (i == 0) {
          path.moveTo(xAt(i), y);
        } else {
          path.lineTo(xAt(i), y);
        }
      }
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      if (!dashed) {
        canvas.drawPath(path, paint);
      } else {
        for (final m in path.computeMetrics()) {
          double d = 0;
          while (d < m.length) {
            final next = math.min(d + 6, m.length);
            canvas.drawPath(m.extractPath(d, next), paint);
            d += 11;
          }
        }
      }
    }

    if (showPace) {
      drawLine(paces, paceColor, invert: true, width: 2.3, minSpan: 18.0);
    }
    if (showGap) {
      drawLine(gaps, AppColors.cyan,
          invert: true, dashed: true, width: 1.8, minSpan: 18.0);
    }
    if (showHr) {
      final hrs = points
          .map((e) => (e.heartRate > 0 ? e.heartRate : 155).toDouble())
          .toList();
      drawLine(hrs, AppColors.coral, width: 1.9);
    }

    if (activeIndex != null &&
        activeIndex! >= 0 &&
        activeIndex! < points.length) {
      final x = xAt(activeIndex!);
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        Paint()
          ..color = paceColor.withValues(alpha: 0.9)
          ..strokeWidth = 1.6,
      );
      canvas.drawCircle(
        Offset(x, padV),
        4,
        Paint()..color = paceColor,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SyncedChartPainter oldDelegate) =>
      oldDelegate.activeIndex != activeIndex ||
      oldDelegate.showEle != showEle ||
      oldDelegate.showPace != showPace ||
      oldDelegate.showGap != showGap ||
      oldDelegate.showHr != showHr;
}
