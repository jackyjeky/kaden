import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voltrun/data/web_memory_storage.dart';
import 'package:voltrun/main.dart';
import 'package:voltrun/screens/main_shell.dart';
import 'package:voltrun/state/app_state.dart';
import 'package:voltrun/widgets/kudos_button.dart';
import 'package:voltrun/widgets/route_map_widget.dart';

void main() {
  setUp(() {
    RouteMapWidget.enableNetworkTiles = false;
  });

  Future<VoltRunState> createTestState() async {
    final state = VoltRunState(
      storage: WebMemoryStorage(useSharedPreferences: false),
    );
    await state.init();
    return state;
  }

  /// Pumps finite animation frames since VoltRunProBadge & Record pulse animate continuously.
  Future<void> settle(WidgetTester tester, {int ticks = 8}) async {
    for (int i = 0; i < ticks; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  testWidgets('Full VoltRun flow: Home feed, Kudos, Detail, Tabs, Record & Settings',
      (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final state = await createTestState();
    await tester.pumpWidget(VoltRunApp(state: state, homeOverride: const MainShell()));
    await settle(tester);

    // Verify Home Feed branding & seeded highlight run
    expect(find.text('VOLTRUN'), findsOneWidget);
    expect(find.text('GBK Threshold Intervals ⚡'), findsOneWidget);

    // Tap Kudos button and confirm state increments
    final initialKudos = state.activities.first.kudosCount;
    await tester.tap(find.byType(KudosButton).first);
    await settle(tester, ticks: 10);
    expect(state.activities.first.kudosCount, equals(initialKudos + 1));

    // Open Activity Detail screen
    await tester.tap(find.text('GBK Threshold Intervals ⚡'));
    await settle(tester, ticks: 10);
    expect(find.text('Performance Overview'), findsOneWidget);
    expect(find.text('FLYBY'), findsOneWidget);

    // Back to MainShell
    await tester.pageBack();
    await settle(tester, ticks: 10);

    // Switch to Maps tab
    await tester.tap(find.text('Maps'));
    await settle(tester);
    expect(find.text('Routes'), findsOneWidget);
    expect(find.text('Segments'), findsOneWidget);

    // Switch to Groups tab
    await tester.tap(find.text('Groups'));
    await settle(tester);
    expect(find.text('Active Challenges'), findsOneWidget);
    await tester.tap(find.text('Clubs'));
    await settle(tester);
    expect(find.text('GBK Dawn Pacers'), findsOneWidget);

    // Switch to You tab
    await tester.tap(find.text('You'));
    await settle(tester);
    expect(find.text('Fitness & Freshness'), findsOneWidget);

    // Open Settings and toggle Light mode + Imperial units
    await tester.tap(find.byTooltip('Settings'));
    await settle(tester, ticks: 10);
    await tester.tap(find.text('Light'));
    await settle(tester, ticks: 4);
    expect(state.flutterThemeMode, equals(ThemeMode.light));
    await tester.tap(find.text('mi'));
    await settle(tester, ticks: 4);
    expect(state.units.name, equals('imperial'));

    // Back to You & open Record screen
    await tester.pageBack();
    await settle(tester, ticks: 10);
    await tester.tap(find.byIcon(Icons.radio_button_checked_rounded));
    await settle(tester, ticks: 10);
    expect(find.text('START'), findsOneWidget);

    // Start Demo GPS Simulator, advance timer, pause, finish, and save
    final countBefore = state.ownActivities.length;
    await tester.tap(find.text('START'));
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.byIcon(Icons.pause_rounded));
    await settle(tester, ticks: 5);
    expect(find.text('FINISH'), findsOneWidget);

    await tester.tap(find.text('FINISH'));
    await settle(tester, ticks: 10);
    expect(find.text('Save Activity'), findsWidgets);

    final saveBtn = find.byKey(const Key('save_activity_btn'));
    await tester.scrollUntilVisible(
      saveBtn,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await settle(tester, ticks: 4);
    await tester.tap(saveBtn);
    await settle(tester, ticks: 12);

    expect(state.ownActivities.length, equals(countBefore + 1));
  });
}
