import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/activity.dart';
import '../models/athlete.dart';
import '../models/route_model.dart';
import '../models/segment.dart';
import '../models/social.dart';
import 'seed_data.dart';
import 'storage_interface.dart';
import 'web_memory_storage.dart';

class SqliteStorage implements VoltRunStorage {
  Database? _db;
  WebMemoryStorage? _fallback;

  bool get _useFallback => _fallback != null;

  @override
  Future<void> init() async {
    // Gracefully delegate to WebMemoryStorage on Linux/Windows unit test hosts
    // where native sqflite platform plugin is not registered.
    if (!Platform.isAndroid && !Platform.isIOS && !Platform.isMacOS) {
      _fallback = WebMemoryStorage(useSharedPreferences: false);
      await _fallback!.init();
      return;
    }

    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, 'voltrun.db');
    _db = await openDatabase(
      dbPath,
      version: 2,
      onUpgrade: (db, oldVersion, newVersion) async {
        for (final table in const [
          'kv_store',
          'activities',
          'comments',
          'routes',
          'segments',
          'clubs',
          'challenges',
          'gear',
          'goals',
          'notifications',
        ]) {
          await db.execute('DROP TABLE IF EXISTS $table');
        }
        await _createTables(db);
      },
      onCreate: (db, version) async {
        await _createTables(db);
      },
    );

    final seeded = await _db!.query('kv_store', where: 'key = ?', whereArgs: ['seeded']);
    if (seeded.isEmpty) {
      await _seedAll(SeedData.initialSnapshot());
    }
  }

  Future<void> _createTables(Database db) async {
        await db.execute('''
          CREATE TABLE kv_store (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE accounts (
            email TEXT PRIMARY KEY,
            payload TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE activities (
            id TEXT PRIMARY KEY,
            started_at TEXT NOT NULL,
            payload TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE comments (
            id TEXT PRIMARY KEY,
            activity_id TEXT NOT NULL,
            payload TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE routes (
            id TEXT PRIMARY KEY,
            payload TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE segments (
            id TEXT PRIMARY KEY,
            payload TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE clubs (
            id TEXT PRIMARY KEY,
            payload TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE challenges (
            id TEXT PRIMARY KEY,
            payload TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE gear (
            id TEXT PRIMARY KEY,
            payload TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE goals (
            id TEXT PRIMARY KEY,
            payload TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE notifications (
            id TEXT PRIMARY KEY,
            payload TEXT NOT NULL
          )
        ''');
  }

  Future<void> _seedAll(VoltRunSnapshot snap) async {
    final batch = _db!.batch();
    batch.insert('kv_store', {'key': 'seeded', 'value': '1'}, conflictAlgorithm: ConflictAlgorithm.replace);
    batch.insert('kv_store', {'key': 'signed_in', 'value': snap.isSignedIn ? '1' : '0'}, conflictAlgorithm: ConflictAlgorithm.replace);
    batch.insert('kv_store', {'key': 'athlete', 'value': jsonEncode(snap.athlete.toJson())}, conflictAlgorithm: ConflictAlgorithm.replace);
    batch.insert('kv_store', {'key': 'settings', 'value': jsonEncode(snap.settings.toJson())}, conflictAlgorithm: ConflictAlgorithm.replace);

    for (final a in snap.activities) {
      batch.insert('activities', {
        'id': a.id,
        'started_at': a.startedAt.toIso8601String(),
        'payload': jsonEncode(a.toJson()),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      for (final c in a.comments) {
        batch.insert('comments', {
          'id': c.id,
          'activity_id': c.activityId,
          'payload': jsonEncode(c.toJson()),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    }
    for (final r in snap.routes) {
      batch.insert('routes', {'id': r.id, 'payload': jsonEncode(r.toJson())}, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    for (final s in snap.segments) {
      batch.insert('segments', {'id': s.id, 'payload': jsonEncode(s.toJson())}, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    for (final c in snap.clubs) {
      batch.insert('clubs', {'id': c.id, 'payload': jsonEncode(c.toJson())}, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    for (final ch in snap.challenges) {
      batch.insert('challenges', {'id': ch.id, 'payload': jsonEncode(ch.toJson())}, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    for (final g in snap.gear) {
      batch.insert('gear', {'id': g.id, 'payload': jsonEncode(g.toJson())}, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    for (final gl in snap.goals) {
      batch.insert('goals', {'id': gl.id, 'payload': jsonEncode(gl.toJson())}, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    for (final n in snap.notifications) {
      batch.insert('notifications', {'id': n.id, 'payload': jsonEncode(n.toJson())}, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<VoltRunSnapshot> loadAllState() async {
    if (_useFallback) return _fallback!.loadAllState();

    final kvRows = await _db!.query('kv_store');
    final kv = {for (final r in kvRows) r['key'] as String: r['value'] as String};

    final isSignedIn = kv['signed_in'] != '0';
    final athlete = kv.containsKey('athlete')
        ? Athlete.fromJson(jsonDecode(kv['athlete']!) as Map<String, dynamic>)
        : SeedData.defaultAthlete();
    final settings = kv.containsKey('settings')
        ? AthleteSettings.fromJson(jsonDecode(kv['settings']!) as Map<String, dynamic>)
        : SeedData.defaultSettings();

    final commentRows = await _db!.query('comments');
    final commentsByAct = <String, List<ActivityComment>>{};
    for (final row in commentRows) {
      final c = ActivityComment.fromJson(jsonDecode(row['payload'] as String) as Map<String, dynamic>);
      commentsByAct.putIfAbsent(c.activityId, () => []).add(c);
    }

    final actRows = await _db!.query('activities', orderBy: 'started_at DESC');
    final activities = actRows.map((row) {
      final a = Activity.fromJson(jsonDecode(row['payload'] as String) as Map<String, dynamic>);
      final dbComments = commentsByAct[a.id];
      return dbComments != null && dbComments.isNotEmpty
          ? a.copyWith(comments: dbComments)
          : a;
    }).toList();

    Future<List<T>> loadTable<T>(String table, T Function(Map<String, dynamic>) fromJson) async {
      final rows = await _db!.query(table);
      return rows
          .map((r) => fromJson(jsonDecode(r['payload'] as String) as Map<String, dynamic>))
          .toList();
    }

    return VoltRunSnapshot(
      isSignedIn: isSignedIn,
      athlete: athlete,
      settings: settings,
      activities: activities,
      routes: await loadTable('routes', SavedRoute.fromJson),
      segments: await loadTable('segments', Segment.fromJson),
      clubs: await loadTable('clubs', Club.fromJson),
      challenges: await loadTable('challenges', Challenge.fromJson),
      gear: await loadTable('gear', GearItem.fromJson),
      goals: await loadTable('goals', TrainingGoal.fromJson),
      notifications: await loadTable('notifications', AppNotification.fromJson),
    );
  }

  @override
  Future<void> saveActivity(Activity activity) async {
    if (_useFallback) return _fallback!.saveActivity(activity);
    await _db!.insert('activities', {
      'id': activity.id,
      'started_at': activity.startedAt.toIso8601String(),
      'payload': jsonEncode(activity.toJson()),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> updateActivity(Activity activity) => saveActivity(activity);

  @override
  Future<void> deleteActivity(String id) async {
    if (_useFallback) return _fallback!.deleteActivity(id);
    await _db!.delete('activities', where: 'id = ?', whereArgs: [id]);
    await _db!.delete('comments', where: 'activity_id = ?', whereArgs: [id]);
  }

  @override
  Future<void> saveComment(ActivityComment comment) async {
    if (_useFallback) return _fallback!.saveComment(comment);
    await _db!.insert('comments', {
      'id': comment.id,
      'activity_id': comment.activityId,
      'payload': jsonEncode(comment.toJson()),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> saveRoute(SavedRoute route) async {
    if (_useFallback) return _fallback!.saveRoute(route);
    await _db!.insert('routes', {'id': route.id, 'payload': jsonEncode(route.toJson())},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> deleteRoute(String id) async {
    if (_useFallback) return _fallback!.deleteRoute(id);
    await _db!.delete('routes', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> saveSegment(Segment segment) async {
    if (_useFallback) return _fallback!.saveSegment(segment);
    await _db!.insert('segments', {'id': segment.id, 'payload': jsonEncode(segment.toJson())},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> saveGear(GearItem item) async {
    if (_useFallback) return _fallback!.saveGear(item);
    await _db!.insert('gear', {'id': item.id, 'payload': jsonEncode(item.toJson())},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> deleteGear(String id) async {
    if (_useFallback) return _fallback!.deleteGear(id);
    await _db!.delete('gear', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> saveGoal(TrainingGoal goal) async {
    if (_useFallback) return _fallback!.saveGoal(goal);
    await _db!.insert('goals', {'id': goal.id, 'payload': jsonEncode(goal.toJson())},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> deleteGoal(String id) async {
    if (_useFallback) return _fallback!.deleteGoal(id);
    await _db!.delete('goals', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> saveClub(Club club) async {
    if (_useFallback) return _fallback!.saveClub(club);
    await _db!.insert('clubs', {'id': club.id, 'payload': jsonEncode(club.toJson())},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> saveChallenge(Challenge challenge) async {
    if (_useFallback) return _fallback!.saveChallenge(challenge);
    await _db!.insert('challenges', {'id': challenge.id, 'payload': jsonEncode(challenge.toJson())},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> saveSettings(AthleteSettings settings) async {
    if (_useFallback) return _fallback!.saveSettings(settings);
    await _db!.insert('kv_store', {'key': 'settings', 'value': jsonEncode(settings.toJson())},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> saveAthlete(Athlete athlete) async {
    if (_useFallback) return _fallback!.saveAthlete(athlete);
    await _db!.insert('kv_store', {'key': 'athlete', 'value': jsonEncode(athlete.toJson())},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> saveSignedIn(bool signedIn) async {
    if (_useFallback) return _fallback!.saveSignedIn(signedIn);
    await _db!.insert('kv_store', {'key': 'signed_in', 'value': signedIn ? '1' : '0'},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> saveNotifications(List<AppNotification> notifications) async {
    if (_useFallback) return _fallback!.saveNotifications(notifications);
    final batch = _db!.batch();
    batch.delete('notifications');
    for (final n in notifications) {
      batch.insert('notifications', {'id': n.id, 'payload': jsonEncode(n.toJson())});
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<void> saveAccount(UserAccount account) async {
    if (_useFallback) return _fallback!.saveAccount(account);
    await _db!.insert('accounts', {
      'email': account.email.toLowerCase(),
      'payload': jsonEncode(account.toJson()),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<UserAccount?> authenticate(String email, String passwordHash) async {
    if (_useFallback) return _fallback!.authenticate(email, passwordHash);
    final rows = await _db!.query(
      'accounts',
      where: 'email = ?',
      whereArgs: [email.toLowerCase()],
    );
    if (rows.isEmpty) return null;
    final acc = UserAccount.fromJson(jsonDecode(rows.first['payload'] as String) as Map<String, dynamic>);
    return acc.passwordHash == passwordHash ? acc : null;
  }

  @override
  Future<void> resetDatabase() async {
    if (_useFallback) return _fallback!.resetDatabase();
    final tables = ['kv_store', 'activities', 'comments', 'routes', 'segments', 'clubs', 'challenges', 'gear', 'goals', 'notifications'];
    final batch = _db!.batch();
    for (final t in tables) {
      batch.delete(t);
    }
    await batch.commit(noResult: true);
    await _seedAll(SeedData.initialSnapshot());
  }
}

VoltRunStorage createPlatformStorage() => SqliteStorage();
