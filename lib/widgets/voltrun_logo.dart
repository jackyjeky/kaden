import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';

/// Custom-painted 180-degree rotated Strava-inspired twin-chevron `V` emblem.
class VoltRunLogo extends StatelessWidget {
  final double size;
  final bool showContainer;
  final Color? primaryColor;
  final Color? secondaryColor;

  const VoltRunLogo({
    super.key,
    this.size = 32,
    this.showContainer = true,
    this.primaryColor,
    this.secondaryColor,
  });

  @override
  Widget build(BuildContext context) {
    final mark = CustomPaint(
      size: Size.square(showContainer ? size * 0.72 : size),
      painter: _VoltRunMarkPainter(
        primary: primaryColor ?? AppColors.volt,
        secondary: secondaryColor ?? AppColors.voltMuted,
      ),
    );
    if (!showContainer) return mark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF0D0F12),
        borderRadius: BorderRadius.circular(size * 0.24),
        border: Border.all(
          color: AppColors.volt.withValues(alpha: 0.28),
          width: 1,
        ),
      ),
      alignment: Alignment.center,
      child: mark,
    );
  }
}

class _VoltRunMarkPainter extends CustomPainter {
  final Color primary;
  final Color secondary;

  const _VoltRunMarkPainter({
    required this.primary,
    required this.secondary,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 512.0;
    final sy = size.height / 512.0;

    Path poly(List<Offset> pts) {
      final path = Path()..moveTo(pts.first.dx * sx, pts.first.dy * sy);
      for (int i = 1; i < pts.length; i++) {
        path.lineTo(pts[i].dx * sx, pts[i].dy * sy);
      }
      return path..close();
    }

    // Secondary nested counter-chevron facet (depth shading)
    final inner = poly(const [
      Offset(200, 108),
      Offset(256, 214),
      Offset(312, 108),
      Offset(270, 108),
      Offset(256, 136),
      Offset(242, 108),
    ]);
    // Dynamic offset inverted shadow chevron
    final shadow = poly(const [
      Offset(276, 272),
      Offset(332, 378),
      Offset(416, 220),
      Offset(372, 220),
      Offset(332, 296),
      Offset(298, 232),
    ]);
    // Primary bold downward V-chevron
    final main = poly(const [
      Offset(96, 108),
      Offset(256, 404),
      Offset(416, 108),
      Offset(334, 108),
      Offset(256, 256),
      Offset(178, 108),
    ]);

    canvas.drawPath(inner, Paint()..color = secondary..isAntiAlias = true);
    canvas.drawPath(
      shadow,
      Paint()
        ..color = secondary.withValues(alpha: 0.9)
        ..isAntiAlias = true,
    );
    canvas.drawPath(main, Paint()..color = primary..isAntiAlias = true);
  }

  @override
  bool shouldRepaint(covariant _VoltRunMarkPainter oldDelegate) =>
      oldDelegate.primary != primary || oldDelegate.secondary != secondary;
}

class VoltRunWordmark extends StatelessWidget {
  final double logoSize;
  final bool showProBadge;

  const VoltRunWordmark({
    super.key,
    this.logoSize = 28,
    this.showProBadge = true,
  });

  @override
  Widget build(BuildContext context) {
    final p = VoltPalette.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        VoltRunLogo(size: logoSize),
        const SizedBox(width: 8),
        Text(
          'VOLTRUN',
          style: TextStyle(
            fontSize: logoSize * 0.62,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.1,
            color: p.textPrimary,
          ),
        ),
        if (showProBadge) ...[
          const SizedBox(width: 6),
          const VoltRunProBadge(compact: true),
        ],
      ],
    );
  }
}

/// Subtle animated light-sweep Pro badge.
class VoltRunProBadge extends StatefulWidget {
  final bool compact;
  final String label;

  const VoltRunProBadge({
    super.key,
    this.compact = false,
    this.label = 'PRO',
  });

  @override
  State<VoltRunProBadge> createState() => _VoltRunProBadgeState();
}

class _VoltRunProBadgeState extends State<VoltRunProBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final stop = _ctrl.value;
        return Container(
          padding: EdgeInsets.symmetric(
            horizontal: widget.compact ? 6 : 10,
            vertical: widget.compact ? 2 : 4,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LinearGradient(
              begin: Alignment(-1.5 + stop * 3.0, -0.5),
              end: Alignment(-0.5 + stop * 3.0, 0.5),
              colors: const [
                Color(0xFF8AD800),
                Color(0xFFE7FF80),
                Color(0xFFC8FF00),
                Color(0xFF8AD800),
              ],
            ),
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              color: const Color(0xFF0B0D10),
              fontSize: widget.compact ? 9.5 : 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.9,
              height: 1.1,
            ),
          ),
        );
      },
    );
  }
}

class AthleteAvatar extends StatelessWidget {
  final String initials;
  final int colorHex;
  final double size;
  final bool showProRing;

  const AthleteAvatar({
    super.key,
    required this.initials,
    required this.colorHex,
    this.size = 40,
    this.showProRing = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = Color(colorHex);
    final isBright = color.computeLuminance() > 0.55;
    final inner = Container(
      width: showProRing ? size - 5 : size,
      height: showProRing ? size - 5 : size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        initials.length > 2 ? initials.substring(0, 2) : initials,
        style: TextStyle(
          color: isBright ? const Color(0xFF0B0D10) : Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: size * 0.34,
          letterSpacing: -0.3,
        ),
      ),
    );
    if (!showProRing) return inner;
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [AppColors.volt, AppColors.voltDeep],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          color: VoltPalette.of(context).card,
          shape: BoxShape.circle,
        ),
        child: inner,
      ),
    );
  }
}
