import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/kaden_database.dart';
import '../database/sample_data_factory.dart';
import '../models/activity.dart';
import '../models/analytics_models.dart';
import '../models/app_settings.dart';
import '../models/interval_workout.dart';
import '../models/personal_segment.dart';
import '../models/saved_route.dart';
import '../models/shoe.dart';
import '../services/analytics_engine.dart';

/// Override to `true` in widget tests so flutter_map skips network tile requests.
final useOfflineTestTilesProvider = Provider<bool>((ref) => false);

/// Active database repository (override with InMemoryKadenRepository in tests).
final repositoryProvider = Provider<KadenRepository>(
  (ref) => createPlatformRepository(),
);

/// Currently selected bottom navigation index: 0=Home, 1=Maps, 2=Workout, 3=You.
class SelectedTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) => state = index.clamp(0, 3);
}

final selectedTabProvider =
    NotifierProvider<SelectedTabNotifier, int>(SelectedTabNotifier.new);

/// Currently selected sport type on the Workout hub & live recorder.
class SelectedSportNotifier extends Notifier<ActivityType> {
  @override
  ActivityType build() => ActivityType.run;

  void select(ActivityType type) => state = type;
}

final selectedSportProvider =
    NotifierProvider<SelectedSportNotifier, ActivityType>(
  SelectedSportNotifier.new,
);

/// Optional structured interval workout loaded onto the live recording cockpit.
class ActiveWorkoutNotifier extends Notifier<StructuredWorkout?> {
  @override
  StructuredWorkout? build() => null;

  void select(StructuredWorkout? workout) => state = workout;
}

final activeWorkoutProvider =
    NotifierProvider<ActiveWorkoutNotifier, StructuredWorkout?>(
  ActiveWorkoutNotifier.new,
);

/// Optional GPX route loaded onto the Record cockpit for breadcrumb navigation.
class ActiveBreadcrumbRouteNotifier extends Notifier<SavedRoute?> {
  @override
  SavedRoute? build() => null;

  void select(SavedRoute? route) => state = route;
}

final activeBreadcrumbRouteProvider =
    NotifierProvider<ActiveBreadcrumbRouteNotifier, SavedRoute?>(
  ActiveBreadcrumbRouteNotifier.new,
);

/// Settings state backed by local storage.
class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => const AppSettings();

  Future<void> hydrate() async {
    state = await ref.read(repositoryProvider).loadSettings();
  }

  Future<void> update(AppSettings next) async {
    state = next;
    await ref.read(repositoryProvider).saveSettings(next);
  }

  Future<void> setThemeMode(KadenThemeMode mode) =>
      update(state.copyWith(themeMode: mode));

  Future<void> setUnit(DistanceUnit unit) => update(state.copyWith(unit: unit));

  Future<void> setAutoPause(bool value) =>
      update(state.copyWith(autoPauseEnabled: value));

  Future<void> setAudioCues(bool value) =>
      update(state.copyWith(audioCuesEnabled: value));

  Future<void> setDefaultShoe(String? shoeId) =>
      update(state.copyWith(defaultShoeId: shoeId));

  Future<void> updateProfile({
    required String displayName,
    required String avatarInitials,
    int? avatarColorValue,
  }) =>
      update(
        state.copyWith(
          displayName: displayName.trim().isEmpty
              ? 'Kaden Athlete'
              : displayName.trim(),
          avatarInitials: avatarInitials.trim().isEmpty
              ? 'KA'
              : avatarInitials.trim().toUpperCase(),
          avatarColorValue: avatarColorValue,
        ),
      );
}

final settingsProvider =
    NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

/// Local activities list backed by SQLite / in-memory repository.
class ActivitiesNotifier extends Notifier<List<Activity>> {
  @override
  List<Activity> build() => const [];

  Future<void> hydrate() async {
    state = await ref.read(repositoryProvider).loadActivities();
  }

  Future<void> save(Activity activity) async {
    await ref.read(repositoryProvider).upsertActivity(activity);
    state = await ref.read(repositoryProvider).loadActivities();
  }

  Future<void> delete(String id) async {
    await ref.read(repositoryProvider).deleteActivity(id);
    state = state.where((a) => a.id != id).toList();
  }
}

final activitiesProvider =
    NotifierProvider<ActivitiesNotifier, List<Activity>>(ActivitiesNotifier.new);

/// Running shoes list backed by local DB.
class ShoesNotifier extends Notifier<List<RunningShoe>> {
  @override
  List<RunningShoe> build() => const [];

  Future<void> hydrate() async {
    state = await ref.read(repositoryProvider).loadShoes();
  }

  Future<void> save(RunningShoe shoe) async {
    await ref.read(repositoryProvider).upsertShoe(shoe);
    state = await ref.read(repositoryProvider).loadShoes();
  }

  Future<void> delete(String id) async {
    await ref.read(repositoryProvider).deleteShoe(id);
    state = state.where((s) => s.id != id).toList();
  }
}

final shoesProvider =
    NotifierProvider<ShoesNotifier, List<RunningShoe>>(ShoesNotifier.new);

/// Saved GPX routes list backed by local DB.
class SavedRoutesNotifier extends Notifier<List<SavedRoute>> {
  @override
  List<SavedRoute> build() => const [];

  Future<void> hydrate() async {
    state = await ref.read(repositoryProvider).loadRoutes();
  }

  Future<void> save(SavedRoute route) async {
    await ref.read(repositoryProvider).upsertRoute(route);
    state = await ref.read(repositoryProvider).loadRoutes();
  }

  Future<void> delete(String id) async {
    await ref.read(repositoryProvider).deleteRoute(id);
    state = state.where((r) => r.id != id).toList();
    if (ref.read(activeBreadcrumbRouteProvider)?.id == id) {
      ref.read(activeBreadcrumbRouteProvider.notifier).select(null);
    }
  }
}

final savedRoutesProvider =
    NotifierProvider<SavedRoutesNotifier, List<SavedRoute>>(
  SavedRoutesNotifier.new,
);

/// Local personal segments backed by local DB.
class PersonalSegmentsNotifier extends Notifier<List<PersonalSegment>> {
  @override
  List<PersonalSegment> build() => const [];

  Future<void> hydrate() async {
    state = await ref.read(repositoryProvider).loadSegments();
  }

  Future<void> save(PersonalSegment seg) async {
    await ref.read(repositoryProvider).upsertSegment(seg);
    state = await ref.read(repositoryProvider).loadSegments();
  }
}

final personalSegmentsProvider =
    NotifierProvider<PersonalSegmentsNotifier, List<PersonalSegment>>(
  PersonalSegmentsNotifier.new,
);

/// Unfinished crash-recovery draft run loaded on app boot.
class DraftSessionNotifier extends Notifier<Map<String, dynamic>?> {
  @override
  Map<String, dynamic>? build() => null;

  Future<void> hydrate() async {
    state = await ref.read(repositoryProvider).loadDraftSession();
  }

  Future<void> clear() async {
    await ref.read(repositoryProvider).clearDraftSession();
    state = null;
  }

  void setDraft(Map<String, dynamic>? draft) {
    state = draft;
  }
}

final draftSessionProvider =
    NotifierProvider<DraftSessionNotifier, Map<String, dynamic>?>(
  DraftSessionNotifier.new,
);

// ── Derived Analytics Providers ───────────────────────────────────────────────

final personalRecordsProvider = Provider<List<PersonalRecord>>((ref) {
  final acts = ref.watch(activitiesProvider);
  return AnalyticsEngine.detectPersonalRecords(acts);
});

final shoeSummariesProvider = Provider<List<ShoeUsageSummary>>((ref) {
  final shoes = ref.watch(shoesProvider);
  final acts = ref.watch(activitiesProvider);
  return AnalyticsEngine.computeShoeSummaries(shoes, acts);
});

final fitnessFreshnessProvider = Provider<List<FitnessDayPoint>>((ref) {
  final acts = ref.watch(activitiesProvider);
  return AnalyticsEngine.computeFitnessFreshness(acts, days: 60);
});

/// Helper orchestrating boot hydration, sample loading, and JSON backup import/export.
class KadenDataActions {
  final WidgetRef ref;
  const KadenDataActions(this.ref);

  static Future<void> hydrateAll(ProviderContainer container) async {
    await container.read(settingsProvider.notifier).hydrate();
    await container.read(shoesProvider.notifier).hydrate();
    await container.read(savedRoutesProvider.notifier).hydrate();
    await container.read(personalSegmentsProvider.notifier).hydrate();
    await container.read(activitiesProvider.notifier).hydrate();
    await container.read(draftSessionProvider.notifier).hydrate();
  }

  Future<void> loadSampleDataset() async {
    final repo = ref.read(repositoryProvider);
    final sample = SampleDataFactory.buildSampleDataset();
    for (final shoe in sample.shoes) {
      await repo.upsertShoe(shoe);
    }
    for (final route in sample.routes) {
      await repo.upsertRoute(route);
    }
    for (final seg in sample.segments) {
      await repo.upsertSegment(seg);
    }
    for (final act in sample.activities) {
      await repo.upsertActivity(act);
    }
    final settings = ref.read(settingsProvider);
    if (settings.defaultShoeId == null && sample.shoes.isNotEmpty) {
      await ref
          .read(settingsProvider.notifier)
          .setDefaultShoe(sample.shoes.first.id);
    }
    await ref.read(shoesProvider.notifier).hydrate();
    await ref.read(savedRoutesProvider.notifier).hydrate();
    await ref.read(personalSegmentsProvider.notifier).hydrate();
    await ref.read(activitiesProvider.notifier).hydrate();
  }

  Future<String> exportBackupJson() async {
    return ref.read(repositoryProvider).exportFullBackupJson();
  }

  Future<void> restoreBackupJson(String jsonContent) async {
    await ref.read(repositoryProvider).importFullBackupJson(jsonContent);
    await ref.read(settingsProvider.notifier).hydrate();
    await ref.read(shoesProvider.notifier).hydrate();
    await ref.read(savedRoutesProvider.notifier).hydrate();
    await ref.read(personalSegmentsProvider.notifier).hydrate();
    await ref.read(activitiesProvider.notifier).hydrate();
  }
}
