import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voltrun/data/web_memory_storage.dart';
import 'package:voltrun/main.dart';
import 'package:voltrun/screens/main_shell.dart';
import 'package:voltrun/services/analytics_engine.dart';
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

  Future<void> settle(WidgetTester tester, {int ticks = 8}) async {
    for (int i = 0; i < ticks; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  testWidgets('Full Strava-style VoltRun v1.1.0 flow: Home, Kudos, Detail, Tabs, Record & Settings',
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

    // Default theme is crisp Strava Light Mode
    expect(state.flutterThemeMode, equals(ThemeMode.light));

    // Verify clean Strava Home Feed & Weekly Snapshot
    expect(find.text('Your Weekly Snapshot'), findsOneWidget);
    expect(find.text('GBK Threshold Intervals'), findsOneWidget);

    // Ensure HR zone percentages sum to exactly 100%
    final hrZones = AnalyticsEngine.computeHrZones(
      state.activities.first,
      maxHr: state.settings.maxHr,
    );
    final pctSum = hrZones.fold<int>(0, (s, z) => s + (z.percentage * 100).round());
    expect(pctSum, equals(100));

    // Tap Kudos button and confirm increment
    final initialKudos = state.activities.first.kudosCount;
    await tester.tap(find.byType(KudosButton).first);
    await settle(tester, ticks: 10);
    expect(state.activities.first.kudosCount, equals(initialKudos + 1));

    // Open Activity Detail screen
    await tester.tap(find.text('GBK Threshold Intervals'));
    await settle(tester, ticks: 10);
    expect(find.text('Performance Overview'), findsOneWidget);
    expect(find.text('Flyby'), findsOneWidget);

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
    expect(find.text('Progress Summary'), findsOneWidget);
    expect(find.text('Fitness & Freshness'), findsOneWidget);

    // Open Settings and toggle Dark mode + Imperial units
    await tester.tap(find.byTooltip('Settings'));
    await settle(tester, ticks: 10);
    expect(find.text('Appearance'), findsOneWidget);
    await tester.tap(find.text('Dark'));
    await settle(tester, ticks: 4);
    expect(state.flutterThemeMode, equals(ThemeMode.dark));
    await tester.tap(find.text('mi'));
    await settle(tester, ticks: 4);
    expect(state.units.name, equals('imperial'));

    // Back to You & open Record screen
    await tester.pageBack();
    await settle(tester, ticks: 10);
    await tester.tap(find.text('Record'));
    await settle(tester, ticks: 10);
    expect(find.text('Start'), findsOneWidget);
    expect(find.text('Routes'), findsWidgets);

    // Verify no toy simulator labels on main Record screen
    expect(find.text('GPS SIM READY'), findsNothing);
    expect(find.text('5x'), findsNothing);

    // Start, tick, pause, finish, and save
    final countBefore = state.ownActivities.length;
    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.byIcon(Icons.pause_rounded));
    await settle(tester, ticks: 5);
    expect(find.text('Finish'), findsOneWidget);

    await tester.tap(find.text('Finish'));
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
