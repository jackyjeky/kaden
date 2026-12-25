import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Strava-style Kudos button with spring bounce, 8 radiating Volt micro-particles,
/// haptic feedback, and vertical odometer count transition.
class KudosButton extends StatefulWidget {
  final bool liked;
  final int count;
  final VoidCallback onTap;
  final bool compact;

  const KudosButton({
    super.key,
    required this.liked,
    required this.count,
    required this.onTap,
    this.compact = false,
  });

  @override
  State<KudosButton> createState() => _KudosButtonState();
}

class _KudosButtonState extends State<KudosButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _handleTap() {
    HapticFeedback.lightImpact();
    if (!widget.liked) {
      _ctrl.forward(from: 0);
    } else {
      _ctrl.forward(from: 0.65);
    }
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final p = VoltPalette.of(context);
    final activeColor = p.accent;
    final inactiveColor = p.textSecondary;

    return InkWell(
      onTap: _handleTap,
      borderRadius: BorderRadius.circular(999),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: widget.compact ? 8 : 12,
          vertical: widget.compact ? 6 : 8,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 28,
              height: 28,
              child: AnimatedBuilder(
                animation: _ctrl,
                builder: (context, child) {
                  final t = _ctrl.value;
                  final scale = t == 0
                      ? 1.0
                      : t < 0.3
                          ? 1.0 + (t / 0.3) * 0.38
                          : 1.38 - ((t - 0.3) / 0.7) * 0.38;
                  return Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      if (_ctrl.isAnimating && widget.liked)
                        CustomPaint(
                          size: const Size(44, 44),
                          painter: _BurstParticlesPainter(
                            progress: t,
                            color: AppColors.volt,
                          ),
                        ),
                      Transform.scale(
                        scale: scale,
                        child: child,
                      ),
                    ],
                  );
                },
                child: Icon(
                  widget.liked
                      ? Icons.thumb_up_rounded
                      : Icons.thumb_up_outlined,
                  size: 19,
                  color: widget.liked ? activeColor : inactiveColor,
                ),
              ),
            ),
            const SizedBox(width: 4),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (child, anim) => SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.55),
                  end: Offset.zero,
                ).animate(anim),
                child: FadeTransition(opacity: anim, child: child),
              ),
              child: Text(
                '${widget.count}',
                key: ValueKey<int>(widget.count),
                style: AppTheme.tabular(
                  TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: widget.liked ? activeColor : inactiveColor,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BurstParticlesPainter extends CustomPainter {
  final double progress;
  final Color color;

  const _BurstParticlesPainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final eased = Curves.easeOutCubic.transform(progress);
    final fade = (1.0 - progress).clamp(0.0, 1.0);
    final paint = Paint()
      ..color = color.withValues(alpha: fade)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.4;

    const count = 8;
    for (int i = 0; i < count; i++) {
      final angle = (i / count) * math.pi * 2 + (math.pi / 8);
      final r1 = 8.0 + eased * 12.0;
      final r2 = r1 + 4.5 * (1.0 - eased * 0.4);
      final p1 = Offset(
        center.dx + math.cos(angle) * r1,
        center.dy + math.sin(angle) * r1,
      );
      final p2 = Offset(
        center.dx + math.cos(angle) * r2,
        center.dy + math.sin(angle) * r2,
      );
      canvas.drawLine(p1, p2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _BurstParticlesPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
