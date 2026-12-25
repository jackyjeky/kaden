import 'package:intl/intl.dart';
import '../models/athlete.dart';

class Formatters {
  static const double metersPerMile = 1609.344;
  static const double feetPerMeter = 3.28084;

  static String distance(double meters, UnitSystem units, {int decimals = 2}) {
    if (units == UnitSystem.imperial) {
      final mi = meters / metersPerMile;
      return '${mi.toStringAsFixed(decimals)} mi';
    }
    final km = meters / 1000.0;
    return '${km.toStringAsFixed(decimals)} km';
  }

  static String distanceValueOnly(
    double meters,
    UnitSystem units, {
    int decimals = 2,
  }) {
    if (units == UnitSystem.imperial) {
      return (meters / metersPerMile).toStringAsFixed(decimals);
    }
    return (meters / 1000.0).toStringAsFixed(decimals);
  }

  static String distanceUnit(UnitSystem units) =>
      units == UnitSystem.imperial ? 'mi' : 'km';

  static String elevation(double meters, UnitSystem units) {
    if (units == UnitSystem.imperial) {
      return '${(meters * feetPerMeter).round()} ft';
    }
    return '${meters.round()} m';
  }

  static String elevationUnit(UnitSystem units) =>
      units == UnitSystem.imperial ? 'ft' : 'm';

  static String pace(double secPerKm, UnitSystem units, {bool withUnit = true}) {
    if (secPerKm <= 0 || secPerKm.isNaN || secPerKm.isInfinite) {
      return withUnit ? '--:-- /${distanceUnit(units)}' : '--:--';
    }
    final adjusted = units == UnitSystem.imperial
        ? secPerKm * (metersPerMile / 1000.0)
        : secPerKm;
    final totalSec = adjusted.round().clamp(1, 3599);
    final mins = totalSec ~/ 60;
    final secs = totalSec % 60;
    final core = '$mins:${secs.toString().padLeft(2, '0')}';
    if (!withUnit) return core;
    return '$core /${distanceUnit(units)}';
  }

  static String speed(double meters, int seconds, UnitSystem units) {
    if (seconds <= 0 || meters <= 0) {
      return units == UnitSystem.imperial ? '0.0 mph' : '0.0 km/h';
    }
    final hours = seconds / 3600.0;
    if (units == UnitSystem.imperial) {
      return '${((meters / metersPerMile) / hours).toStringAsFixed(1)} mph';
    }
    return '${((meters / 1000.0) / hours).toStringAsFixed(1)} km/h';
  }

  static String duration(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final h = safe ~/ 3600;
    final m = (safe % 3600) ~/ 60;
    final s = safe % 60;
    if (h > 0) {
      return '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  static String durationCompact(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final h = safe ~/ 3600;
    final m = (safe % 3600) ~/ 60;
    final s = safe % 60;
    if (h > 0) {
      return '${h}h ${m}m';
    }
    if (m > 0) {
      return '${m}m ${s}s';
    }
    return '${s}s';
  }

  static String relativeDate(DateTime dt, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diffDays = today.difference(target).inDays;
    final timeStr = DateFormat('h:mm a').format(dt);
    if (diffDays == 0) return 'Today at $timeStr';
    if (diffDays == 1) return 'Yesterday at $timeStr';
    if (diffDays < 7 && diffDays > 1) {
      return '${DateFormat('EEEE').format(dt)} at $timeStr';
    }
    return '${DateFormat('MMM d, y').format(dt)} at $timeStr';
  }

  static String shortTimeAgo(DateTime dt, {DateTime? now}) {
    final diff = (now ?? DateTime.now()).difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat('MMM d').format(dt);
  }
}
