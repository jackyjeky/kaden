import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import 'groups/groups_screen.dart';
import 'home/home_screen.dart';
import 'maps/maps_screen.dart';
import 'record/record_screen.dart';
import 'you/you_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0; // 0: Home, 1: Maps, 3: Groups, 4: You (2 opens Record)

  int get _stackIndex {
    if (_index <= 1) return _index;
    return _index - 1;
  }

  void _openRecord() {
    HapticFeedback.mediumImpact();
    final state = VoltRunScope.of(context);
    final route = state.pendingTargetRoute;
    state.pendingTargetRoute = null;
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        fullscreenDialog: true,
        transitionDuration: const Duration(milliseconds: 260),
        pageBuilder: (_, _, _) => RecordScreen(targetRoute: route),
        transitionsBuilder: (_, anim, _, child) => SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
          child: child,
        ),
      ),
    );
  }

  void _selectTab(int navIdx) {
    if (navIdx == 2) {
      _openRecord();
      return;
    }
    HapticFeedback.selectionClick();
    setState(() => _index = navIdx);
    VoltRunScope.of(context).activeTabIndex = navIdx;
  }

  @override
  Widget build(BuildContext context) {
    final p = VoltPalette.of(context);
    final pages = [
      HomeScreen(
        onOpenRecord: _openRecord,
        onOpenYou: () => _selectTab(4),
      ),
      MapsScreen(onStartRouteRun: (route) {
        VoltRunScope.of(context).pendingTargetRoute = route;
        _openRecord();
      }),
      const GroupsScreen(),
      YouScreen(onOpenRecord: _openRecord),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _stackIndex,
        children: pages,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: p.card,
          border: Border(top: BorderSide(color: p.border, width: 0.75)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 58,
            child: Row(
              children: [
                _navItem(0, Icons.home_outlined, Icons.home_rounded, 'Home', p),
                _navItem(1, Icons.map_outlined, Icons.map_rounded, 'Maps', p),
                _navItem(
                  2,
                  Icons.radio_button_checked_rounded,
                  Icons.radio_button_checked_rounded,
                  'Record',
                  p,
                ),
                _navItem(3, Icons.groups_outlined, Icons.groups_rounded, 'Groups', p),
                _navItem(4, Icons.person_outline_rounded, Icons.person_rounded, 'You', p),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(
    int navIdx,
    IconData icon,
    IconData activeIcon,
    String label,
    VoltPalette p,
  ) {
    final active = _index == navIdx;
    final color = active ? p.accent : p.textSecondary;
    return Expanded(
      child: InkWell(
        onTap: () => _selectTab(navIdx),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(active ? activeIcon : icon, color: color, size: 24),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: color,
                letterSpacing: -0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
