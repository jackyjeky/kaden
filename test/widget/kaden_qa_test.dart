import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kaden/app.dart';
import 'package:kaden/core/database/kaden_database.dart';
import 'package:kaden/core/providers/kaden_providers.dart';
import 'package:kaden/core/widgets/activity_card.dart';
import 'package:kaden/core/widgets/share_card_widget.dart';
import 'package:kaden/core/widgets/split_bar_row.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pumpFrames(WidgetTester tester, [int count = 8]) async {
  for (int i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  Future<ProviderContainer> mountKaden(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final repo = InMemoryKadenRepository();
    await repo.init();
    final container = ProviderContainer(
      overrides: [
        repositoryProvider.overrideWithValue(repo),
        useOfflineTestTilesProvider.overrideWithValue(true),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const KadenApp(),
      ),
    );
    await _pumpFrames(tester);
    return container;
  }

  group('Kaden Widget QA Suite (360x780)', () {
    testWidgets(
      'switches across all 4 tabs in Dark Mode and Light Mode with zero overflows',
      (tester) async {
        final errors = <FlutterErrorDetails>[];
        final prevHandler = FlutterError.onError;
        FlutterError.onError = (details) {
          errors.add(details);
          prevHandler?.call(details);
        };
        addTearDown(() => FlutterError.onError = prevHandler);

        await mountKaden(tester);

        // Dark Mode sweep across all 4 tabs
        for (final key in [
          'nav_tab_feed',
          'nav_tab_maps',
          'nav_tab_record',
          'nav_tab_you',
        ]) {
          await tester.tap(find.byKey(Key(key)));
          await _pumpFrames(tester);
        }

        // Toggle to Light Mode inside Settings
        await tester.tap(find.byKey(const Key('settings_button')));
        await _pumpFrames(tester);
        await tester.tap(find.text('Light'));
        await _pumpFrames(tester);
        // Close settings sheet
        await tester.tapAt(const Offset(180, 40));
        await _pumpFrames(tester);

        // Light Mode sweep across all 4 tabs
        for (final key in [
          'nav_tab_feed',
          'nav_tab_maps',
          'nav_tab_record',
          'nav_tab_you',
        ]) {
          await tester.tap(find.byKey(Key(key)));
          await _pumpFrames(tester);
        }

        expect(errors, isEmpty,
            reason: errors.map((e) => e.exceptionAsString()).join('\n'));
      },
    );

    testWidgets(
      'Load Sample Run populates Feed, Activity Detail, Splits, Charts & Share Card',
      (tester) async {
        await mountKaden(tester);

        // Open You -> Settings -> Load Sample Run
        await tester.tap(find.byKey(const Key('nav_tab_you')));
        await _pumpFrames(tester);
        await tester.tap(find.byKey(const Key('settings_button')));
        await _pumpFrames(tester);
        await tester.ensureVisible(
          find.byKey(const Key('load_sample_run_button')),
        );
        await tester.tap(find.byKey(const Key('load_sample_run_button')));
        await _pumpFrames(tester, 12);
        // Dismiss Settings sheet
        await tester.tapAt(const Offset(180, 40));
        await _pumpFrames(tester);

        // Verify Feed displays ActivityCards
        await tester.tap(find.byKey(const Key('nav_tab_feed')));
        await _pumpFrames(tester);
        expect(find.byType(ActivityCard), findsWidgets);
        expect(find.text('GBK Threshold 5K'), findsOneWidget);

        // Open Activity Detail
        await tester.tap(find.text('GBK Threshold 5K'));
        await _pumpFrames(tester, 10);
        expect(find.text('GAP'), findsOneWidget);
        expect(find.byType(SplitBarRow), findsWidgets);

        // Scroll down to verify Elevation Profile and Pace Curve render cleanly
        await tester.drag(
          find.byType(CustomScrollView).first,
          const Offset(0, -650),
        );
        await _pumpFrames(tester);
        expect(find.text('Elevation Profile'), findsOneWidget);
        expect(find.text('Pace Curve'), findsOneWidget);

        // Scroll back up and open Share Card sheet (Dark Card + Transparent Sticker)
        await tester.drag(
          find.byType(CustomScrollView).first,
          const Offset(0, 650),
        );
        await _pumpFrames(tester);
        await tester.tap(find.byKey(const Key('open_share_card_button')));
        await _pumpFrames(tester);
        expect(find.byType(ShareCardWidget), findsOneWidget);
        await tester.tap(find.byKey(const Key('share_mode_sticker')));
        await _pumpFrames(tester);
        expect(find.text('KADEN'), findsWidgets);
      },
    );

    testWidgets(
      'Record screen handles Start -> Pause -> Resume -> Hold-to-Stop -> Save',
      (tester) async {
        final container = await mountKaden(tester);

        await tester.tap(find.byKey(const Key('nav_tab_record')));
        await _pumpFrames(tester);

        // Enable Indoor Sim so recording works cleanly without hardware GPS
        await tester.tap(find.text('Indoor Sim'));
        await _pumpFrames(tester);

        // Start -> Pause -> Resume
        await tester.tap(find.byKey(const Key('record_start_button')));
        await _pumpFrames(tester, 6);
        expect(find.byKey(const Key('record_pause_button')), findsOneWidget);

        await tester.tap(find.byKey(const Key('record_pause_button')));
        await _pumpFrames(tester);
        expect(find.byKey(const Key('record_resume_button')), findsOneWidget);

        await tester.tap(find.byKey(const Key('record_resume_button')));
        await _pumpFrames(tester);
        expect(find.byKey(const Key('record_pause_button')), findsOneWidget);

        // Press-and-hold Stop for >900ms to open Save Run sheet
        final stopBtn = find.byKey(const Key('hold_to_stop_button'));
        final gesture = await tester.startGesture(tester.getCenter(stopBtn));
        for (int i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        await gesture.up();
        await _pumpFrames(tester);

        expect(find.byKey(const Key('save_run_confirm_button')), findsOneWidget);
        await tester.ensureVisible(
          find.byKey(const Key('save_run_confirm_button')),
        );
        await tester.tap(find.byKey(const Key('save_run_confirm_button')));
        await _pumpFrames(tester, 12);

        expect(container.read(activitiesProvider).length, 1);
      },
    );
  });
}
