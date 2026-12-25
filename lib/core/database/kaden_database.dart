import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import '../models/activity.dart';
import '../models/app_settings.dart';
import '../models/personal_segment.dart';
import '../models/saved_route.dart';
import '../models/shoe.dart';

/// Persistence contract enabling SQLite on mobile/desktop and in-memory repos for tests/web.
abstract class KadenRepository {
  Future<void> init();
  Future<List<Activity>> loadActivities();
  Future<void> upsertActivity(Activity activity);
  Future<void> deleteActivity(String id);

  Future<List<RunningShoe>> loadShoes();
  Future<void> upsertShoe(RunningShoe shoe);
  Future<void> deleteShoe(String id);

  Future<List<SavedRoute>> loadRoutes();
  Future<void> upsertRoute(SavedRoute route);
  Future<void> deleteRoute(String id);

  Future<List<PersonalSegment>> loadSegments();
  Future<void> upsertSegment(PersonalSegment segment);

  Future<AppSettings> loadSettings();
  Future<void> saveSettings(AppSettings settings);

  Future<void> saveDraftSession(Map<String, dynamic> draft);
  Future<Map<String, dynamic>?> loadDraftSession();
  Future<void> clearDraftSession();

  Future<String> exportFullBackupJson();
  Future<void> importFullBackupJson(String jsonContent);
}

/// Normalized SQLite database (`kaden.db`) with crash-recovery drafts and JSON portability.
class SqliteKadenDatabase implements KadenRepository {
  final String? customDbPath;
  Database? _db;

  SqliteKadenDatabase({this.customDbPath});

  static const _settingsKey = 'kaden_settings_v1';

  Database get _database {
    final db = _db;
    if (db == null) {
      throw StateError('SqliteKadenDatabase.init() must be called first.');
    }
    return db;
  }

  @override
  Future<void> init() async {
    if (_db != null) return;
    final path = customDbPath ?? p.join(await getDatabasesPath(), 'kaden.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE activities (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            notes TEXT NOT NULL,
            type TEXT NOT NULL,
            started_at TEXT NOT NULL,
            distance_m REAL NOT NULL,
            moving_time_sec INTEGER NOT NULL,
            elapsed_time_sec INTEGER NOT NULL,
            elevation_gain_m REAL NOT NULL,
            elevation_loss_m REAL NOT NULL,
            avg_pace_sec_per_km REAL NOT NULL,
            gap_sec_per_km REAL NOT NULL,
            max_pace_sec_per_km REAL NOT NULL,
            estimated_calories INTEGER NOT NULL,
            relative_effort INTEGER NOT NULL,
            shoe_id TEXT,
            has_pr INTEGER NOT NULL DEFAULT 0,
            laps_json TEXT NOT NULL DEFAULT '[]'
          )
        ''');
        await db.execute('''
          CREATE TABLE trackpoints (
            activity_id TEXT NOT NULL,
            seq INTEGER NOT NULL,
            lat REAL NOT NULL,
            lng REAL NOT NULL,
            elevation_m REAL NOT NULL,
            timestamp_sec INTEGER NOT NULL,
            accuracy_m REAL NOT NULL,
            heart_rate INTEGER NOT NULL,
            cadence INTEGER NOT NULL,
            PRIMARY KEY (activity_id, seq)
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_trackpoints_act ON trackpoints (activity_id, seq)',
        );
        await db.execute('''
          CREATE TABLE splits (
            activity_id TEXT NOT NULL,
            split_index INTEGER NOT NULL,
            distance_m REAL NOT NULL,
            duration_sec INTEGER NOT NULL,
            pace_sec_per_km REAL NOT NULL,
            elevation_delta_m REAL NOT NULL,
            is_partial INTEGER NOT NULL DEFAULT 0,
            PRIMARY KEY (activity_id, split_index)
          )
        ''');
        await db.execute('''
          CREATE TABLE shoes (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            brand TEXT NOT NULL,
            initial_distance_km REAL NOT NULL,
            max_distance_km REAL NOT NULL,
            is_retired INTEGER NOT NULL DEFAULT 0,
            is_default INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE saved_routes (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            distance_m REAL NOT NULL,
            elevation_gain_m REAL NOT NULL,
            created_at TEXT NOT NULL,
            points_json TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE personal_segments (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            distance_m REAL NOT NULL,
            best_time_sec INTEGER NOT NULL,
            attempt_count INTEGER NOT NULL,
            points_json TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE draft_session (
            id INTEGER PRIMARY KEY CHECK (id = 1),
            payload_json TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE kv_settings (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');
      },
    );
  }

  @override
  Future<List<Activity>> loadActivities() async {
    final rows = await _database.query(
      'activities',
      orderBy: 'started_at DESC',
    );
    final result = <Activity>[];
    for (final row in rows) {
      final actId = row['id'] as String;
      final ptRows = await _database.query(
        'trackpoints',
        where: 'activity_id = ?',
        whereArgs: [actId],
        orderBy: 'seq ASC',
      );
      final spRows = await _database.query(
        'splits',
        where: 'activity_id = ?',
        whereArgs: [actId],
        orderBy: 'split_index ASC',
      );
      final lapsRaw = jsonDecode(row['laps_json'] as String? ?? '[]') as List;
      result.add(
        Activity(
          id: actId,
          title: row['title'] as String,
          notes: row['notes'] as String,
          type: ActivityType.fromName(row['type'] as String?),
          startedAt: DateTime.parse(row['started_at'] as String),
          distanceM: (row['distance_m'] as num).toDouble(),
          movingTimeSec: (row['moving_time_sec'] as num).toInt(),
          elapsedTimeSec: (row['elapsed_time_sec'] as num).toInt(),
          elevationGainM: (row['elevation_gain_m'] as num).toDouble(),
          elevationLossM: (row['elevation_loss_m'] as num).toDouble(),
          avgPaceSecPerKm: (row['avg_pace_sec_per_km'] as num).toDouble(),
          gapSecPerKm: (row['gap_sec_per_km'] as num).toDouble(),
          maxPaceSecPerKm: (row['max_pace_sec_per_km'] as num).toDouble(),
          estimatedCalories: (row['estimated_calories'] as num).toInt(),
          relativeEffort: (row['relative_effort'] as num).toInt(),
          shoeId: row['shoe_id'] as String?,
          hasPr: (row['has_pr'] as num).toInt() == 1,
          trackPoints: ptRows
              .map(
                (pt) => TrackPoint(
                  lat: (pt['lat'] as num).toDouble(),
                  lng: (pt['lng'] as num).toDouble(),
                  elevationM: (pt['elevation_m'] as num).toDouble(),
                  timestampSec: (pt['timestamp_sec'] as num).toInt(),
                  accuracyM: (pt['accuracy_m'] as num).toDouble(),
                  heartRate: (pt['heart_rate'] as num).toInt(),
                  cadence: (pt['cadence'] as num).toInt(),
                ),
              )
              .toList(),
          splits: spRows
              .map(
                (s) => ActivitySplit(
                  index: (s['split_index'] as num).toInt(),
                  distanceM: (s['distance_m'] as num).toDouble(),
                  durationSec: (s['duration_sec'] as num).toInt(),
                  paceSecPerKm: (s['pace_sec_per_km'] as num).toDouble(),
                  elevationDeltaM: (s['elevation_delta_m'] as num).toDouble(),
                  isPartial: (s['is_partial'] as num).toInt() == 1,
                ),
              )
              .toList(),
          laps: lapsRaw
              .map((e) => LapMarker.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList(),
        ),
      );
    }
    return result;
  }

  @override
  Future<void> upsertActivity(Activity a) async {
    await _database.transaction((txn) async {
      await txn.insert(
        'activities',
        {
          'id': a.id,
          'title': a.title,
          'notes': a.notes,
          'type': a.type.name,
          'started_at': a.startedAt.toIso8601String(),
          'distance_m': a.distanceM,
          'moving_time_sec': a.movingTimeSec,
          'elapsed_time_sec': a.elapsedTimeSec,
          'elevation_gain_m': a.elevationGainM,
          'elevation_loss_m': a.elevationLossM,
          'avg_pace_sec_per_km': a.avgPaceSecPerKm,
          'gap_sec_per_km': a.gapSecPerKm,
          'max_pace_sec_per_km': a.maxPaceSecPerKm,
          'estimated_calories': a.estimatedCalories,
          'relative_effort': a.relativeEffort,
          'shoe_id': a.shoeId,
          'has_pr': a.hasPr ? 1 : 0,
          'laps_json': jsonEncode(a.laps.map((l) => l.toJson()).toList()),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.delete('trackpoints', where: 'activity_id = ?', whereArgs: [a.id]);
      await txn.delete('splits', where: 'activity_id = ?', whereArgs: [a.id]);

      final batch = txn.batch();
      for (int i = 0; i < a.trackPoints.length; i++) {
        final pt = a.trackPoints[i];
        batch.insert('trackpoints', {
          'activity_id': a.id,
          'seq': i,
          'lat': pt.lat,
          'lng': pt.lng,
          'elevation_m': pt.elevationM,
          'timestamp_sec': pt.timestampSec,
          'accuracy_m': pt.accuracyM,
          'heart_rate': pt.heartRate,
          'cadence': pt.cadence,
        });
      }
      for (final s in a.splits) {
        batch.insert('splits', {
          'activity_id': a.id,
          'split_index': s.index,
          'distance_m': s.distanceM,
          'duration_sec': s.durationSec,
          'pace_sec_per_km': s.paceSecPerKm,
          'elevation_delta_m': s.elevationDeltaM,
          'is_partial': s.isPartial ? 1 : 0,
        });
      }
      await batch.commit(noResult: true);
    });
  }

  @override
  Future<void> deleteActivity(String id) async {
    await _database.transaction((txn) async {
      await txn.delete('trackpoints', where: 'activity_id = ?', whereArgs: [id]);
      await txn.delete('splits', where: 'activity_id = ?', whereArgs: [id]);
      await txn.delete('activities', where: 'id = ?', whereArgs: [id]);
    });
  }

  @override
  Future<List<RunningShoe>> loadShoes() async {
    final rows = await _database.query('shoes', orderBy: 'created_at ASC');
    return rows
        .map(
          (r) => RunningShoe(
            id: r['id'] as String,
            name: r['name'] as String,
            brand: r['brand'] as String,
            initialDistanceKm: (r['initial_distance_km'] as num).toDouble(),
            maxDistanceKm: (r['max_distance_km'] as num).toDouble(),
            isRetired: (r['is_retired'] as num).toInt() == 1,
            isDefault: (r['is_default'] as num).toInt() == 1,
            createdAt: DateTime.parse(r['created_at'] as String),
          ),
        )
        .toList();
  }

  @override
  Future<void> upsertShoe(RunningShoe shoe) async {
    await _database.insert(
      'shoes',
      {
        'id': shoe.id,
        'name': shoe.name,
        'brand': shoe.brand,
        'initial_distance_km': shoe.initialDistanceKm,
        'max_distance_km': shoe.maxDistanceKm,
        'is_retired': shoe.isRetired ? 1 : 0,
        'is_default': shoe.isDefault ? 1 : 0,
        'created_at': shoe.createdAt.toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteShoe(String id) async {
    await _database.delete('shoes', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<List<SavedRoute>> loadRoutes() async {
    final rows = await _database.query('saved_routes', orderBy: 'created_at DESC');
    return rows.map((r) {
      final pts = (jsonDecode(r['points_json'] as String) as List)
          .map((e) => TrackPoint.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      return SavedRoute(
        id: r['id'] as String,
        name: r['name'] as String,
        distanceM: (r['distance_m'] as num).toDouble(),
        elevationGainM: (r['elevation_gain_m'] as num).toDouble(),
        createdAt: DateTime.parse(r['created_at'] as String),
        points: pts,
      );
    }).toList();
  }

  @override
  Future<void> upsertRoute(SavedRoute route) async {
    await _database.insert(
      'saved_routes',
      {
        'id': route.id,
        'name': route.name,
        'distance_m': route.distanceM,
        'elevation_gain_m': route.elevationGainM,
        'created_at': route.createdAt.toIso8601String(),
        'points_json': jsonEncode(route.points.map((e) => e.toJson()).toList()),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteRoute(String id) async {
    await _database.delete('saved_routes', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<List<PersonalSegment>> loadSegments() async {
    final rows = await _database.query('personal_segments', orderBy: 'name ASC');
    return rows.map((r) {
      final pts = (jsonDecode(r['points_json'] as String) as List)
          .map((e) => TrackPoint.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      return PersonalSegment(
        id: r['id'] as String,
        name: r['name'] as String,
        distanceM: (r['distance_m'] as num).toDouble(),
        bestTimeSec: (r['best_time_sec'] as num).toInt(),
        attemptCount: (r['attempt_count'] as num).toInt(),
        points: pts,
      );
    }).toList();
  }

  @override
  Future<void> upsertSegment(PersonalSegment segment) async {
    await _database.insert(
      'personal_segments',
      {
        'id': segment.id,
        'name': segment.name,
        'distance_m': segment.distanceM,
        'best_time_sec': segment.bestTimeSec,
        'attempt_count': segment.attemptCount,
        'points_json': jsonEncode(segment.points.map((e) => e.toJson()).toList()),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<AppSettings> loadSettings() async {
    final rows = await _database.query(
      'kv_settings',
      where: 'key = ?',
      whereArgs: [_settingsKey],
    );
    if (rows.isEmpty) return const AppSettings();
    try {
      final map =
          jsonDecode(rows.first['value'] as String) as Map<String, dynamic>;
      return AppSettings.fromJson(map);
    } catch (_) {
      return const AppSettings();
    }
  }

  @override
  Future<void> saveSettings(AppSettings settings) async {
    await _database.insert(
      'kv_settings',
      {'key': _settingsKey, 'value': jsonEncode(settings.toJson())},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> saveDraftSession(Map<String, dynamic> draft) async {
    await _database.insert(
      'draft_session',
      {
        'id': 1,
        'payload_json': jsonEncode(draft),
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<Map<String, dynamic>?> loadDraftSession() async {
    final rows = await _database.query('draft_session', where: 'id = 1');
    if (rows.isEmpty) return null;
    try {
      return Map<String, dynamic>.from(
        jsonDecode(rows.first['payload_json'] as String) as Map,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> clearDraftSession() async {
    await _database.delete('draft_session', where: 'id = 1');
  }

  @override
  Future<String> exportFullBackupJson() async {
    final payload = {
      'app': 'Kaden',
      'schemaVersion': 1,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'settings': (await loadSettings()).toJson(),
      'shoes': (await loadShoes()).map((s) => s.toJson()).toList(),
      'routes': (await loadRoutes()).map((r) => r.toJson()).toList(),
      'segments': (await loadSegments()).map((s) => s.toJson()).toList(),
      'activities': (await loadActivities()).map((a) => a.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  @override
  Future<void> importFullBackupJson(String jsonContent) async {
    final decoded = jsonDecode(jsonContent);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid Kaden backup JSON format.');
    }
    final settingsMap = decoded['settings'] as Map<String, dynamic>?;
    final shoesRaw = (decoded['shoes'] as List?) ?? const [];
    final routesRaw = (decoded['routes'] as List?) ?? const [];
    final segmentsRaw = (decoded['segments'] as List?) ?? const [];
    final actsRaw = (decoded['activities'] as List?) ?? const [];

    await _database.transaction((txn) async {
      await txn.delete('trackpoints');
      await txn.delete('splits');
      await txn.delete('activities');
      await txn.delete('shoes');
      await txn.delete('saved_routes');
      await txn.delete('personal_segments');
    });

    if (settingsMap != null) {
      await saveSettings(AppSettings.fromJson(settingsMap));
    }
    for (final raw in shoesRaw) {
      await upsertShoe(RunningShoe.fromJson(Map<String, dynamic>.from(raw as Map)));
    }
    for (final raw in routesRaw) {
      await upsertRoute(SavedRoute.fromJson(Map<String, dynamic>.from(raw as Map)));
    }
    for (final raw in segmentsRaw) {
      await upsertSegment(
        PersonalSegment.fromJson(Map<String, dynamic>.from(raw as Map)),
      );
    }
    for (final raw in actsRaw) {
      await upsertActivity(Activity.fromJson(Map<String, dynamic>.from(raw as Map)));
    }
  }
}

/// Fast in-memory repository (optionally persisted via SharedPreferences on web).
class InMemoryKadenRepository implements KadenRepository {
  final bool persistToPrefs;
  static const _prefsKey = 'kaden_web_store_v1';

  final Map<String, Activity> _activities = {};
  final Map<String, RunningShoe> _shoes = {};
  final Map<String, SavedRoute> _routes = {};
  final Map<String, PersonalSegment> _segments = {};
  AppSettings _settings = const AppSettings();
  Map<String, dynamic>? _draft;

  InMemoryKadenRepository({this.persistToPrefs = false});

  @override
  Future<void> init() async {
    if (!persistToPrefs) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw != null && raw.isNotEmpty) {
        await importFullBackupJson(raw);
      }
    } catch (_) {
      // Ignore corrupt web cache.
    }
  }

  Future<void> _flush() async {
    if (!persistToPrefs) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, await exportFullBackupJson());
    } catch (_) {
      // Ignore persistence failures on web/tests.
    }
  }

  @override
  Future<List<Activity>> loadActivities() async {
    final list = _activities.values.toList()
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return list;
  }

  @override
  Future<void> upsertActivity(Activity activity) async {
    _activities[activity.id] = activity;
    await _flush();
  }

  @override
  Future<void> deleteActivity(String id) async {
    _activities.remove(id);
    await _flush();
  }

  @override
  Future<List<RunningShoe>> loadShoes() async {
    final list = _shoes.values.toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list;
  }

  @override
  Future<void> upsertShoe(RunningShoe shoe) async {
    _shoes[shoe.id] = shoe;
    await _flush();
  }

  @override
  Future<void> deleteShoe(String id) async {
    _shoes.remove(id);
    await _flush();
  }

  @override
  Future<List<SavedRoute>> loadRoutes() async {
    final list = _routes.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<void> upsertRoute(SavedRoute route) async {
    _routes[route.id] = route;
    await _flush();
  }

  @override
  Future<void> deleteRoute(String id) async {
    _routes.remove(id);
    await _flush();
  }

  @override
  Future<List<PersonalSegment>> loadSegments() async {
    final list = _segments.values.toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  @override
  Future<void> upsertSegment(PersonalSegment segment) async {
    _segments[segment.id] = segment;
    await _flush();
  }

  @override
  Future<AppSettings> loadSettings() async => _settings;

  @override
  Future<void> saveSettings(AppSettings settings) async {
    _settings = settings;
    await _flush();
  }

  @override
  Future<void> saveDraftSession(Map<String, dynamic> draft) async {
    _draft = Map<String, dynamic>.from(draft);
  }

  @override
  Future<Map<String, dynamic>?> loadDraftSession() async =>
      _draft == null ? null : Map<String, dynamic>.from(_draft!);

  @override
  Future<void> clearDraftSession() async {
    _draft = null;
  }

  @override
  Future<String> exportFullBackupJson() async {
    final payload = {
      'app': 'Kaden',
      'schemaVersion': 1,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'settings': _settings.toJson(),
      'shoes': (await loadShoes()).map((s) => s.toJson()).toList(),
      'routes': (await loadRoutes()).map((r) => r.toJson()).toList(),
      'segments': (await loadSegments()).map((s) => s.toJson()).toList(),
      'activities': (await loadActivities()).map((a) => a.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  @override
  Future<void> importFullBackupJson(String jsonContent) async {
    final decoded = jsonDecode(jsonContent);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid Kaden backup JSON format.');
    }
    _activities.clear();
    _shoes.clear();
    _routes.clear();
    _segments.clear();
    if (decoded['settings'] is Map<String, dynamic>) {
      _settings = AppSettings.fromJson(
        decoded['settings'] as Map<String, dynamic>,
      );
    }
    for (final raw in ((decoded['shoes'] as List?) ?? const [])) {
      final shoe = RunningShoe.fromJson(Map<String, dynamic>.from(raw as Map));
      _shoes[shoe.id] = shoe;
    }
    for (final raw in ((decoded['routes'] as List?) ?? const [])) {
      final route = SavedRoute.fromJson(Map<String, dynamic>.from(raw as Map));
      _routes[route.id] = route;
    }
    for (final raw in ((decoded['segments'] as List?) ?? const [])) {
      final seg = PersonalSegment.fromJson(
        Map<String, dynamic>.from(raw as Map),
      );
      _segments[seg.id] = seg;
    }
    for (final raw in ((decoded['activities'] as List?) ?? const [])) {
      final act = Activity.fromJson(Map<String, dynamic>.from(raw as Map));
      _activities[act.id] = act;
    }
  }
}

KadenRepository createPlatformRepository() {
  if (kIsWeb) {
    return InMemoryKadenRepository(persistToPrefs: true);
  }
  return SqliteKadenDatabase();
}
