import 'package:flutter_test/flutter_test.dart';
import 'package:voltrun/data/seed_data.dart';
import 'package:voltrun/services/gpx_tcx_service.dart';

void main() {
  group('GpxTcxService', () {
    test('GPX export -> re-import round-trip preserves track telemetry', () {
      final act = SeedData.buildActivities().first;
      final gpxXml = GpxTcxService.exportActivityGpx(act);
      expect(gpxXml, contains('<gpx version="1.1"'));
      expect(gpxXml, contains('<trkpt'));

      final parsed = GpxTcxService.parse(gpxXml);
      expect(parsed.title, equals(act.title));
      expect(parsed.points.length, equals(act.routePoints.length));
      expect(parsed.distanceM, greaterThan(100));
      expect(parsed.avgHr, greaterThan(100));
      expect(parsed.avgCadence, greaterThan(100));
    });

    test('built-in sample GBK Tempo GPX parses cleanly', () {
      final xml = GpxTcxService.buildSampleGbkTempoGpx();
      final parsed = GpxTcxService.parseGpx(xml);
      expect(parsed.title, contains('GBK Tempo'));
      expect(parsed.points.length, greaterThan(50));
      expect(parsed.distanceM, greaterThan(4000));
      expect(parsed.splits.isNotEmpty, isTrue);
    });

    test('TCX XML parses coordinates, elevation, HR, and cadence', () {
      const tcx = '''<?xml version="1.0" encoding="UTF-8"?>
<TrainingCenterDatabase>
  <Activities>
    <Activity Sport="Running">
      <Notes>TCX Track Session</Notes>
      <Lap>
        <Track>
          <Trackpoint>
            <Time>2026-12-25T06:00:00Z</Time>
            <Position>
              <LatitudeDegrees>-6.2186</LatitudeDegrees>
              <LongitudeDegrees>106.8020</LongitudeDegrees>
            </Position>
            <AltitudeMeters>16.0</AltitudeMeters>
            <HeartRateBpm><Value>155</Value></HeartRateBpm>
            <Cadence>88</Cadence>
          </Trackpoint>
          <Trackpoint>
            <Time>2026-12-25T06:05:00Z</Time>
            <Position>
              <LatitudeDegrees>-6.2096</LatitudeDegrees>
              <LongitudeDegrees>106.8020</LongitudeDegrees>
            </Position>
            <AltitudeMeters>22.0</AltitudeMeters>
            <HeartRateBpm><Value>168</Value></HeartRateBpm>
            <Cadence>90</Cadence>
          </Trackpoint>
        </Track>
      </Lap>
    </Activity>
  </Activities>
</TrainingCenterDatabase>''';

      final parsed = GpxTcxService.parse(tcx);
      expect(parsed.title, equals('TCX Track Session'));
      expect(parsed.points.length, equals(2));
      expect(parsed.movingTimeSec, equals(300));
      expect(parsed.avgHr, equals(162));
      expect(parsed.avgCadence, equals(178)); // doubled from 88/90 rpm
      expect(parsed.distanceM, greaterThan(950));
    });
  });
}
