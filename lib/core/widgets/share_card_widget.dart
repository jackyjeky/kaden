import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import '../models/activity.dart';
import '../models/app_settings.dart';
import '../services/formatters.dart';
import '../theme/kaden_colors.dart';
import '../theme/kaden_typography.dart';

enum ShareCardMode { darkCard, transparentSticker }

/// High-res vector route + tabular stat share card (Dark Card & Transparent Sticker).
class ShareCardWidget extends StatelessWidget {
  final Activity activity;
  final DistanceUnit unit;
  final ShareCardMode mode;

  const ShareCardWidget({
    super.key,
    required this.activity,
    required this.unit,
    required this.mode,
  });

  @override
  Widget build(BuildContext context) {
    final isTransparent = mode == ShareCardMode.transparentSticker;
    const fg = Colors.white;
    final muted = Colors.white.withValues(alpha: 0.72);

    return Container(
      width: 320,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: isTransparent ? Colors.transparent : KadenColors.darkScaffold,
        borderRadius: BorderRadius.circular(18),
        border: isTransparent
            ? null
            : Border.all(color: KadenColors.darkBorder, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: Image.asset(
                  'assets/icon/kaden_icon.png',
                  width: 22,
                  height: 22,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'KADEN',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.8,
                  color: fg,
                ),
              ),
              const Spacer(),
              Text(
                KadenFormatters.shortDate(activity.startedAt),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 132,
            width: double.infinity,
            child: CustomPaint(
              painter: _RouteVectorPainter(
                points: activity.trackPoints,
                color: KadenColors.primaryOrange,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            activity.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: fg,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _shareMetric(
                  '${KadenFormatters.distanceValue(activity.distanceM, unit)} ${unit.shortLabel}',
                  'DISTANCE',
                  fg,
                  muted,
                ),
              ),
              Expanded(
                child: _shareMetric(
                  KadenFormatters.pace(activity.avgPaceSecPerKm, unit),
                  'AVG PACE',
                  fg,
                  muted,
                ),
              ),
              Expanded(
                child: _shareMetric(
                  KadenFormatters.duration(activity.movingTimeSec),
                  'TIME',
                  fg,
                  muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _shareMetric(String value, String label, Color fg, Color muted) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: KadenTypography.tabular(
              TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: fg,
                letterSpacing: -0.4,
              ),
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
            color: muted,
          ),
        ),
      ],
    );
  }
}

class _RouteVectorPainter extends CustomPainter {
  final List<TrackPoint> points;
  final Color color;

  const _RouteVectorPainter({required this.points, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) {
      final line = Paint()
        ..color = color.withValues(alpha: 0.5)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(16, size.height * 0.6),
        Offset(size.width - 16, size.height * 0.4),
        line,
      );
      return;
    }

    double minLat = points.first.lat;
    double maxLat = points.first.lat;
    double minLng = points.first.lng;
    double maxLng = points.first.lng;
    for (final p in points) {
      minLat = math.min(minLat, p.lat);
      maxLat = math.max(maxLat, p.lat);
      minLng = math.min(minLng, p.lng);
      maxLng = math.max(maxLng, p.lng);
    }

    final spanLat = math.max(maxLat - minLat, 0.0005);
    final spanLng = math.max(maxLng - minLng, 0.0005);
    const pad = 12.0;
    final drawW = size.width - pad * 2;
    final drawH = size.height - pad * 2;
    final scale = math.min(drawW / spanLng, drawH / spanLat);
    final offsetX = pad + (drawW - spanLng * scale) / 2;
    final offsetY = pad + (drawH - spanLat * scale) / 2;

    final path = Path();
    for (int i = 0; i < points.length; i++) {
      final x = offsetX + (points[i].lng - minLng) * scale;
      final y = offsetY + (maxLat - points[i].lat) * scale;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _RouteVectorPainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.color != color;
}

/// Bottom sheet previewing and exporting Dark Card / Transparent Sticker PNGs.
class ShareCardSheet extends StatefulWidget {
  final Activity activity;
  final DistanceUnit unit;

  const ShareCardSheet({
    super.key,
    required this.activity,
    required this.unit,
  });

  @override
  State<ShareCardSheet> createState() => _ShareCardSheetState();
}

class _ShareCardSheetState extends State<ShareCardSheet> {
  final GlobalKey _boundaryKey = GlobalKey();
  ShareCardMode _mode = ShareCardMode.darkCard;
  bool _sharing = false;

  Future<void> _exportAndShare() async {
    setState(() => _sharing = true);
    try {
      final boundary = _boundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final bytes = byteData.buffer.asUint8List();
      final suffix =
          _mode == ShareCardMode.transparentSticker ? 'sticker' : 'card';
      await SharePlus.instance.share(
        ShareParams(
          text:
              '${widget.activity.title} · ${KadenFormatters.distanceWithUnit(widget.activity.distanceM, widget.unit)} · ${KadenFormatters.pace(widget.activity.avgPaceSecPerKm, widget.unit, withUnit: true)}',
          files: [
            XFile.fromData(
              bytes,
              mimeType: 'image/png',
              name: 'kaden_${suffix}_${widget.activity.id}.png',
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not share PNG: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = KadenPalette.of(context);
    final isSticker = _mode == ShareCardMode.transparentSticker;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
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
            Text('Share Run Card', style: KadenTypography.sectionTitle(p.textPrimary)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                ChoiceChip(
                  key: const Key('share_mode_dark'),
                  label: const Text('Dark Card'),
                  selected: !isSticker,
                  showCheckmark: false,
                  onSelected: (_) =>
                      setState(() => _mode = ShareCardMode.darkCard),
                ),
                ChoiceChip(
                  key: const Key('share_mode_sticker'),
                  label: const Text('Transparent Sticker'),
                  selected: isSticker,
                  showCheckmark: false,
                  onSelected: (_) =>
                      setState(() => _mode = ShareCardMode.transparentSticker),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Checkerboard preview backdrop for transparent sticker mode
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                color: isSticker ? const Color(0xFF2B2D33) : Colors.transparent,
                border: isSticker ? Border.all(color: p.border) : null,
              ),
              child: RepaintBoundary(
                key: _boundaryKey,
                child: ShareCardWidget(
                  activity: widget.activity,
                  unit: widget.unit,
                  mode: _mode,
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                key: const Key('share_png_button'),
                onPressed: _sharing ? null : _exportAndShare,
                icon: _sharing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.share_rounded, size: 18),
                label: Text(_sharing ? 'Rendering PNG...' : 'Share PNG'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
