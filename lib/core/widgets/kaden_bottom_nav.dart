import 'package:material_ui/material_ui.dart';
import '../theme/kaden_colors.dart';

/// Modern Strava-inspired 4-tab bottom navigation bar: Home, Maps, Workout, You.
/// Active tab displays a rounded `#242428` pill capsule behind the `#FC4C02` icon
/// with crisp white text underneath (in dark mode).
class KadenBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const KadenBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const _items = <(IconData, IconData, String)>[
    (Icons.home_outlined, Icons.home_rounded, 'Home'),
    (Icons.map_outlined, Icons.location_on_rounded, 'Maps'),
    (Icons.radio_button_checked_outlined, Icons.radio_button_checked, 'Workout'),
    (Icons.account_circle_outlined, Icons.account_circle_rounded, 'You'),
  ];

  @override
  Widget build(BuildContext context) {
    final p = KadenPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.isDark ? KadenColors.darkScaffold : p.surface,
        border: Border(top: BorderSide(color: p.border, width: 0.8)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: List.generate(_items.length, (i) {
              final selected = i == currentIndex;
              final (icon, activeIcon, label) = _items[i];
              final iconColor =
                  selected ? KadenColors.primaryOrange : p.textSecondary;
              final labelColor = selected ? p.textPrimary : p.textSecondary;
              return Expanded(
                child: InkWell(
                  key: Key('nav_tab_${label.toLowerCase()}'),
                  onTap: () => onTap(i),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: selected ? p.navPill : Colors.transparent,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Icon(
                          selected ? activeIcon : icon,
                          color: iconColor,
                          size: 22,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color: labelColor,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
