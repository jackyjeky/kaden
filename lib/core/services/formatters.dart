import 'package:intl/intl.dart';
import '../models/app_settings.dart';

/// Consistent formatting utilities for Kaden tabular metrics.
class KadenFormatters {
  KadenFormatters._();

  static const double metersPerMile = 1609.344;

  static double distanceInUnit(double meters, DistanceUnit unit) {
    if (unit == DistanceUnit.mi) return meters / metersPerMile;
    return meters / 1000.0;
  }

  static String distanceValue(double meters, DistanceUnit unit,
      {int decimals = 2}) {
    return distanceInUnit(meters, unit).toStringAsFixed(decimals);
  }

  static String distanceWithUnit(double meters, DistanceUnit unit,
      {int decimals = 2}) {
    return '${distanceValue(meters, unit, decimals: decimals)} ${unit.shortLabel}';
  }

  static String duration(int seconds, {bool alwaysShowHours = false}) {
    final safe = seconds < 0 ? 0 : seconds;
    final h = safe ~/ 3600;
    final m = (safe % 3600) ~/ 60;
    final s = safe % 60;
    if (h > 0 || alwaysShowHours) {
      return '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  static String compactDuration(int seconds) {
    final safe = seconds < 0 ? 0 : seconds;
    final h = safe ~/ 3600;
    final m = (safe % 3600) ~/ 60;
    final s = safe % 60;
    if (h > 0) return '${h}h ${m}m';
    if (m > 0) return '${m}m ${s}s';
    return '${s}s';
  }

  static String pace(double secPerKm, DistanceUnit unit,
      {bool withUnit = false}) {
    if (!secPerKm.isFinite || secPerKm <= 0) {
      return withUnit ? '--:-- /${unit.shortLabel}' : '--:--';
    }
    final perUnit =
        unit == DistanceUnit.mi ? secPerKm * 1.609344 : secPerKm;
    final rounded = perUnit.round().clamp(1, 3599);
    final m = rounded ~/ 60;
    final s = rounded % 60;
    final core = '$m:${s.toString().padLeft(2, '0')}';
    return withUnit ? '$core /${unit.shortLabel}' : core;
  }

  static String elevation(double meters, DistanceUnit unit,
      {bool signed = false}) {
    final isMi = unit == DistanceUnit.mi;
    final val = isMi ? (meters * 3.28084).round() : meters.round();
    final prefix = signed && val > 0 ? '+' : '';
    final suffix = isMi ? 'ft' : 'm';
    return '$prefix$val $suffix';
  }

  static String dateTime(DateTime dt) {
    return DateFormat('MMM d, y · h:mm a').format(dt.toLocal());
  }

  static String relativeDateTime(DateTime dt, {DateTime? now}) {
    final local = dt.toLocal();
    final ref = (now ?? DateTime.now()).toLocal();
    final today = DateTime(ref.year, ref.month, ref.day);
    final day = DateTime(local.year, local.month, local.day);
    final timeStr = DateFormat('h:mm a').format(local);
    if (day == today) return 'Today at $timeStr';
    if (day == today.subtract(const Duration(days: 1))) {
      return 'Yesterday at $timeStr';
    }
    return '${DateFormat('MMM d').format(local)} at $timeStr';
  }

  static String shortDate(DateTime dt) {
    return DateFormat('MMM d, y').format(dt.toLocal());
  }
}
