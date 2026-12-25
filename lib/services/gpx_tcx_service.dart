import 'dart:math' as math;
import 'package:xml/xml.dart';
import '../models/activity.dart';
import '../models/athlete.dart';
import '../models/route_model.dart';
import 'analytics_engine.dart';

class ParsedTrackImport {
  final String title;
  final SportType sportType;
  final DateTime startedAt;
  final List<TrackPoint> points;
  final double distanceM;
  final int movingTimeSec;
  final double elevationGainM;
  final double elevationLossM;
  final double avgPaceSecPerKm;
  final double gapSecPerKm;
  final int avgHr;
  final int maxHr;
  final int avgCadence;
  final List<ActivitySplit> splits;

  const ParsedTrackImport({
    required this.title,
    required this.sportType,
    required this.startedAt,
    required this.points,
    required this.distanceM,
    required this.movingTimeSec,
    required this.elevationGainM,
    required this.elevationLossM,
    required this.avgPaceSecPerKm,
    required this.gapSecPerKm,
    required this.avgHr,
    required this.maxHr,
    required this.avgCadence,
    required this.splits,
  });

  Activity toActivity({
    required Athlete athlete,
    required int athleteMaxHr,
    String? titleOverride,
    String description = 'Imported via GPX/TCX file',
    String location = 'Jakarta, ID',
    String? gearId,
    List<String> matchedSegmentIds = const [],
  }) {
    final effort = AnalyticsEngine.estimateRelativeEffort(
      movingTimeSec: movingTimeSec,
      avgHr: avgHr > 0 ? avgHr : (athleteMaxHr * 0.78).round(),
      maxHr: athleteMaxHr,
    );
    return Activity(
      id: 'act_imp_${DateTime.now().microsecondsSinceEpoch}',
      athleteId: athlete.id,
      athleteName: athlete.name,
      athleteInitials: athlete.initials,
      athleteAvatarColorHex: athlete.avatarColorHex,
      athleteIsPro: athlete.isPro,
      isOwnActivity: true,
      title: titleOverride?.trim().isNotEmpty == true
          ? titleOverride!.trim()
          : title,
      description: description,
      sportType: sportType,
      runType: RunType.workout,
      startedAt: startedAt,
      location: location,
      distanceM: distanceM,
      movingTimeSec: movingTimeSec,
      elapsedTimeSec: movingTimeSec,
      elevationGainM: elevationGainM,
      elevationLossM: elevationLossM,
      avgPaceSecPerKm: avgPaceSecPerKm,
      gapSecPerKm: gapSecPerKm,
      avgHr: avgHr,
      maxHr: maxHr,
      avgCadence: avgCadence,
      relativeEffort: effort,
      perceivedExertion: 7,
      gearId: gearId,
      routePoints: points,
      splits: splits,
      matchedSegmentIds: matchedSegmentIds,
    );
  }
}

class GpxTcxService {
  /// Parses either GPX 1.1 or TCX XML content into a full [ParsedTrackImport].
  static ParsedTrackImport parse(String xmlContent, {String? fallbackName}) {
    final trimmed = xmlContent.trim();
    if (trimmed.contains('<TrainingCenterDatabase') ||
        trimmed.contains('<Trackpoint')) {
      return parseTcx(trimmed, fallbackName: fallbackName);
    }
    return parseGpx(trimmed, fallbackName: fallbackName);
  }

  static ParsedTrackImport parseGpx(String gpxXml, {String? fallbackName}) {
    final doc = XmlDocument.parse(gpxXml);
    final nameEl = doc.findAllElements('name').isNotEmpty
        ? doc.findAllElements('name').first.innerText.trim()
        : (fallbackName ?? 'Imported GPX Run');
    final trkPts = doc.findAllElements('trkpt').toList();
    if (trkPts.isEmpty) {
      throw const FormatException('No <trkpt> points found in GPX file.');
    }

    DateTime? firstTime;
    final points = <TrackPoint>[];

    for (final node in trkPts) {
      final lat = double.tryParse(node.getAttribute('lat') ?? '');
      final lng = double.tryParse(node.getAttribute('lon') ?? '');
      if (lat == null || lng == null) continue;

      final eleText = _firstChildText(node, 'ele');
      final ele = double.tryParse(eleText ?? '') ?? 0.0;

      final timeText = _firstChildText(node, 'time');
      DateTime? ptTime;
      if (timeText != null) {
        ptTime = DateTime.tryParse(timeText);
      }
      firstTime ??= ptTime ?? DateTime.now();
      final elapsedSec = ptTime != null
          ? ptTime.difference(firstTime).inSeconds.clamp(0, 86400)
          : points.length * 5;

      // Support Garmin TrackPointExtension hr/cad or plain hr/cad tags
      final hr = _extractNestedInt(node, const ['hr', 'ns3:hr', 'gpxtpx:hr']);
      final rawCad =
          _extractNestedInt(node, const ['cad', 'ns3:cad', 'gpxtpx:cad']);
      // Garmin reports running cadence as single-foot rpm (80-95); double it
      final cad = rawCad > 0 && rawCad < 115 ? rawCad * 2 : rawCad;

      points.add(
        TrackPoint(
          lat: lat,
          lng: lng,
          elevationM: ele,
          timestampSec: elapsedSec,
          heartRate: hr,
          cadence: cad,
        ),
      );
    }

    return _buildSummary(
      title: nameEl.isEmpty ? 'Imported GPX Run' : nameEl,
      startedAt: firstTime ?? DateTime.now(),
      points: points,
    );
  }

  static ParsedTrackImport parseTcx(String tcxXml, {String? fallbackName}) {
    final doc = XmlDocument.parse(tcxXml);
    final notes = doc.findAllElements('Notes');
    final title = notes.isNotEmpty && notes.first.innerText.trim().isNotEmpty
        ? notes.first.innerText.trim()
        : (fallbackName ?? 'Imported TCX Activity');

    final sportAttr = doc.findAllElements('Activity').isNotEmpty
        ? doc.findAllElements('Activity').first.getAttribute('Sport') ?? ''
        : '';
    final sport = sportAttr.toLowerCase().contains('bik')
        ? SportType.ride
        : SportType.run;

    final tpNodes = doc.findAllElements('Trackpoint').toList();
    if (tpNodes.isEmpty) {
      throw const FormatException('No <Trackpoint> entries found in TCX file.');
    }

    DateTime? firstTime;
    final points = <TrackPoint>[];

    for (final node in tpNodes) {
      final pos = node.findElements('Position').isNotEmpty
          ? node.findElements('Position').first
          : null;
      if (pos == null) continue;
      final lat = double.tryParse(_firstChildText(pos, 'LatitudeDegrees') ?? '');
      final lng =
          double.tryParse(_firstChildText(pos, 'LongitudeDegrees') ?? '');
      if (lat == null || lng == null) continue;

      final ele =
          double.tryParse(_firstChildText(node, 'AltitudeMeters') ?? '') ?? 0.0;
      final timeText = _firstChildText(node, 'Time');
      final ptTime = timeText != null ? DateTime.tryParse(timeText) : null;
      firstTime ??= ptTime ?? DateTime.now();
      final elapsedSec = ptTime != null
          ? ptTime.difference(firstTime).inSeconds.clamp(0, 86400)
          : points.length * 5;

      int hr = 0;
      final hrNode = node.findElements('HeartRateBpm');
      if (hrNode.isNotEmpty) {
        hr = int.tryParse(_firstChildText(hrNode.first, 'Value') ?? '') ?? 0;
      }
      final rawCad = int.tryParse(_firstChildText(node, 'Cadence') ?? '') ?? 0;
      final cad = rawCad > 0 && rawCad < 115 ? rawCad * 2 : rawCad;

      points.add(
        TrackPoint(
          lat: lat,
          lng: lng,
          elevationM: ele,
          timestampSec: elapsedSec,
          heartRate: hr,
          cadence: cad,
        ),
      );
    }

    return _buildSummary(
      title: title,
      sportType: sport,
      startedAt: firstTime ?? DateTime.now(),
      points: points,
    );
  }

  static ParsedTrackImport _buildSummary({
    required String title,
    SportType sportType = SportType.run,
    required DateTime startedAt,
    required List<TrackPoint> points,
  }) {
    if (points.length < 2) {
      throw const FormatException('Track must contain at least 2 GPS points.');
    }
    final dist = AnalyticsEngine.totalDistance(points);
    final ele = AnalyticsEngine.computeElevation(points);
    final movingSec = math.max(
      1,
      points.last.timestampSec - points.first.timestampSec,
    );
    final avgPace = dist > 0 ? (movingSec / dist) * 1000.0 : 0.0;
    final gap = AnalyticsEngine.averageGapFromPoints(points, avgPace);
    final hrPoints = points.where((p) => p.heartRate > 0).toList();
    final avgHr = hrPoints.isEmpty
        ? 155
        : (hrPoints.map((e) => e.heartRate).reduce((a, b) => a + b) /
                hrPoints.length)
            .round();
    final maxHr = hrPoints.isEmpty
        ? 176
        : hrPoints.map((e) => e.heartRate).reduce(math.max);
    final cadPoints = points.where((p) => p.cadence > 0).toList();
    final avgCad = cadPoints.isEmpty
        ? 176
        : (cadPoints.map((e) => e.cadence).reduce((a, b) => a + b) /
                cadPoints.length)
            .round();
    final splits = AnalyticsEngine.computeSplits(points);

    return ParsedTrackImport(
      title: title,
      sportType: sportType,
      startedAt: startedAt,
      points: points,
      distanceM: dist,
      movingTimeSec: movingSec,
      elevationGainM: ele.gain,
      elevationLossM: ele.loss,
      avgPaceSecPerKm: avgPace,
      gapSecPerKm: gap,
      avgHr: avgHr,
      maxHr: maxHr,
      avgCadence: avgCad,
      splits: splits,
    );
  }

  static String exportActivityGpx(Activity activity) {
    return _exportGpx(
      name: activity.title,
      type: activity.sportType.name,
      startTime: activity.startedAt.toUtc(),
      points: activity.routePoints,
    );
  }

  static String exportRouteGpx(SavedRoute route) {
    return _exportGpx(
      name: route.name,
      type: route.sportType.name,
      startTime: route.createdAt.toUtc(),
      points: route.points,
    );
  }

  static String _exportGpx({
    required String name,
    required String type,
    required DateTime startTime,
    required List<TrackPoint> points,
  }) {
    final buf = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
      ..writeln(
        '<gpx version="1.1" creator="VoltRun" xmlns="http://www.topografix.com/GPX/1/1" '
        'xmlns:gpxtpx="http://www.garmin.com/xmlschemas/TrackPointExtension/v1">',
      )
      ..writeln('  <metadata><name>${_xmlEscape(name)}</name></metadata>')
      ..writeln('  <trk>')
      ..writeln('    <name>${_xmlEscape(name)}</name>')
      ..writeln('    <type>${_xmlEscape(type)}</type>')
      ..writeln('    <trkseg>');

    for (final p in points) {
      final ts = startTime.add(Duration(seconds: p.timestampSec));
      buf.writeln(
        '      <trkpt lat="${p.lat.toStringAsFixed(6)}" lon="${p.lng.toStringAsFixed(6)}">',
      );
      buf.writeln('        <ele>${p.elevationM.toStringAsFixed(1)}</ele>');
      buf.writeln('        <time>${ts.toIso8601String()}</time>');
      if (p.heartRate > 0 || p.cadence > 0) {
        buf.writeln('        <extensions><gpxtpx:TrackPointExtension>');
        if (p.heartRate > 0) {
          buf.writeln('          <gpxtpx:hr>${p.heartRate}</gpxtpx:hr>');
        }
        if (p.cadence > 0) {
          buf.writeln('          <gpxtpx:cad>${p.cadence}</gpxtpx:cad>');
        }
        buf.writeln('        </gpxtpx:TrackPointExtension></extensions>');
      }
      buf.writeln('      </trkpt>');
    }

    buf
      ..writeln('    </trkseg>')
      ..writeln('  </trk>')
      ..writeln('</gpx>');
    return buf.toString();
  }

  /// Generates a realistic 5.2 km GBK Senayan Tempo GPX XML for 1-tap demo import.
  static String buildSampleGbkTempoGpx() {
    final start = DateTime.now().toUtc().subtract(const Duration(hours: 2));
    const centerLat = -6.2186;
    const centerLng = 106.8020;
    const samples = 104;
    final pts = <TrackPoint>[];

    for (int i = 0; i <= samples; i++) {
      final progress = i / samples;
      final angle = progress * math.pi * 4; // 2 fast loops around GBK inner ring
      final lat = centerLat + math.sin(angle) * 0.0035 + math.sin(angle * 2) * 0.0004;
      final lng = centerLng + math.cos(angle) * 0.0041;
      final ele = 16.0 + math.sin(progress * math.pi * 6) * 4.5 + progress * 3.0;
      final t = (i * 15); // ~26 min 5K tempo
      final hr = (146 + (progress * 32) + math.sin(i * 0.4) * 4).round().clamp(140, 186);
      final cad = (176 + math.sin(i * 0.25) * 4).round();
      pts.add(
        TrackPoint(
          lat: lat,
          lng: lng,
          elevationM: ele,
          timestampSec: t,
          heartRate: hr,
          cadence: cad,
        ),
      );
    }

    return _exportGpx(
      name: 'GBK Tempo 5K — Senayan Threshold',
      type: 'run',
      startTime: start,
      points: pts,
    );
  }

  static String? _firstChildText(XmlElement parent, String tag) {
    final matches = parent.findElements(tag);
    if (matches.isEmpty) return null;
    return matches.first.innerText.trim();
  }

  static int _extractNestedInt(XmlElement node, List<String> tagNames) {
    for (final tag in tagNames) {
      final found = node.descendants.whereType<XmlElement>().where(
            (e) => e.name.local == tag.split(':').last,
          );
      if (found.isNotEmpty) {
        final v = int.tryParse(found.first.innerText.trim());
        if (v != null && v > 0) return v;
      }
    }
    return 0;
  }

  static String _xmlEscape(String input) {
    return input
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }
}
