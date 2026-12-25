import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import '../data/storage_factory.dart';
import '../data/storage_interface.dart';
import '../models/activity.dart';
import '../models/analytics.dart';
import '../models/athlete.dart';
import '../models/route_model.dart';
import '../models/segment.dart';
import '../models/social.dart';
import '../services/analytics_engine.dart';

class VoltRunState extends ChangeNotifier {
  final VoltRunStorage _storage;

  bool _initialized = false;
  bool _isSignedIn = true;
  Athlete _athlete = const Athlete(
    id: 'me',
    name: 'Alex Pratama',
    handle: '@alexpratama',
    location: 'Jakarta, ID',
    bio: '',
    initials: 'AP',
    avatarColorHex: 0xFFC8FF00,
  );
  AthleteSettings _settings = const AthleteSettings();
  List<Activity> _activities = [];
  List<SavedRoute> _routes = [];
  List<Segment> _segments = [];
  List<Club> _clubs = [];
  List<Challenge> _challenges = [];
  List<GearItem> _gear = [];
  List<TrainingGoal> _goals = [];
  List<AppNotification> _notifications = [];

  List<FitnessDayPoint> _fitnessSeries = [];
  List<WeeklySummary> _weeklySummaries = [];
  List<PersonalRecord> _personalRecords = [];

  // Optional active route passed from Route Builder -> Record tab
  SavedRoute? pendingTargetRoute;
  // Callback to switch active tab in MainShell
  int activeTabIndex = 0;

  VoltRunState({VoltRunStorage? storage})
      : _storage = storage ?? createDefaultStorage();

  bool get initialized => _initialized;
  bool get isSignedIn => _isSignedIn;
  Athlete get athlete => _athlete;
  AthleteSettings get settings => _settings;
  UnitSystem get units => _settings.units;
  ThemeMode get flutterThemeMode => switch (_settings.themeMode) {
        AppThemeMode.dark => ThemeMode.dark,
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.system => ThemeMode.system,
      };

  List<Activity> get activities => _activities;
  List<Activity> get ownActivities =>
      _activities.where((a) => a.isOwnActivity).toList();
  List<Activity> get clubActivities {
    final joinedIds = _clubs.where((c) => c.isJoined).map((c) => c.id).toSet();
    return _activities
        .where((a) => a.clubId != null && joinedIds.contains(a.clubId))
        .toList();
  }

  List<SavedRoute> get routes => _routes;
  List<Segment> get segments => _segments;
  List<Club> get clubs => _clubs;
  List<Challenge> get challenges => _challenges;
  List<GearItem> get gear => _gear;
  List<TrainingGoal> get goals => _goals;
  List<AppNotification> get notifications => _notifications;
  int get unreadNotificationsCount =>
      _notifications.where((n) => !n.isRead).length;

  List<FitnessDayPoint> get fitnessSeries => _fitnessSeries;
  List<WeeklySummary> get weeklySummaries => _weeklySummaries;
  List<PersonalRecord> get personalRecords => _personalRecords;

  WeeklySummary get currentWeekSummary => _weeklySummaries.isNotEmpty
      ? _weeklySummaries.last
      : WeeklySummary(
          weekStart: DateTime.now(),
          distanceKm: 0,
          movingTimeSec: 0,
          elevationGainM: 0,
          relativeEffort: 0,
          activityCount: 0,
        );

  double get ytdDistanceKm {
    final year = DateTime.now().year;
    return ownActivities
        .where((a) => a.startedAt.year == year)
        .fold<double>(0, (sum, a) => sum + a.distanceM / 1000.0);
  }

  double get allTimeDistanceKm =>
      ownActivities.fold<double>(0, (sum, a) => sum + a.distanceM / 1000.0);

  double get allTimeElevationM =>
      ownActivities.fold<double>(0, (sum, a) => sum + a.elevationGainM);

  int get allTimeMovingSec =>
      ownActivities.fold<int>(0, (sum, a) => sum + a.movingTimeSec);

  GearItem? getGearById(String? id) {
    if (id == null) return null;
    for (final g in _gear) {
      if (g.id == id) return g;
    }
    return null;
  }

  Segment? getSegmentById(String id) {
    for (final s in _segments) {
      if (s.id == id) return s;
    }
    return null;
  }

  Activity? getActivityById(String id) {
    for (final a in _activities) {
      if (a.id == id) return a;
    }
    return null;
  }

  Future<void> init() async {
    await _storage.init();
    final snap = await _storage.loadAllState();
    _applySnapshot(snap);
    _initialized = true;
    notifyListeners();
  }

  void _applySnapshot(VoltRunSnapshot snap) {
    _isSignedIn = snap.isSignedIn;
    _athlete = snap.athlete;
    _settings = snap.settings;
    _activities = List.of(snap.activities)
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    _routes = List.of(snap.routes);
    _segments = List.of(snap.segments);
    _clubs = List.of(snap.clubs);
    _challenges = List.of(snap.challenges);
    _gear = List.of(snap.gear);
    _goals = List.of(snap.goals);
    _notifications = List.of(snap.notifications)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _recomputeDerived();
  }

  void _recomputeDerived() {
    final mine = ownActivities;
    _fitnessSeries = AnalyticsEngine.computeFitnessFreshness(mine, days: 90);
    _weeklySummaries = AnalyticsEngine.computeWeeklySummaries(mine, weeks: 12);
    _personalRecords = AnalyticsEngine.computePersonalRecords(mine);

    // Dynamically update challenge progress over the last 30 days
    final cutoff = DateTime.now().subtract(const Duration(days: 30));
    final recent = mine.where((a) => !a.startedAt.isBefore(cutoff)).toList();
    final totalKm =
        recent.fold<double>(0, (sum, a) => sum + a.distanceM / 1000.0);
    final totalEle = recent.fold<double>(0, (sum, a) => sum + a.elevationGainM);
    final maxSingleKm = recent.isEmpty
        ? 0.0
        : recent
            .map((a) => a.distanceM / 1000.0)
            .reduce((a, b) => a > b ? a : b);

    _challenges = _challenges.map((ch) {
      final double progress = switch (ch.metric) {
        ChallengeMetric.distanceKm => totalKm,
        ChallengeMetric.elevationM => totalEle,
        ChallengeMetric.activitiesCount => recent.length.toDouble(),
        ChallengeMetric.singleRunKm => maxSingleKm,
      };
      return ch.copyWith(currentProgress: progress);
    }).toList();
  }

  Future<void> toggleKudos(String activityId) async {
    final idx = _activities.indexWhere((a) => a.id == activityId);
    if (idx < 0) return;
    final current = _activities[idx];
    final liked = !current.likedByMe;
    final names = List<String>.of(current.kudosNames);
    if (liked && !names.contains(_athlete.name)) {
      names.insert(0, _athlete.name);
    } else if (!liked) {
      names.remove(_athlete.name);
    }
    final updated = current.copyWith(
      likedByMe: liked,
      kudosCount: (current.kudosCount + (liked ? 1 : -1)).clamp(0, 999999),
      kudosNames: names,
    );
    _activities[idx] = updated;
    notifyListeners();
    await _storage.updateActivity(updated);
  }

  Future<void> addComment(String activityId, String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    final idx = _activities.indexWhere((a) => a.id == activityId);
    if (idx < 0) return;
    final comment = ActivityComment(
      id: 'cmt_${DateTime.now().microsecondsSinceEpoch}',
      activityId: activityId,
      authorName: _athlete.name,
      authorInitials: _athlete.initials,
      authorAvatarColorHex: _athlete.avatarColorHex,
      text: clean,
      createdAt: DateTime.now(),
    );
    final updated = _activities[idx].copyWith(
      comments: [..._activities[idx].comments, comment],
    );
    _activities[idx] = updated;
    notifyListeners();
    await _storage.saveComment(comment);
  }

  Future<Activity> addActivity(Activity activity) async {
    final matched =
        AnalyticsEngine.matchSegments(activity.routePoints, _segments);
    final enriched = activity.copyWith(
      matchedSegmentIds: matched.isNotEmpty
          ? matched
          : activity.matchedSegmentIds,
    );

    _activities = [enriched, ..._activities]
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));

    // Update gear mileage if selected
    if (enriched.gearId != null) {
      final gi = _gear.indexWhere((g) => g.id == enriched.gearId);
      if (gi >= 0) {
        final updatedGear = _gear[gi].copyWith(
          currentKm: _gear[gi].currentKm + (enriched.distanceM / 1000.0),
        );
        _gear[gi] = updatedGear;
        await _storage.saveGear(updatedGear);
      }
    }

    _recomputeDerived();
    notifyListeners();
    await _storage.saveActivity(enriched);
    return enriched;
  }

  Future<void> updateActivity(Activity activity) async {
    final idx = _activities.indexWhere((a) => a.id == activity.id);
    if (idx < 0) return;
    _activities[idx] = activity;
    _activities.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    _recomputeDerived();
    notifyListeners();
    await _storage.updateActivity(activity);
  }

  Future<void> deleteActivity(String id) async {
    _activities.removeWhere((a) => a.id == id);
    _recomputeDerived();
    notifyListeners();
    await _storage.deleteActivity(id);
  }

  Future<void> saveRoute(SavedRoute route) async {
    final idx = _routes.indexWhere((r) => r.id == route.id);
    if (idx >= 0) {
      _routes[idx] = route;
    } else {
      _routes = [route, ..._routes];
    }
    notifyListeners();
    await _storage.saveRoute(route);
  }

  Future<void> toggleRouteStar(String routeId) async {
    final idx = _routes.indexWhere((r) => r.id == routeId);
    if (idx < 0) return;
    final updated = _routes[idx].copyWith(isStarred: !_routes[idx].isStarred);
    _routes[idx] = updated;
    notifyListeners();
    await _storage.saveRoute(updated);
  }

  Future<void> deleteRoute(String routeId) async {
    _routes.removeWhere((r) => r.id == routeId);
    notifyListeners();
    await _storage.deleteRoute(routeId);
  }

  Future<void> toggleSegmentStar(String segmentId) async {
    final idx = _segments.indexWhere((s) => s.id == segmentId);
    if (idx < 0) return;
    final updated =
        _segments[idx].copyWith(isStarred: !_segments[idx].isStarred);
    _segments[idx] = updated;
    notifyListeners();
    await _storage.saveSegment(updated);
  }

  Future<void> toggleChallengeJoin(String challengeId) async {
    final idx = _challenges.indexWhere((c) => c.id == challengeId);
    if (idx < 0) return;
    final curr = _challenges[idx];
    final joined = !curr.isJoined;
    final updated = curr.copyWith(
      isJoined: joined,
      participantsCount: curr.participantsCount + (joined ? 1 : -1),
    );
    _challenges[idx] = updated;
    notifyListeners();
    await _storage.saveChallenge(updated);
  }

  Future<void> toggleClubJoin(String clubId) async {
    final idx = _clubs.indexWhere((c) => c.id == clubId);
    if (idx < 0) return;
    final curr = _clubs[idx];
    final joined = !curr.isJoined;
    final updated = curr.copyWith(
      isJoined: joined,
      memberCount: curr.memberCount + (joined ? 1 : -1),
    );
    _clubs[idx] = updated;
    notifyListeners();
    await _storage.saveClub(updated);
  }

  Future<void> createClub({
    required String name,
    required String location,
    required String description,
    required SportType sportType,
  }) async {
    final club = Club(
      id: 'club_${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim(),
      location: location.trim(),
      description: description.trim(),
      sportType: sportType,
      memberCount: 1,
      accentColorHex: 0xFFC8FF00,
      isJoined: true,
      weeklyEvent: 'Weekend Group Session',
      leaderboard: [
        ClubMemberStat(
          name: _athlete.name,
          initials: _athlete.initials,
          avatarColorHex: _athlete.avatarColorHex,
          weeklyKm: currentWeekSummary.distanceKm,
          avgPaceSecPerKm: 285,
          elevationM: currentWeekSummary.elevationGainM,
          runsCount: currentWeekSummary.activityCount,
          isMe: true,
        ),
      ],
    );
    _clubs = [club, ..._clubs];
    notifyListeners();
    await _storage.saveClub(club);
  }

  Future<void> saveGear(GearItem item) async {
    if (item.isDefault) {
      _gear = _gear
          .map((g) => g.type == item.type && g.id != item.id
              ? g.copyWith(isDefault: false)
              : g)
          .toList();
    }
    final idx = _gear.indexWhere((g) => g.id == item.id);
    if (idx >= 0) {
      _gear[idx] = item;
    } else {
      _gear = [..._gear, item];
    }
    notifyListeners();
    await _storage.saveGear(item);
  }

  Future<void> deleteGear(String id) async {
    _gear.removeWhere((g) => g.id == id);
    notifyListeners();
    await _storage.deleteGear(id);
  }

  Future<void> saveGoal(TrainingGoal goal) async {
    final idx = _goals.indexWhere((g) => g.id == goal.id);
    if (idx >= 0) {
      _goals[idx] = goal;
    } else {
      _goals = [..._goals, goal];
    }
    notifyListeners();
    await _storage.saveGoal(goal);
  }

  Future<void> deleteGoal(String id) async {
    _goals.removeWhere((g) => g.id == id);
    notifyListeners();
    await _storage.deleteGoal(id);
  }

  double goalProgress(TrainingGoal goal) {
    final now = DateTime.now();
    final start = goal.period == GoalPeriod.weekly
        ? DateTime(now.year, now.month, now.day)
            .subtract(Duration(days: now.weekday - 1))
        : DateTime(now.year, 1, 1);

    final matching = ownActivities.where(
      (a) =>
          !a.startedAt.isBefore(start) &&
          (a.sportType == goal.sportType ||
              (goal.sportType == SportType.run &&
                  a.sportType == SportType.trailRun)),
    );
    return switch (goal.metric) {
      GoalMetric.distanceKm =>
        matching.fold<double>(0, (s, a) => s + a.distanceM / 1000.0),
      GoalMetric.timeHours =>
        matching.fold<double>(0, (s, a) => s + a.movingTimeSec / 3600.0),
      GoalMetric.elevationM =>
        matching.fold<double>(0, (s, a) => s + a.elevationGainM),
    };
  }

  Future<void> markAllNotificationsRead() async {
    _notifications =
        _notifications.map((n) => n.copyWith(isRead: true)).toList();
    notifyListeners();
    await _storage.saveNotifications(_notifications);
  }

  Future<void> updateSettings(AthleteSettings settings) async {
    _settings = settings;
    notifyListeners();
    await _storage.saveSettings(settings);
  }

  Future<void> updateAthlete(Athlete athlete) async {
    _athlete = athlete;
    notifyListeners();
    await _storage.saveAthlete(athlete);
  }

  Future<void> signInDemo() async {
    _isSignedIn = true;
    notifyListeners();
    await _storage.saveSignedIn(true);
  }

  Future<void> signOut() async {
    _isSignedIn = false;
    notifyListeners();
    await _storage.saveSignedIn(false);
  }

  Future<bool> registerAccount({
    required String name,
    required String email,
    required String password,
  }) async {
    final hash = _simpleHash(password);
    final parts = name.trim().split(RegExp(r'\s+'));
    final initials = parts.length >= 2
        ? '${parts.first[0]}${parts.last[0]}'.toUpperCase()
        : name.trim().substring(0, name.trim().length >= 2 ? 2 : 1).toUpperCase();
    final handle = '@${name.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '')}';
    final account = UserAccount(
      id: 'acc_${DateTime.now().microsecondsSinceEpoch}',
      email: email.trim().toLowerCase(),
      passwordHash: hash,
      displayName: name.trim(),
      handle: handle,
      createdAt: DateTime.now(),
    );
    await _storage.saveAccount(account);
    _athlete = _athlete.copyWith(
      name: account.displayName,
      handle: account.handle,
      initials: initials,
    );
    await _storage.saveAthlete(_athlete);
    _isSignedIn = true;
    await _storage.saveSignedIn(true);
    notifyListeners();
    return true;
  }

  Future<bool> loginAccount({
    required String email,
    required String password,
  }) async {
    final acc = await _storage.authenticate(email.trim(), _simpleHash(password));
    if (acc == null) return false;
    _athlete = _athlete.copyWith(
      name: acc.displayName,
      handle: acc.handle,
    );
    await _storage.saveAthlete(_athlete);
    _isSignedIn = true;
    await _storage.saveSignedIn(true);
    notifyListeners();
    return true;
  }

  Future<void> resetDemoData() async {
    await _storage.resetDatabase();
    final snap = await _storage.loadAllState();
    _applySnapshot(snap);
    notifyListeners();
  }

  String exportAllJson() {
    return const JsonEncoder.withIndent('  ').convert({
      'app': 'VoltRun',
      'exportedAt': DateTime.now().toIso8601String(),
      'athlete': _athlete.toJson(),
      'settings': _settings.toJson(),
      'activities': ownActivities.map((a) => a.toJson()).toList(),
      'routes': _routes.map((r) => r.toJson()).toList(),
      'gear': _gear.map((g) => g.toJson()).toList(),
      'goals': _goals.map((g) => g.toJson()).toList(),
    });
  }

  String _simpleHash(String input) {
    // Lightweight deterministic digest for offline local profile storage
    int hash = 5381;
    for (final code in utf8.encode('voltrun:$input')) {
      hash = ((hash << 5) + hash) + code;
      hash &= 0x7fffffff;
    }
    return hash.toRadixString(16);
  }
}

class VoltRunScope extends InheritedNotifier<VoltRunState> {
  const VoltRunScope({
    super.key,
    required VoltRunState state,
    required super.child,
  }) : super(notifier: state);

  static VoltRunState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<VoltRunScope>();
    assert(scope != null, 'VoltRunScope not found in widget tree');
    return scope!.notifier!;
  }
}
