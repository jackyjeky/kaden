import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../models/analytics.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

class FitnessFreshnessChart extends StatefulWidget {
  final List<FitnessDayPoint> series;

  const FitnessFreshnessChart({super.key, required this.series});

  @override
  State<FitnessFreshnessChart> createState() => _FitnessFreshnessChartState();
}

class _FitnessFreshnessChartState extends State<FitnessFreshnessChart> {
  int _rangeDays = 90;
  int? _selectedIdx;

  List<FitnessDayPoint> get _slice {
    if (widget.series.length <= _rangeDays) return widget.series;
    return widget.series.sublist(widget.series.length - _rangeDays);
  }

  @override
  Widget build(BuildContext context) {
    final p = VoltPalette.of(context);
    final data = _slice;
    if (data.isEmpty) return const SizedBox.shrink();
    final idx = (_selectedIdx != null && _selectedIdx! < data.length)
        ? _selectedIdx!
        : data.length - 1;
    final pt = data[idx];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Fitness & Freshness',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ),
              _rangeChip('1M', 30),
              const SizedBox(width: 4),
              _rangeChip('3M', 90),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _statPill('Fitness (CTL)', pt.fitnessCtl.toStringAsFixed(0), p.accent),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _statPill('Fatigue (ATL)', pt.fatigueAtl.toStringAsFixed(0), AppColors.coral),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _statPill(
                  'Form (TSB)',
                  '${pt.formTsb >= 0 ? '+' : ''}${pt.formTsb.toStringAsFixed(0)}',
                  AppColors.cyan,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            DateFormat('MMM d, y').format(pt.date),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) => GestureDetector(
              onHorizontalDragUpdate: (d) {
                final ratio =
                    (d.localPosition.dx / math.max(constraints.maxWidth, 1))
                        .clamp(0.0, 1.0);
                setState(() => _selectedIdx = (ratio * (data.length - 1)).round());
              },
              onTapDown: (d) {
                final ratio =
                    (d.localPosition.dx / math.max(constraints.maxWidth, 1))
                        .clamp(0.0, 1.0);
                setState(() => _selectedIdx = (ratio * (data.length - 1)).round());
              },
              child: SizedBox(
                height: 150,
                width: double.infinity,
                child: CustomPaint(
                  painter: _FitnessChartPainter(
                    data: data,
                    selectedIndex: idx,
                    accent: p.accent,
                    border: p.border,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statPill(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11, color: VoltPalette.of(context).textSecondary),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTheme.tabular(
            TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: color),
          ),
        ),
      ],
    );
  }

  Widget _rangeChip(String label, int days) {
    final p = VoltPalette.of(context);
    final active = _rangeDays == days;
    return InkWell(
      onTap: () => setState(() {
        _rangeDays = days;
        _selectedIdx = null;
      }),
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: active ? p.accentFill : p.elevated,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? p.accentFill : p.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: active ? p.onAccentFill : p.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _FitnessChartPainter extends CustomPainter {
  final List<FitnessDayPoint> data;
  final int selectedIndex;
  final Color accent;
  final Color border;

  const _FitnessChartPainter({
    required this.data,
    required this.selectedIndex,
    required this.accent,
    required this.border,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2) return;
    double minVal = 0;
    double maxVal = 20;
    for (final d in data) {
      minVal = math.min(minVal, d.formTsb);
      maxVal = math.max(maxVal, math.max(d.fitnessCtl, d.fatigueAtl));
    }
    maxVal += 8;
    minVal -= 6;
    final span = math.max(maxVal - minVal, 1.0);

    double xAt(int i) => (i / (data.length - 1)) * size.width;
    double yAt(double v) => size.height - ((v - minVal) / span) * (size.height - 16) - 8;

    // Zero line
    final zeroY = yAt(0);
    canvas.drawLine(
      Offset(0, zeroY),
      Offset(size.width, zeroY),
      Paint()
        ..color = border
        ..strokeWidth = 1,
    );

    // Fitness area + line
    final area = Path()..moveTo(xAt(0), size.height);
    final ctlPath = Path();
    final atlPath = Path();
    final tsbPath = Path();
    for (int i = 0; i < data.length; i++) {
      final x = xAt(i);
      final yc = yAt(data[i].fitnessCtl);
      final ya = yAt(data[i].fatigueAtl);
      final yt = yAt(data[i].formTsb);
      area.lineTo(x, yc);
      if (i == 0) {
        ctlPath.moveTo(x, yc);
        atlPath.moveTo(x, ya);
        tsbPath.moveTo(x, yt);
      } else {
        ctlPath.lineTo(x, yc);
        atlPath.lineTo(x, ya);
        tsbPath.lineTo(x, yt);
      }
    }
    area
      ..lineTo(xAt(data.length - 1), size.height)
      ..close();

    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accent.withValues(alpha: 0.30),
            accent.withValues(alpha: 0.02),
          ],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      tsbPath,
      Paint()
        ..color = AppColors.cyan
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.drawPath(
      atlPath,
      Paint()
        ..color = AppColors.coral
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    canvas.drawPath(
      ctlPath,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );

    final sx = xAt(selectedIndex);
    canvas.drawLine(
      Offset(sx, 0),
      Offset(sx, size.height),
      Paint()
        ..color = accent.withValues(alpha: 0.65)
        ..strokeWidth = 1.2,
    );
    canvas.drawCircle(
      Offset(sx, yAt(data[selectedIndex].fitnessCtl)),
      4.5,
      Paint()..color = accent,
    );
  }

  @override
  bool shouldRepaint(covariant _FitnessChartPainter oldDelegate) =>
      oldDelegate.data != data || oldDelegate.selectedIndex != selectedIndex;
}
