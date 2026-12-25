import 'package:flutter_test/flutter_test.dart';
import 'package:kaden/core/database/kaden_database.dart';
import 'package:kaden/core/database/sample_data_factory.dart';
import 'package:kaden/core/models/app_settings.dart';
import 'package:kaden/core/services/gpx_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  group('GPX & Local Backup Integrity', () {
    test('GPX export -> re-import preserves coordinates, timestamps & elevation',
        () {
      final sample = SampleDataFactory.buildSampleDataset();
      final original = sample.activities.first;

      final xml = GpxService.exportActivityGpx(original);
      expect(xml, contains('creator="Kaden"'));

      final reimported = GpxService.importActivityGpx(xml);
      expect(reimported.title, original.title);
      expect(reimported.trackPoints.length, original.trackPoints.length);

      for (int i = 0; i < original.trackPoints.length; i++) {
        final a = original.trackPoints[i];
        final b = reimported.trackPoints[i];
        expect(b.lat, closeTo(a.lat, 1e-5));
        expect(b.lng, closeTo(a.lng, 1e-5));
        expect(b.elevationM, closeTo(a.elevationM, 0.2));
        expect(b.timestampSec, a.timestampSec);
      }
    });

    test('JSON backup/restore preserves full SQLite dataset atomically',
        () async {
      final sourceDb = SqliteKadenDatabase(customDbPath: inMemoryDatabasePath);
      await sourceDb.init();
      final sample = SampleDataFactory.buildSampleDataset();

      await sourceDb.saveSettings(
        const AppSettings(
          themeMode: KadenThemeMode.light,
          unit: DistanceUnit.mi,
          autoPauseEnabled: false,
          audioCuesEnabled: true,
          defaultShoeId: 'shoe_daily',
        ),
      );
      for (final s in sample.shoes) {
        await sourceDb.upsertShoe(s);
      }
      for (final r in sample.routes) {
        await sourceDb.upsertRoute(r);
      }
      for (final seg in sample.segments) {
        await sourceDb.upsertSegment(seg);
      }
      for (final a in sample.activities) {
        await sourceDb.upsertActivity(a);
      }

      final backupJson = await sourceDb.exportFullBackupJson();

      final targetDb = InMemoryKadenRepository();
      await targetDb.init();
      await targetDb.importFullBackupJson(backupJson);

      final restoredSettings = await targetDb.loadSettings();
      final restoredActs = await targetDb.loadActivities();
      final restoredShoes = await targetDb.loadShoes();
      final restoredRoutes = await targetDb.loadRoutes();
      final restoredSegments = await targetDb.loadSegments();

      expect(restoredSettings.themeMode, KadenThemeMode.light);
      expect(restoredSettings.unit, DistanceUnit.mi);
      expect(restoredSettings.autoPauseEnabled, isFalse);
      expect(restoredActs.length, sample.activities.length);
      expect(restoredShoes.length, sample.shoes.length);
      expect(restoredRoutes.length, sample.routes.length);
      expect(restoredSegments.length, sample.segments.length);
      expect(
        restoredActs.first.trackPoints.length,
        sample.activities.first.trackPoints.length,
      );
    });
  });
}
