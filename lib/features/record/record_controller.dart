import 'dart:async';
import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/activity.dart';
import '../../core/models/app_settings.dart';
import '../../core/providers/kaden_providers.dart';
import '../../core/services/analytics_engine.dart';
import '../../core/services/audio_cue_service.dart';
import '../../core/services/foreground_tracker.dart';
import '../../core/services/formatters.dart';
import '../../core/services/gps_filter.dart';
import '../../core/services/gps_service.dart';

enum RecordingPhase { idle, recording, paused }

class RecordState {
  final RecordingPhase phase;
  final List<TrackPoint> points;
  final List<LapMarker> laps;
  final int movingTimeSec;
  final int elapsedTimeSec;
  final double distanceM;
  final double elevationGainM;
  final double elevationLossM;
  final double currentPaceSecPerKm;
  final double avgPaceSecPerKm;
  final double gpsAccuracyM;
  final bool autoPausedNow;
  final bool indoorSim;
  final bool hasGpsLock;
  final String? errorMessage;

  const RecordState({
    this.phase = RecordingPhase.idle,
    this.points = const [],
    this.laps = const [],
    this.movingTimeSec = 0,
    this.elapsedTimeSec = 0,
    this.distanceM = 0.0,
    this.elevationGainM = 0.0,
    this.elevationLossM = 0.0,
    this.currentPaceSecPerKm = 0.0,
    this.avgPaceSecPerKm = 0.0,
    this.gpsAccuracyM = 0.0,
    this.autoPausedNow = false,
    this.indoorSim = false,
    this.hasGpsLock = false,
    this.errorMessage,
  });

  bool get isActive => phase != RecordingPhase.idle;

  RecordState copyWith({
    RecordingPhase? phase,
    List<TrackPoint>? points,
    List<LapMarker>? laps,
    int? movingTimeSec,
    int? elapsedTimeSec,
    double? distanceM,
    double? elevationGainM,
    double? elevationLossM,
    double? currentPaceSecPerKm,
    double? avgPaceSecPerKm,
    double? gpsAccuracyM,
    bool? autoPausedNow,
    bool? indoorSim,
    bool? hasGpsLock,
    Object? errorMessage = _unset,
  }) {
    return RecordState(
      phase: phase ?? this.phase,
      points: points ?? this.points,
      laps: laps ?? this.laps,
      movingTimeSec: movingTimeSec ?? this.movingTimeSec,
      elapsedTimeSec: elapsedTimeSec ?? this.elapsedTimeSec,
      distanceM: distanceM ?? this.distanceM,
      elevationGainM: elevationGainM ?? this.elevationGainM,
      elevationLossM: elevationLossM ?? this.elevationLossM,
      currentPaceSecPerKm: currentPaceSecPerKm ?? this.currentPaceSecPerKm,
      avgPaceSecPerKm: avgPaceSecPerKm ?? this.avgPaceSecPerKm,
      gpsAccuracyM: gpsAccuracyM ?? this.gpsAccuracyM,
      autoPausedNow: autoPausedNow ?? this.autoPausedNow,
      indoorSim: indoorSim ?? this.indoorSim,
      hasGpsLock: hasGpsLock ?? this.hasGpsLock,
      errorMessage: identical(errorMessage, _unset)
          ? this.errorMessage
          : errorMessage as String?,
    );
  }
}

const Object _unset = Object();

class RecordController extends Notifier<RecordState> {
  Timer? _clockTimer;
  Timer? _simTimer;
  ProviderSubscription<GpsLocationState>? _gpsStateSub;
  final AudioCueService _audioCues = AudioCueService();
  List<TrackPoint> _simTrack = const [];
  int _simIndex = 0;
  int _lastAnnouncedKm = 0;
  int _lastDraftSaveSec = 0;
  int _lastNotifUpdateSec = 0;
  DateTime? _startedAt;
  double _lastLapDistM = 0.0;
  int _lastLapMovingSec = 0;

  @override
  RecordState build() {
    ref.onDispose(() {
      _stopStreams();
      _audioCues.dispose();
    });
    return const RecordState();
  }

  void setIndoorSim(bool value) {
    if (state.isActive) return;
    state = state.copyWith(indoorSim: value, errorMessage: null);
  }

  void clearError() {
    state = state.copyWith(errorMessage: null);
  }

  Future<void> start() async {
    if (state.phase == RecordingPhase.recording) return;
    _startedAt ??= DateTime.now();
    _lastAnnouncedKm = 0;
    _lastDraftSaveSec = 0;
    _lastNotifUpdateSec = 0;
    _lastLapDistM = 0.0;
    _lastLapMovingSec = 0;

    state = state.copyWith(
      phase: RecordingPhase.recording,
      points: const [],
      laps: const [],
      movingTimeSec: 0,
      elapsedTimeSec: 0,
      distanceM: 0.0,
      elevationGainM: 0.0,
      elevationLossM: 0.0,
      currentPaceSecPerKm: 0.0,
      avgPaceSecPerKm: 0.0,
      autoPausedNow: false,
      errorMessage: null,
    );

    _startClock();
    if (state.indoorSim) {
      _startIndoorSimulator();
    } else {
      await _startRealGps();
    }

    await ForegroundTrackerService.startNotification(
      title: 'Kaden — Recording Run',
      text: '0.00 km · 0:00',
    );
  }

  void pause() {
    if (state.phase != RecordingPhase.recording) return;
    state = state.copyWith(
      phase: RecordingPhase.paused,
      currentPaceSecPerKm: 0.0,
      autoPausedNow: false,
    );
    _persistDraft();
    ForegroundTrackerService.updateNotification(
      title: 'Kaden — Paused',
      text: _notificationSummary(),
    );
  }

  void resume() {
    if (state.phase != RecordingPhase.paused) return;
    state = state.copyWith(
      phase: RecordingPhase.recording,
      autoPausedNow: false,
    );
    ForegroundTrackerService.updateNotification(
      title: 'Kaden — Recording Run',
      text: _notificationSummary(),
    );
  }

  void recordLap() {
    if (!state.isActive) return;
    final lapDist = math.max(0.0, state.distanceM - _lastLapDistM);
    final lapTime = math.max(0, state.movingTimeSec - _lastLapMovingSec);
    final lapPace =
        lapDist > 10.0 && lapTime > 0 ? (lapTime / lapDist) * 1000.0 : state.avgPaceSecPerKm;
    final nextLap = LapMarker(
      lapNumber: state.laps.length + 1,
      elapsedSec: state.elapsedTimeSec,
      distanceM: lapDist,
      lapPaceSecPerKm: lapPace,
    );
    _lastLapDistM = state.distanceM;
    _lastLapMovingSec = state.movingTimeSec;
    state = state.copyWith(laps: [...state.laps, nextLap]);
    _persistDraft();
  }

  void restoreFromDraft(Map<String, dynamic> draft) {
    final pts = ((draft['points'] as List?) ?? const [])
        .map((e) => TrackPoint.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final laps = ((draft['laps'] as List?) ?? const [])
        .map((e) => LapMarker.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    _startedAt =
        DateTime.tryParse(draft['startedAt'] as String? ?? '') ?? DateTime.now();
    final dist = (draft['distanceM'] as num?)?.toDouble() ??
        AnalyticsEngine.totalDistanceMeters(pts);
    final moving = (draft['movingTimeSec'] as num?)?.toInt() ?? 0;
    final elapsed = (draft['elapsedTimeSec'] as num?)?.toInt() ?? moving;
    final ele = AnalyticsEngine.computeElevation(pts);
    final avgPace = dist > 0 && moving > 0 ? (moving / dist) * 1000.0 : 0.0;

    state = RecordState(
      phase: RecordingPhase.paused,
      points: pts,
      laps: laps,
      movingTimeSec: moving,
      elapsedTimeSec: elapsed,
      distanceM: dist,
      elevationGainM: ele.gain,
      elevationLossM: ele.loss,
      avgPaceSecPerKm: avgPace,
      hasGpsLock: pts.isNotEmpty,
      gpsAccuracyM: pts.isNotEmpty ? pts.last.accuracyM : 0.0,
    );
    _startClock();
  }

  /// Builds the final Activity object before persisting, without clearing state until saved/discarded.
  Activity buildPendingActivity({
    required String title,
    required String notes,
    required ActivityType type,
    String? shoeId,
  }) {
    final settings = ref.read(settingsProvider);
    final pts = state.points;
    final distM = state.distanceM > 0
        ? state.distanceM
        : AnalyticsEngine.totalDistanceMeters(pts);
    final ele = AnalyticsEngine.computeElevation(pts);
    final moving = state.movingTimeSec;
    final elapsed = math.max(moving, state.elapsedTimeSec);
    final avgPace =
        distM > 0 && moving > 0 ? (moving / distM) * 1000.0 : 0.0;
    final gap = AnalyticsEngine.averageGapFromPoints(pts, avgPace);
    final maxPace = AnalyticsEngine.computeMaxPaceSecPerKm(pts);
    final splits = AnalyticsEngine.computeSplits(pts);
    final calories = AnalyticsEngine.estimateCalories(
      distanceM: distM,
      elevationGainM: ele.gain,
      weightKg: settings.weightKg,
    );
    final effort = AnalyticsEngine.estimateRelativeEffort(
      movingTimeSec: moving,
      avgPaceSecPerKm: avgPace,
      elevationGainM: ele.gain,
    );

    final candidate = Activity(
      id: 'act_${DateTime.now().microsecondsSinceEpoch}',
      title: title.trim().isEmpty ? '${type.label} Session' : title.trim(),
      notes: notes.trim(),
      type: type,
      startedAt: _startedAt ?? DateTime.now(),
      distanceM: distM,
      movingTimeSec: moving,
      elapsedTimeSec: elapsed,
      elevationGainM: ele.gain,
      elevationLossM: ele.loss,
      avgPaceSecPerKm: avgPace,
      gapSecPerKm: gap,
      maxPaceSecPerKm: maxPace,
      estimatedCalories: calories,
      relativeEffort: effort,
      shoeId: shoeId,
      hasPr: false,
      trackPoints: pts,
      splits: splits,
      laps: state.laps,
    );

    final existing = ref.read(activitiesProvider);
    final prs = AnalyticsEngine.detectPersonalRecords([...existing, candidate]);
    final isPr = prs.any((p) => p.activityId == candidate.id);
    return candidate.copyWith(hasPr: isPr);
  }

  Future<void> finishAndReset() async {
    _stopStreams();
    await ForegroundTrackerService.stopNotification();
    await ref.read(draftSessionProvider.notifier).clear();
    _startedAt = null;
    _simIndex = 0;
    _lastAnnouncedKm = 0;
    state = RecordState(indoorSim: state.indoorSim);
  }

  void _startClock() {
    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!state.isActive) return;
      final nextElapsed = state.elapsedTimeSec + 1;
      final shouldAdvanceMoving =
          state.phase == RecordingPhase.recording && !state.autoPausedNow;
      final nextMoving =
          shouldAdvanceMoving ? state.movingTimeSec + 1 : state.movingTimeSec;
      final avgPace = state.distanceM > 5 && nextMoving > 0
          ? (nextMoving / state.distanceM) * 1000.0
          : 0.0;
      state = state.copyWith(
        elapsedTimeSec: nextElapsed,
        movingTimeSec: nextMoving,
        avgPaceSecPerKm: avgPace,
      );

      // Periodic crash-recovery auto-save every 10 seconds
      if (nextElapsed - _lastDraftSaveSec >= 10 && state.points.isNotEmpty) {
        _lastDraftSaveSec = nextElapsed;
        _persistDraft();
      }
      // Update foreground notification every 3 seconds
      if (nextElapsed - _lastNotifUpdateSec >= 3) {
        _lastNotifUpdateSec = nextElapsed;
        ForegroundTrackerService.updateNotification(
          title: state.phase == RecordingPhase.paused
              ? 'Kaden — Paused'
              : 'Kaden — Recording Run',
          text: _notificationSummary(),
        );
      }
    });
  }

  Future<void> _startRealGps() async {
    final notifier = ref.read(locationProvider.notifier);
    await notifier.ensureStarted();
    final initial = ref.read(locationProvider);
    if (initial.needsAction) {
      state = state.copyWith(
        errorMessage: initial.errorMessage ??
            'Location permission unavailable. Grant GPS access or toggle Indoor Sim.',
      );
    } else if (initial.position != null) {
      _ingestFix(
        lat: initial.position!.lat,
        lng: initial.position!.lng,
        elevationM: initial.position!.elevationM,
        accuracyM: initial.position!.accuracyM,
      );
    }

    _gpsStateSub?.close();
    _gpsStateSub = ref.listen<GpsLocationState>(
      locationProvider,
      (prev, next) {
        if (state.indoorSim || state.phase != RecordingPhase.recording) return;
        if (next.needsAction) {
          state = state.copyWith(errorMessage: next.errorMessage);
          return;
        }
        final fix = next.position;
        if (fix != null) {
          _ingestFix(
            lat: fix.lat,
            lng: fix.lng,
            elevationM: fix.elevationM,
            accuracyM: fix.accuracyM,
          );
        }
      },
    );
  }

  void _startIndoorSimulator() {
    _simTimer?.cancel();
    _simTrack = ForegroundTrackerService.buildIndoorSimulatorTrack(loops: 6);
    _simIndex = 0;
    if (_simTrack.isNotEmpty) {
      final first = _simTrack.first;
      _ingestFix(
        lat: first.lat,
        lng: first.lng,
        elevationM: first.elevationM,
        accuracyM: 3.5,
      );
      _simIndex = 1;
    }
    _simTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (state.phase != RecordingPhase.recording) return;
      if (_simTrack.isEmpty) return;
      final pt = _simTrack[_simIndex % _simTrack.length];
      _simIndex++;
      _ingestFix(
        lat: pt.lat,
        lng: pt.lng,
        elevationM: pt.elevationM,
        accuracyM: pt.accuracyM,
      );
    });
  }

  void _ingestFix({
    required double lat,
    required double lng,
    required double elevationM,
    required double accuracyM,
  }) {
    if (state.phase != RecordingPhase.recording) return;

    final candidate = TrackPoint(
      lat: lat,
      lng: lng,
      elevationM: elevationM,
      timestampSec: state.elapsedTimeSec,
      accuracyM: accuracyM,
    );

    final prev = state.points.isEmpty ? null : state.points.last;
    final settings = ref.read(settingsProvider);

    if (prev != null) {
      final dt = math.max(1, candidate.timestampSec - prev.timestampSec);
      final stepDist = GpsFilter.haversineMeters(
        prev.lat,
        prev.lng,
        candidate.lat,
        candidate.lng,
      );
      final speed = stepDist / dt;
      if (settings.autoPauseEnabled &&
          stepDist >= GpsFilter.minDisplacementM &&
          speed < GpsFilter.defaultAutoPauseThresholdMps) {
        state = state.copyWith(
          autoPausedNow: true,
          gpsAccuracyM: accuracyM,
          hasGpsLock: true,
        );
        return;
      }
    }

    if (!GpsFilter.isValidPoint(prev, candidate)) {
      state = state.copyWith(
        gpsAccuracyM: accuracyM,
        hasGpsLock: accuracyM < kGpsLockAccuracyThresholdM,
      );
      return;
    }

    final nextPoints = [...state.points, candidate];
    final nextDist = prev == null
        ? state.distanceM
        : state.distanceM +
            GpsFilter.haversineMeters(
              prev.lat,
              prev.lng,
              candidate.lat,
              candidate.lng,
            );
    final ele = AnalyticsEngine.computeElevation(nextPoints);

    double currentPace = state.avgPaceSecPerKm;
    if (prev != null) {
      final dt = math.max(1, candidate.timestampSec - prev.timestampSec);
      final d = GpsFilter.haversineMeters(
        prev.lat,
        prev.lng,
        candidate.lat,
        candidate.lng,
      );
      if (d > 1.5) {
        currentPace = ((dt / d) * 1000.0).clamp(150.0, 900.0);
      }
    }

    final avgPace = nextDist > 5 && state.movingTimeSec > 0
        ? (state.movingTimeSec / nextDist) * 1000.0
        : currentPace;

    state = state.copyWith(
      points: nextPoints,
      distanceM: nextDist,
      elevationGainM: ele.gain,
      elevationLossM: ele.loss,
      currentPaceSecPerKm: currentPace,
      avgPaceSecPerKm: avgPace,
      gpsAccuracyM: accuracyM,
      hasGpsLock: accuracyM < kGpsLockAccuracyThresholdM,
      autoPausedNow: false,
    );

    // Optional per-km / per-mile audio split cue
    if (settings.audioCuesEnabled) {
      final unitMeters =
          settings.unit == DistanceUnit.mi ? 1609.344 : 1000.0;
      final completed = (nextDist / unitMeters).floor();
      if (completed > _lastAnnouncedKm) {
        _lastAnnouncedKm = completed;
        _audioCues.announceSplit(
          splitNumber: completed,
          splitPaceSecPerKm: avgPace > 0 ? avgPace : currentPace,
          unit: settings.unit,
        );
      }
    }
  }

  String _notificationSummary() {
    final unit = ref.read(settingsProvider).unit;
    final dist = KadenFormatters.distanceWithUnit(state.distanceM, unit);
    final time = KadenFormatters.duration(state.movingTimeSec);
    return '$dist · $time';
  }

  void _persistDraft() {
    final payload = {
      'startedAt': (_startedAt ?? DateTime.now()).toIso8601String(),
      'distanceM': state.distanceM,
      'movingTimeSec': state.movingTimeSec,
      'elapsedTimeSec': state.elapsedTimeSec,
      'points': state.points.map((p) => p.toJson()).toList(),
      'laps': state.laps.map((l) => l.toJson()).toList(),
    };
    ref.read(repositoryProvider).saveDraftSession(payload);
    ref.read(draftSessionProvider.notifier).setDraft(payload);
  }

  void _stopStreams() {
    _clockTimer?.cancel();
    _clockTimer = null;
    _simTimer?.cancel();
    _simTimer = null;
    _gpsStateSub?.close();
    _gpsStateSub = null;
  }
}

final recordControllerProvider =
    NotifierProvider<RecordController, RecordState>(RecordController.new);
