import 'package:material_ui/material_ui.dart';
import '../theme/kaden_colors.dart';

/// Clean 4-tab flat bottom navigation bar for Kaden (Feed, Maps, Record, You).
class KadenBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const KadenBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const _items = <(IconData, IconData, String)>[
    (Icons.home_outlined, Icons.home_rounded, 'Feed'),
    (Icons.map_outlined, Icons.map_rounded, 'Maps'),
    (Icons.radio_button_checked_outlined, Icons.radio_button_checked, 'Record'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'You'),
  ];

  @override
  Widget build(BuildContext context) {
    final p = KadenPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.border, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: List.generate(_items.length, (i) {
              final selected = i == currentIndex;
              final (icon, activeIcon, label) = _items[i];
              final color = selected ? KadenColors.primaryOrange : p.textSecondary;
              return Expanded(
                child: InkWell(
                  key: Key('nav_tab_${label.toLowerCase()}'),
                  onTap: () => onTap(i),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(selected ? activeIcon : icon, color: color, size: 23),
                      const SizedBox(height: 3),
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color: color,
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
