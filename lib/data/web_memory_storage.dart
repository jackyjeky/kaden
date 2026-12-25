import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/activity.dart';
import '../models/athlete.dart';
import '../models/route_model.dart';
import '../models/segment.dart';
import '../models/social.dart';
import 'seed_data.dart';
import 'storage_interface.dart';

class WebMemoryStorage implements VoltRunStorage {
  static const String _storageKey = 'voltrun_state_v1';
  static const String _accountsKey = 'voltrun_accounts_v1';

  final bool useSharedPreferences;
  SharedPreferences? _prefs;
  late VoltRunSnapshot _memory;
  final Map<String, UserAccount> _accounts = {};

  WebMemoryStorage({this.useSharedPreferences = true});

  @override
  Future<void> init() async {
    _memory = SeedData.initialSnapshot();
    if (!useSharedPreferences) return;
    try {
      _prefs = await SharedPreferences.getInstance();
      final raw = _prefs?.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        _memory = _decodeSnapshot(map);
      } else {
        await _persist();
      }
      final accRaw = _prefs?.getString(_accountsKey);
      if (accRaw != null && accRaw.isNotEmpty) {
        final list = jsonDecode(accRaw) as List<dynamic>;
        for (final item in list) {
          final acc = UserAccount.fromJson(item as Map<String, dynamic>);
          _accounts[acc.email.toLowerCase()] = acc;
        }
      }
    } catch (_) {
      // Fall back to in-memory seed if SharedPreferences is unavailable in tests.
    }
  }

  VoltRunSnapshot _decodeSnapshot(Map<String, dynamic> m) {
    return VoltRunSnapshot(
      isSignedIn: m['isSignedIn'] as bool? ?? true,
      athlete: Athlete.fromJson(m['athlete'] as Map<String, dynamic>),
      settings: AthleteSettings.fromJson(m['settings'] as Map<String, dynamic>),
      activities: (m['activities'] as List<dynamic>? ?? [])
          .map((e) => Activity.fromJson(e as Map<String, dynamic>))
          .toList(),
      routes: (m['routes'] as List<dynamic>? ?? [])
          .map((e) => SavedRoute.fromJson(e as Map<String, dynamic>))
          .toList(),
      segments: (m['segments'] as List<dynamic>? ?? [])
          .map((e) => Segment.fromJson(e as Map<String, dynamic>))
          .toList(),
      clubs: (m['clubs'] as List<dynamic>? ?? [])
          .map((e) => Club.fromJson(e as Map<String, dynamic>))
          .toList(),
      challenges: (m['challenges'] as List<dynamic>? ?? [])
          .map((e) => Challenge.fromJson(e as Map<String, dynamic>))
          .toList(),
      gear: (m['gear'] as List<dynamic>? ?? [])
          .map((e) => GearItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      goals: (m['goals'] as List<dynamic>? ?? [])
          .map((e) => TrainingGoal.fromJson(e as Map<String, dynamic>))
          .toList(),
      notifications: (m['notifications'] as List<dynamic>? ?? [])
          .map((e) => AppNotification.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<void> _persist() async {
    if (!useSharedPreferences || _prefs == null) return;
    final payload = jsonEncode({
      'isSignedIn': _memory.isSignedIn,
      'athlete': _memory.athlete.toJson(),
      'settings': _memory.settings.toJson(),
      'activities': _memory.activities.map((e) => e.toJson()).toList(),
      'routes': _memory.routes.map((e) => e.toJson()).toList(),
      'segments': _memory.segments.map((e) => e.toJson()).toList(),
      'clubs': _memory.clubs.map((e) => e.toJson()).toList(),
      'challenges': _memory.challenges.map((e) => e.toJson()).toList(),
      'gear': _memory.gear.map((e) => e.toJson()).toList(),
      'goals': _memory.goals.map((e) => e.toJson()).toList(),
      'notifications': _memory.notifications.map((e) => e.toJson()).toList(),
    });
    await _prefs?.setString(_storageKey, payload);
  }

  VoltRunSnapshot _copy({
    bool? isSignedIn,
    Athlete? athlete,
    AthleteSettings? settings,
    List<Activity>? activities,
    List<SavedRoute>? routes,
    List<Segment>? segments,
    List<Club>? clubs,
    List<Challenge>? challenges,
    List<GearItem>? gear,
    List<TrainingGoal>? goals,
    List<AppNotification>? notifications,
  }) =>
      VoltRunSnapshot(
        isSignedIn: isSignedIn ?? _memory.isSignedIn,
        athlete: athlete ?? _memory.athlete,
        settings: settings ?? _memory.settings,
        activities: activities ?? _memory.activities,
        routes: routes ?? _memory.routes,
        segments: segments ?? _memory.segments,
        clubs: clubs ?? _memory.clubs,
        challenges: challenges ?? _memory.challenges,
        gear: gear ?? _memory.gear,
        goals: goals ?? _memory.goals,
        notifications: notifications ?? _memory.notifications,
      );

  @override
  Future<VoltRunSnapshot> loadAllState() async => _memory;

  @override
  Future<void> saveActivity(Activity activity) async {
    final next = [activity, ..._memory.activities.where((a) => a.id != activity.id)];
    _memory = _copy(activities: next);
    await _persist();
  }

  @override
  Future<void> updateActivity(Activity activity) async {
    final next = _memory.activities
        .map((a) => a.id == activity.id ? activity : a)
        .toList();
    _memory = _copy(activities: next);
    await _persist();
  }

  @override
  Future<void> deleteActivity(String id) async {
    _memory = _copy(
      activities: _memory.activities.where((a) => a.id != id).toList(),
    );
    await _persist();
  }

  @override
  Future<void> saveComment(ActivityComment comment) async {
    final next = _memory.activities.map((a) {
      if (a.id != comment.activityId) return a;
      return a.copyWith(comments: [...a.comments, comment]);
    }).toList();
    _memory = _copy(activities: next);
    await _persist();
  }

  @override
  Future<void> saveRoute(SavedRoute route) async {
    final exists = _memory.routes.any((r) => r.id == route.id);
    final next = exists
        ? _memory.routes.map((r) => r.id == route.id ? route : r).toList()
        : [route, ..._memory.routes];
    _memory = _copy(routes: next);
    await _persist();
  }

  @override
  Future<void> deleteRoute(String id) async {
    _memory = _copy(routes: _memory.routes.where((r) => r.id != id).toList());
    await _persist();
  }

  @override
  Future<void> saveSegment(Segment segment) async {
    final next = _memory.segments
        .map((s) => s.id == segment.id ? segment : s)
        .toList();
    _memory = _copy(segments: next);
    await _persist();
  }

  @override
  Future<void> saveGear(GearItem item) async {
    final exists = _memory.gear.any((g) => g.id == item.id);
    final next = exists
        ? _memory.gear.map((g) => g.id == item.id ? item : g).toList()
        : [..._memory.gear, item];
    _memory = _copy(gear: next);
    await _persist();
  }

  @override
  Future<void> deleteGear(String id) async {
    _memory = _copy(gear: _memory.gear.where((g) => g.id != id).toList());
    await _persist();
  }

  @override
  Future<void> saveGoal(TrainingGoal goal) async {
    final exists = _memory.goals.any((g) => g.id == goal.id);
    final next = exists
        ? _memory.goals.map((g) => g.id == goal.id ? goal : g).toList()
        : [..._memory.goals, goal];
    _memory = _copy(goals: next);
    await _persist();
  }

  @override
  Future<void> deleteGoal(String id) async {
    _memory = _copy(goals: _memory.goals.where((g) => g.id != id).toList());
    await _persist();
  }

  @override
  Future<void> saveClub(Club club) async {
    final exists = _memory.clubs.any((c) => c.id == club.id);
    final next = exists
        ? _memory.clubs.map((c) => c.id == club.id ? club : c).toList()
        : [club, ..._memory.clubs];
    _memory = _copy(clubs: next);
    await _persist();
  }

  @override
  Future<void> saveChallenge(Challenge challenge) async {
    final next = _memory.challenges
        .map((c) => c.id == challenge.id ? challenge : c)
        .toList();
    _memory = _copy(challenges: next);
    await _persist();
  }

  @override
  Future<void> saveSettings(AthleteSettings settings) async {
    _memory = _copy(settings: settings);
    await _persist();
  }

  @override
  Future<void> saveAthlete(Athlete athlete) async {
    _memory = _copy(athlete: athlete);
    await _persist();
  }

  @override
  Future<void> saveSignedIn(bool signedIn) async {
    _memory = _copy(isSignedIn: signedIn);
    await _persist();
  }

  @override
  Future<void> saveNotifications(List<AppNotification> notifications) async {
    _memory = _copy(notifications: notifications);
    await _persist();
  }

  @override
  Future<void> saveAccount(UserAccount account) async {
    _accounts[account.email.toLowerCase()] = account;
    if (useSharedPreferences && _prefs != null) {
      await _prefs?.setString(
        _accountsKey,
        jsonEncode(_accounts.values.map((e) => e.toJson()).toList()),
      );
    }
  }

  @override
  Future<UserAccount?> authenticate(String email, String passwordHash) async {
    final acc = _accounts[email.toLowerCase()];
    if (acc != null && acc.passwordHash == passwordHash) return acc;
    return null;
  }

  @override
  Future<void> resetDatabase() async {
    _memory = SeedData.initialSnapshot();
    await _persist();
  }
}
