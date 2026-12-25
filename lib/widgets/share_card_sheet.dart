import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import '../models/activity.dart';
import '../models/athlete.dart';
import '../services/formatters.dart';
import '../services/gpx_tcx_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'route_map_widget.dart';
import 'voltrun_logo.dart';

Future<void> showShareCardSheet(
  BuildContext context,
  Activity activity,
  UnitSystem units,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _ShareCardSheetBody(activity: activity, units: units),
  );
}

class _ShareCardSheetBody extends StatefulWidget {
  final Activity activity;
  final UnitSystem units;
  const _ShareCardSheetBody({required this.activity, required this.units});

  @override
  State<_ShareCardSheetBody> createState() => _ShareCardSheetBodyState();
}

class _ShareCardSheetBodyState extends State<_ShareCardSheetBody> {
  int _template = 0; // 0: Carbon Volt, 1: Route Poster, 2: Transparent Overlay

  Future<void> _shareText() async {
    final a = widget.activity;
    final msg = '${a.title} · VoltRun Pro\n'
        'Distance: ${Formatters.distance(a.distanceM, widget.units)}\n'
        'Pace: ${Formatters.pace(a.avgPaceSecPerKm, widget.units)}\n'
        'Time: ${Formatters.duration(a.movingTimeSec)}\n'
        'Elev Gain: +${Formatters.elevation(a.elevationGainM, widget.units)}\n'
        'Relative Effort: ${a.relativeEffort}';
    await SharePlus.instance.share(ShareParams(text: msg, subject: a.title));
  }

  Future<void> _shareGpx() async {
    final gpx = GpxTcxService.exportActivityGpx(widget.activity);
    await SharePlus.instance.share(
      ShareParams(text: gpx, subject: '${widget.activity.title}.gpx'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = VoltPalette.of(context);
    final a = widget.activity;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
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
          const SizedBox(height: 14),
          const Row(
            children: [
              Text(
                'Share Studio',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              SizedBox(width: 8),
              VoltRunProBadge(compact: true),
            ],
          ),
          const SizedBox(height: 14),
          // Live Preview Card
          _buildPreview(a),
          const SizedBox(height: 14),
          Row(
            children: [
              _templateChip('Carbon Volt', 0),
              const SizedBox(width: 8),
              _templateChip('Route Poster', 1),
              const SizedBox(width: 8),
              _templateChip('Overlay', 2),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _shareText,
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: const Text('Share Summary'),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: _shareGpx,
                icon: const Icon(Icons.download_rounded, size: 18),
                label: const Text('GPX'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _templateChip(String label, int idx) {
    final p = VoltPalette.of(context);
    final active = _template == idx;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _template = idx),
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? AppColors.volt.withValues(alpha: 0.2) : p.elevated,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: active ? AppColors.volt : p.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: active ? p.accent : p.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPreview(Activity a) {
    final bg = switch (_template) {
      0 => const Color(0xFF0C0F14),
      1 => const Color(0xFFC8FF00),
      _ => const Color(0xFF1F2937),
    };
    final fg = _template == 1 ? const Color(0xFF0B0D10) : Colors.white;
    final sub = _template == 1
        ? const Color(0xFF0B0D10).withValues(alpha: 0.72)
        : Colors.white.withValues(alpha: 0.7);
    final routeColor = _template == 1 ? const Color(0xFF0B0D10) : AppColors.volt;

    return Container(
      height: 220,
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.volt.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              VoltRunLogo(
                size: 24,
                showContainer: _template != 1,
                primaryColor: _template == 1 ? const Color(0xFF0B0D10) : AppColors.volt,
                secondaryColor: _template == 1 ? const Color(0xFF334155) : AppColors.voltMuted,
              ),
              const SizedBox(width: 8),
              Text(
                'VOLTRUN',
                style: TextStyle(
                  color: fg,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.4,
                  fontSize: 13,
                ),
              ),
              const Spacer(),
              Text(
                a.location,
                style: TextStyle(color: sub, fontSize: 11),
              ),
            ],
          ),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        a.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: fg,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        Formatters.distance(a.distanceM, widget.units),
                        style: AppTheme.tabular(
                          TextStyle(color: routeColor, fontSize: 28, fontWeight: FontWeight.w900),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${Formatters.pace(a.avgPaceSecPerKm, widget.units)}  ·  ${Formatters.duration(a.movingTimeSec)}',
                        style: AppTheme.tabular(
                          TextStyle(color: sub, fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
                if (a.routePoints.length >= 2)
                  SizedBox(
                    width: 112,
                    height: 112,
                    child: CustomPaint(
                      painter: MiniRoutePainter(
                        points: a.routePoints,
                        color: routeColor,
                        strokeWidth: 3.8,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
