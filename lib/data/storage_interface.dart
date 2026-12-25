import '../models/activity.dart';
import '../models/athlete.dart';
import '../models/route_model.dart';
import '../models/segment.dart';
import '../models/social.dart';

class VoltRunSnapshot {
  final bool isSignedIn;
  final Athlete athlete;
  final AthleteSettings settings;
  final List<Activity> activities;
  final List<SavedRoute> routes;
  final List<Segment> segments;
  final List<Club> clubs;
  final List<Challenge> challenges;
  final List<GearItem> gear;
  final List<TrainingGoal> goals;
  final List<AppNotification> notifications;

  const VoltRunSnapshot({
    required this.isSignedIn,
    required this.athlete,
    required this.settings,
    required this.activities,
    required this.routes,
    required this.segments,
    required this.clubs,
    required this.challenges,
    required this.gear,
    required this.goals,
    required this.notifications,
  });
}

abstract class VoltRunStorage {
  Future<void> init();
  Future<VoltRunSnapshot> loadAllState();
  Future<void> saveActivity(Activity activity);
  Future<void> updateActivity(Activity activity);
  Future<void> deleteActivity(String id);
  Future<void> saveComment(ActivityComment comment);
  Future<void> saveRoute(SavedRoute route);
  Future<void> deleteRoute(String id);
  Future<void> saveSegment(Segment segment);
  Future<void> saveGear(GearItem item);
  Future<void> deleteGear(String id);
  Future<void> saveGoal(TrainingGoal goal);
  Future<void> deleteGoal(String id);
  Future<void> saveClub(Club club);
  Future<void> saveChallenge(Challenge challenge);
  Future<void> saveSettings(AthleteSettings settings);
  Future<void> saveAthlete(Athlete athlete);
  Future<void> saveSignedIn(bool signedIn);
  Future<void> saveNotifications(List<AppNotification> notifications);
  Future<void> saveAccount(UserAccount account);
  Future<UserAccount?> authenticate(String email, String passwordHash);
  Future<void> resetDatabase();
}
