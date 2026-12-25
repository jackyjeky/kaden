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
      size: Size.square(showContainer ? size * 0.68 : size),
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

    final inner = poly(const [
      Offset(200, 108),
      Offset(256, 214),
      Offset(312, 108),
      Offset(270, 108),
      Offset(256, 136),
      Offset(242, 108),
    ]);
    final shadow = poly(const [
      Offset(276, 272),
      Offset(332, 378),
      Offset(416, 220),
      Offset(372, 220),
      Offset(332, 296),
      Offset(298, 232),
    ]);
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
    this.logoSize = 26,
    this.showProBadge = false,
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
            letterSpacing: 0.8,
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

/// Clean, understated subscriber badge (no distracting infinite shimmer).
class VoltRunProBadge extends StatelessWidget {
  final bool compact;
  final String label;

  const VoltRunProBadge({
    super.key,
    this.compact = false,
    this.label = 'PRO',
  });

  @override
  Widget build(BuildContext context) {
    final p = VoltPalette.of(context);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 9,
        vertical: compact ? 2 : 3.5,
      ),
      decoration: BoxDecoration(
        color: p.accentSoft,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: p.accent.withValues(alpha: 0.45),
          width: 0.8,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: p.accentText,
          fontSize: compact ? 9.5 : 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
          height: 1.1,
        ),
      ),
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
    this.size = 38,
    this.showProRing = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = VoltPalette.of(context);
    final raw = Color(colorHex);
    // Avoid blinding neon-yellow circles on white Light Mode feeds
    final color = (!p.isDark && raw.toARGB32() == 0xFFC8FF00)
        ? const Color(0xFF20242A)
        : raw;
    final isBright = color.computeLuminance() > 0.58;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(
          color: showProRing ? p.accent : p.border,
          width: showProRing ? 1.8 : 0.8,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initials.length > 2 ? initials.substring(0, 2) : initials,
        style: TextStyle(
          color: isBright ? const Color(0xFF111318) : Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.35,
          letterSpacing: -0.2,
        ),
      ),
    );
  }
}
