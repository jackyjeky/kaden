import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:kaden/app.dart';
import 'package:kaden/core/database/kaden_database.dart';
import 'package:kaden/core/providers/kaden_providers.dart';
import 'package:kaden/core/providers/update_provider.dart';
import 'package:kaden/core/services/app_update_service.dart';
import 'package:kaden/core/services/foreground_tracker.dart';
import 'package:kaden/core/services/gps_service.dart';
import 'package:kaden/core/widgets/activity_card.dart';
import 'package:kaden/core/widgets/app_update_sheet.dart';
import 'package:kaden/core/widgets/share_card_widget.dart';
import 'package:kaden/core/widgets/split_bar_row.dart';
import 'package:material_ui/material_ui.dart';
import '../helpers/test_fixtures.dart';

class _TestUpdateClient implements UpdatePlatformClient {
  final AppUpdateInfo? latest;
  DateTime? lastCheck;
  String? dismissedTag;
  int installCalls = 0;

  _TestUpdateClient({this.latest});

  @override
  Future<InstalledAppInfo> getInstalledInfo() async => const InstalledAppInfo(
        versionName: '2.1.0',
        versionCode: 3,
        supportedAbis: ['arm64-v8a'],
      );

  @override
  Future<AppUpdateInfo?> fetchLatestRelease(List<String> supportedAbis) async =>
      latest;

  @override
  Future<String> downloadApk(
    AppUpdateInfo info,
    void Function(double progress) onProgress,
  ) async {
    onProgress(0.5);
    onProgress(1.0);
    return '/tmp/kaden_test.apk';
  }

  @override
  Future<ApkInstallResult> installApk(String filePath) async {
    installCalls++;
    return ApkInstallResult.launched;
  }

  @override
  Future<bool> openUrl(String url) async => true;

  @override
  Future<DateTime?> getLastCheckTime() async => lastCheck;

  @override
  Future<void> setLastCheckTime(DateTime time) async {
    lastCheck = time;
  }

  @override
  Future<String?> getDismissedTag() async => dismissedTag;

  @override
  Future<void> setDismissedTag(String tag) async {
    dismissedTag = tag;
  }
}

class _TestGpsClient implements GpsClient {
  final LocationPermission permission;
  final bool enabled;
  final LiveLocationFix? initialFix;
  final StreamController<LiveLocationFix> _ctrl =
      StreamController<LiveLocationFix>.broadcast();

  _TestGpsClient({
    this.enabled = true,
    this.permission = LocationPermission.whileInUse,
    this.initialFix,
  });

  @override
  Future<bool> isLocationServiceEnabled() async => enabled;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<LocationPermission> requestPermission() async => permission;

  @override
  Future<LiveLocationFix?> getLastKnownPosition() async => initialFix;

  @override
  Stream<LiveLocationFix> getPositionStream() => _ctrl.stream;

  @override
  Future<bool> openLocationSettings() async => true;

  @override
  Future<bool> openAppSettings() async => true;

  void emit(LiveLocationFix fix) => _ctrl.add(fix);

  Future<void> dispose() => _ctrl.close();
}

Future<void> _pumpFrames(WidgetTester tester, [int count = 8]) async {
  for (int i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  Future<ProviderContainer> mountKaden(
    WidgetTester tester, {
    _TestGpsClient? gpsClient,
    _TestUpdateClient? updateClient,
    bool seedData = false,
  }) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final client = gpsClient ??
        _TestGpsClient(
          initialFix: const LiveLocationFix(
            lat: -7.2575,
            lng: 112.7521,
            elevationM: 12.0,
            accuracyM: 8.0,
          ),
        );
    addTearDown(client.dispose);

    final updater = updateClient ?? _TestUpdateClient();

    final repo = InMemoryKadenRepository();
    await repo.init();
    if (seedData) {
      final dataset = TestFixtures.buildDataset();
      for (final shoe in dataset.shoes) {
        await repo.upsertShoe(shoe);
      }
      for (final route in dataset.routes) {
        await repo.upsertRoute(route);
      }
      for (final seg in dataset.segments) {
        await repo.upsertSegment(seg);
      }
      for (final act in dataset.activities) {
        await repo.upsertActivity(act);
      }
    }
    final container = ProviderContainer(
      overrides: [
        repositoryProvider.overrideWithValue(repo),
        useOfflineTestTilesProvider.overrideWithValue(true),
        gpsClientProvider.overrideWithValue(client),
        updateClientProvider.overrideWithValue(updater),
      ],
    );
    addTearDown(container.dispose);
    if (seedData) {
      await KadenDataActions.hydrateAll(container);
    }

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
      'switches across all 4 modern tabs (Home, Maps, Workout, You) in Dark & Light mode with zero overflows',
      (tester) async {
        final errors = <FlutterErrorDetails>[];
        final prevHandler = FlutterError.onError;
        FlutterError.onError = (details) {
          errors.add(details);
          prevHandler?.call(details);
        };
        addTearDown(() => FlutterError.onError = prevHandler);

        await mountKaden(tester);

        // Empty Home state offers live workout or GPX import, never sample data
        expect(find.text('Load Sample Run'), findsNothing);
        expect(find.text('Load Sample Dataset'), findsNothing);
        expect(find.text('Import .gpx Activity'), findsOneWidget);

        // Dark Mode sweep across all 4 tabs
        for (final key in [
          'nav_tab_home',
          'nav_tab_maps',
          'nav_tab_workout',
          'nav_tab_you',
        ]) {
          await tester.tap(find.byKey(Key(key)));
          await _pumpFrames(tester);
        }

        // Sweep You sub-tabs
        for (final sub in [
          'you_subtab_activities',
          'you_subtab_gallery',
          'you_subtab_more',
          'you_subtab_progress',
        ]) {
          await tester.tap(find.byKey(Key(sub)));
          await _pumpFrames(tester);
        }

        // Toggle to Light Mode inside Settings and confirm no sample button exists
        await tester.tap(find.byKey(const Key('settings_button')));
        await _pumpFrames(tester);
        expect(find.text('Load Sample Run'), findsNothing);
        expect(find.byKey(const Key('load_sample_run_button')), findsNothing);
        await tester.tap(find.text('Light'));
        await _pumpFrames(tester);
        // Close settings sheet
        await tester.tapAt(const Offset(180, 40));
        await _pumpFrames(tester);

        // Light Mode sweep across all 4 tabs
        for (final key in [
          'nav_tab_home',
          'nav_tab_maps',
          'nav_tab_workout',
          'nav_tab_you',
        ]) {
          await tester.tap(find.byKey(Key(key)));
          await _pumpFrames(tester);
        }

        expect(
          errors,
          isEmpty,
          reason: errors.map((e) => e.exceptionAsString()).join('\n'),
        );
      },
    );

    testWidgets(
      'Maps and Workout show truthful GPS Locked pill and permission banner when denied',
      (tester) async {
        final lockedClient = _TestGpsClient(
          initialFix: const LiveLocationFix(
            lat: -7.2575,
            lng: 112.7521,
            elevationM: 12,
            accuracyM: 8.2,
          ),
        );
        await mountKaden(tester, gpsClient: lockedClient);

        await tester.tap(find.byKey(const Key('nav_tab_maps')));
        await _pumpFrames(tester, 10);
        // Cached lastKnown stays truthfully in Searching GPS state
        expect(find.text('Searching GPS (±8m)'), findsOneWidget);

        // Emit a live GPS stream fix (< 30m) to lock
        lockedClient.emit(
          const LiveLocationFix(
            lat: -7.2576,
            lng: 112.7522,
            elevationM: 12,
            accuracyM: 8.2,
          ),
        );
        await _pumpFrames(tester, 6);
        expect(find.text('GPS Locked (±8m)'), findsOneWidget);

        await tester.tap(find.byKey(const Key('nav_tab_workout')));
        await _pumpFrames(tester, 10);
        expect(find.text('Structured Interval Workouts'), findsOneWidget);
        expect(find.text('GPS Locked (±8m)'), findsOneWidget);
      },
    );

    testWidgets(
      'Maps shows Permission Needed banner when GPS permission is denied',
      (tester) async {
        final deniedClient = _TestGpsClient(
          enabled: true,
          permission: LocationPermission.denied,
        );
        await mountKaden(tester, gpsClient: deniedClient);

        await tester.tap(find.byKey(const Key('nav_tab_maps')));
        await _pumpFrames(tester, 10);
        expect(find.text('Permission Needed'), findsOneWidget);
        expect(find.text('Grant GPS'), findsOneWidget);
      },
    );

    testWidgets(
      'Recorded runs populate Home, Activity Detail, Splits, Charts, Year In Sport & Share Card',
      (tester) async {
        await mountKaden(tester, seedData: true);

        // Open You -> Pro Progress screen from "See more of your progress"
        await tester.tap(find.byKey(const Key('nav_tab_you')));
        await _pumpFrames(tester);
        await tester.drag(
          find.byType(CustomScrollView).first,
          const Offset(0, -300),
        );
        await _pumpFrames(tester);
        await tester.tap(find.byKey(const Key('see_more_progress_button')));
        await _pumpFrames(tester, 10);
        expect(find.text('Pro Progress'), findsOneWidget);
        await tester.pageBack();
        await _pumpFrames(tester, 16);

        // Verify Home displays Streak, Year In Sport banner & ActivityCards
        await tester.tap(find.byKey(const Key('nav_tab_home')));
        await _pumpFrames(tester);
        expect(find.text('Your streak'), findsOneWidget);
        expect(find.text('See your Year In Sport'), findsOneWidget);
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
      'Workout Hub launches Live Cockpit and handles Start -> Pause -> Resume -> Hold-to-Stop -> Save',
      (tester) async {
        final container = await mountKaden(tester);

        await tester.tap(find.byKey(const Key('nav_tab_workout')));
        await _pumpFrames(tester);

        // Launch full-screen live GPS cockpit via Run card Start button
        await tester.tap(find.byKey(const Key('workout_start_run_btn')));
        await _pumpFrames(tester, 10);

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

    testWidgets(
      'In-app updater shows banner, opens AppUpdateSheet from Settings, and runs Download & Install with zero overflows',
      (tester) async {
        final errors = <FlutterErrorDetails>[];
        final prevHandler = FlutterError.onError;
        FlutterError.onError = (details) {
          errors.add(details);
          prevHandler?.call(details);
        };
        addTearDown(() => FlutterError.onError = prevHandler);

        final updater = _TestUpdateClient(
          latest: const AppUpdateInfo(
            latestVersion: '2.2.0',
            tagName: 'v2.2.0',
            releaseName: 'Kaden v2.2.0',
            changelog: '- Improved GPS lock speed\n- Native in-app APK updater',
            apkDownloadUrl: 'https://example.com/Kaden-v2.2.0-arm64-v8a.apk',
            apkFileName: 'Kaden-v2.2.0-arm64-v8a.apk',
            apkSizeBytes: 21 * 1024 * 1024,
            releasePageUrl:
                'https://github.com/jackyjeky/kaden/releases/tag/v2.2.0',
          ),
        );

        await mountKaden(tester, updateClient: updater);
        await _pumpFrames(tester, 8);
        expect(find.byKey(const Key('app_update_banner')), findsOneWidget);

        // Open You -> Settings -> tap update button
        await tester.tap(find.byKey(const Key('nav_tab_you')));
        await _pumpFrames(tester);
        await tester.tap(find.byKey(const Key('settings_button')));
        await _pumpFrames(tester);
        await tester.ensureVisible(
          find.byKey(const Key('check_for_updates_button')),
        );
        await _pumpFrames(tester);
        await tester.tap(find.byKey(const Key('check_for_updates_button')));
        await _pumpFrames(tester, 10);

        expect(find.byType(AppUpdateSheet), findsOneWidget);
        expect(find.text('Latest v2.2.0'), findsOneWidget);
        expect(find.textContaining('Native in-app APK updater'), findsOneWidget);

        await tester.ensureVisible(
          find.byKey(const Key('update_download_install_button')),
        );
        await tester.tap(
          find.byKey(const Key('update_download_install_button')),
        );
        await _pumpFrames(tester, 10);

        expect(updater.installCalls, 1);
        expect(errors, isEmpty,
            reason: errors.map((e) => e.exceptionAsString()).join('\n'));
      },
    );
  });
}
