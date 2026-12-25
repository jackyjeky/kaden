import 'dart:math' as math;
import 'package:xml/xml.dart';
import '../models/activity.dart';
import '../models/saved_route.dart';
import 'analytics_engine.dart';
import 'gps_filter.dart';

/// GPX 1.1 import/export service preserving coordinates, timestamps, and elevation.
class GpxService {
  GpxService._();

  static String exportActivityGpx(Activity activity) {
    return _buildGpxXml(
      name: activity.title,
      type: activity.type.name,
      startTimeUtc: activity.startedAt.toUtc(),
      points: activity.trackPoints,
    );
  }

  static String exportRouteGpx(SavedRoute route) {
    return _buildGpxXml(
      name: route.name,
      type: 'route',
      startTimeUtc: route.createdAt.toUtc(),
      points: route.points,
    );
  }

  static Activity importActivityGpx(
    String xmlContent, {
    String? fallbackTitle,
    ActivityType type = ActivityType.run,
    double weightKg = 68.0,
    String? shoeId,
  }) {
    final parsed = _parseTrack(
      xmlContent,
      fallbackName: fallbackTitle ?? 'Imported GPX Run',
    );
    final timing = GpsFilter.computeMovingAndElapsedTime(
      parsed.points,
      autoPauseThresholdMps: 0.4,
    );
    final distM = AnalyticsEngine.totalDistanceMeters(parsed.points);
    final ele = AnalyticsEngine.computeElevation(parsed.points);
    final movingSec = parsed.points.length < 2
        ? 0
        : math.max(1, timing.movingSec > 0 ? timing.movingSec : timing.elapsedSec);
    final elapsedSec = parsed.points.length < 2 ? 0 : timing.elapsedSec;
    final avgPace = distM > 0 && movingSec > 0 ? (movingSec / distM) * 1000.0 : 0.0;
    final gap = AnalyticsEngine.averageGapFromPoints(parsed.points, avgPace);
    final maxPace = AnalyticsEngine.computeMaxPaceSecPerKm(parsed.points);
    final splits = AnalyticsEngine.computeSplits(parsed.points);
    final calories = AnalyticsEngine.estimateCalories(
      distanceM: distM,
      elevationGainM: ele.gain,
      weightKg: weightKg,
    );
    final effort = AnalyticsEngine.estimateRelativeEffort(
      movingTimeSec: movingSec,
      avgPaceSecPerKm: avgPace,
      elevationGainM: ele.gain,
    );

    return Activity(
      id: 'act_gpx_${DateTime.now().microsecondsSinceEpoch}',
      title: parsed.name,
      notes: 'Imported from GPX',
      type: type,
      startedAt: parsed.startedAt,
      distanceM: distM,
      movingTimeSec: movingSec,
      elapsedTimeSec: elapsedSec,
      elevationGainM: ele.gain,
      elevationLossM: ele.loss,
      avgPaceSecPerKm: avgPace,
      gapSecPerKm: gap,
      maxPaceSecPerKm: maxPace,
      estimatedCalories: calories,
      relativeEffort: effort,
      shoeId: shoeId,
      trackPoints: parsed.points,
      splits: splits,
    );
  }

  static SavedRoute importRouteGpx(
    String xmlContent, {
    String? fallbackName,
  }) {
    final parsed = _parseTrack(
      xmlContent,
      fallbackName: fallbackName ?? 'Imported GPX Route',
    );
    final distM = AnalyticsEngine.totalDistanceMeters(parsed.points);
    final ele = AnalyticsEngine.computeElevation(parsed.points);
    return SavedRoute(
      id: 'rt_gpx_${DateTime.now().microsecondsSinceEpoch}',
      name: parsed.name,
      distanceM: distM,
      elevationGainM: ele.gain,
      createdAt: parsed.startedAt,
      points: parsed.points,
    );
  }

  static ({String name, DateTime startedAt, List<TrackPoint> points})
      _parseTrack(String xmlContent, {required String fallbackName}) {
    final doc = XmlDocument.parse(xmlContent.trim());
    final nameEls = doc.findAllElements('name');
    final parsedName =
        nameEls.isNotEmpty && nameEls.first.innerText.trim().isNotEmpty
            ? nameEls.first.innerText.trim()
            : fallbackName;

    var nodes = doc.findAllElements('trkpt').toList();
    if (nodes.isEmpty) {
      nodes = doc.findAllElements('rtept').toList();
    }
    if (nodes.isEmpty) {
      throw const FormatException('No <trkpt> or <rtept> points found in GPX.');
    }

    DateTime? firstTime;
    final points = <TrackPoint>[];
    for (final node in nodes) {
      final lat = double.tryParse(node.getAttribute('lat') ?? '');
      final lng = double.tryParse(node.getAttribute('lon') ?? '');
      if (lat == null || lng == null) continue;

      final eleStr = _childText(node, 'ele');
      final ele = double.tryParse(eleStr ?? '') ?? 0.0;

      final timeStr = _childText(node, 'time');
      final parsedTime = timeStr != null ? DateTime.tryParse(timeStr)?.toUtc() : null;
      firstTime ??= parsedTime ?? DateTime.now().toUtc();
      final tsSec = parsedTime != null
          ? math.max(0, parsedTime.difference(firstTime).inSeconds)
          : points.length * 5;

      final hr = _nestedInt(node, 'hr');
      final cad = _nestedInt(node, 'cad');

      points.add(
        TrackPoint(
          lat: lat,
          lng: lng,
          elevationM: ele,
          timestampSec: tsSec,
          heartRate: hr,
          cadence: cad,
        ),
      );
    }

    if (points.isEmpty) {
      throw const FormatException('No valid GPS coordinates found in GPX.');
    }
    return (
      name: parsedName,
      startedAt: firstTime ?? DateTime.now().toUtc(),
      points: points,
    );
  }

  static String _buildGpxXml({
    required String name,
    required String type,
    required DateTime startTimeUtc,
    required List<TrackPoint> points,
  }) {
    final buf = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
      ..writeln(
        '<gpx version="1.1" creator="Kaden" '
        'xmlns="http://www.topografix.com/GPX/1/1" '
        'xmlns:gpxtpx="http://www.garmin.com/xmlschemas/TrackPointExtension/v1">',
      )
      ..writeln('  <metadata><name>${_xmlEscape(name)}</name></metadata>')
      ..writeln('  <trk>')
      ..writeln('    <name>${_xmlEscape(name)}</name>')
      ..writeln('    <type>${_xmlEscape(type)}</type>')
      ..writeln('    <trkseg>');

    for (final p in points) {
      final ts = startTimeUtc.add(Duration(seconds: p.timestampSec));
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

  static String? _childText(XmlElement parent, String tag) {
    final matches = parent.findElements(tag);
    if (matches.isEmpty) return null;
    return matches.first.innerText.trim();
  }

  static int _nestedInt(XmlElement node, String localName) {
    final matches = node.descendants.whereType<XmlElement>().where(
          (e) => e.name.local == localName,
        );
    if (matches.isEmpty) return 0;
    return int.tryParse(matches.first.innerText.trim()) ?? 0;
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
