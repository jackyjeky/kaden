import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';
import '../../core/models/activity.dart';
import '../../core/providers/kaden_providers.dart';
import '../../core/services/formatters.dart';
import '../../core/services/gps_service.dart';
import '../../core/theme/kaden_colors.dart';
import '../../core/theme/kaden_theme.dart';
import '../../core/theme/kaden_typography.dart';
import '../../core/widgets/gps_status_widgets.dart';
import '../../core/widgets/kaden_map_view.dart';
import '../../core/widgets/stat_block.dart';
import '../activity_detail/activity_detail_screen.dart';
import 'record_controller.dart';

/// Full-Screen Live GPS Recording Cockpit (OLED black bottom half + live CartoDB map).
class RecordScreen extends ConsumerStatefulWidget {
  const RecordScreen({super.key});

  @override
  ConsumerState<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends ConsumerState<RecordScreen>
    with SingleTickerProviderStateMixin {
  final MapController _mapController = MapController();
  late final AnimationController _holdCtrl;
  bool _followUser = true;
  bool _mapReady = false;
  bool _hasSnappedToGps = false;

  @override
  void initState() {
    super.initState();
    _holdCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _holdCtrl.reset();
          _openSaveSheet();
        }
      });

    // Immediately trigger hardware GPS permission & streaming on screen open.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(locationProvider.notifier).ensureStarted();
      }
    });
  }

  @override
  void dispose() {
    _holdCtrl.dispose();
    super.dispose();
  }

  void _onMapReady() {
    _mapReady = true;
    final rec = ref.read(recordControllerProvider);
    if (rec.indoorSim && rec.points.isNotEmpty) {
      final last = rec.points.last;
      _safeMove(LatLng(last.lat, last.lng), 16.0);
      return;
    }
    final pos = ref.read(locationProvider).position;
    if (pos != null && (!_hasSnappedToGps || _followUser)) {
      _hasSnappedToGps = true;
      _safeMove(LatLng(pos.lat, pos.lng), 16.0);
    }
  }

  void _safeMove(LatLng target, double zoom) {
    if (!_mapReady) return;
    try {
      _mapController.move(target, zoom);
    } catch (_) {
      // Safe guard before map controller attaches on first frame.
    }
  }

  Future<void> _openSaveSheet() async {
    final rec = ref.read(recordControllerProvider);
    if (rec.phase == RecordingPhase.recording) {
      ref.read(recordControllerProvider.notifier).pause();
    }
    final result = await showModalBottomSheet<String?>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _SaveRunSheet(),
    );
    if (!mounted) return;
    if (result == 'discard') {
      await ref.read(recordControllerProvider.notifier).finishAndReset();
      return;
    }
    if (result != null && result.isNotEmpty) {
      await ref.read(recordControllerProvider.notifier).finishAndReset();
      if (!mounted) return;
      ref.read(activeWorkoutProvider.notifier).select(null);
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      ref.read(selectedTabProvider.notifier).select(0);
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ActivityDetailScreen(activityId: result),
        ),
      );
    }
  }

  void _recenter(RecordState state, GpsLocationState gpsState) {
    setState(() => _followUser = true);
    final breadcrumb = ref.read(activeBreadcrumbRouteProvider);
    if (state.indoorSim && state.points.isNotEmpty) {
      final last = state.points.last;
      _safeMove(LatLng(last.lat, last.lng), 16.0);
    } else if (gpsState.position != null) {
      _safeMove(
        LatLng(gpsState.position!.lat, gpsState.position!.lng),
        16.0,
      );
    } else if (state.points.isNotEmpty) {
      final last = state.points.last;
      _safeMove(LatLng(last.lat, last.lng), 16.0);
    } else if (breadcrumb != null && breadcrumb.points.isNotEmpty) {
      final first = breadcrumb.points.first;
      _safeMove(LatLng(first.lat, first.lng), 14.8);
    } else {
      ref.read(locationProvider.notifier).retry();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = KadenPalette.of(context);
    final rec = ref.watch(recordControllerProvider);
    final ctrl = ref.read(recordControllerProvider.notifier);
    final settings = ref.watch(settingsProvider);
    final gpsState = ref.watch(locationProvider);
    final breadcrumb = ref.watch(activeBreadcrumbRouteProvider);
    final activeWorkout = ref.watch(activeWorkoutProvider);
    final canPop = Navigator.of(context).canPop();

    // Snap map camera on first real GPS fix and while follow-mode is active.
    ref.listen<GpsLocationState>(locationProvider, (prev, next) {
      if (rec.indoorSim) return;
      if (next.position != null && _mapReady && (!_hasSnappedToGps || _followUser)) {
        _hasSnappedToGps = true;
        _safeMove(LatLng(next.position!.lat, next.position!.lng), 16.0);
      }
    });

    // When Indoor Sim is active, follow simulated coordinates.
    ref.listen<RecordState>(recordControllerProvider, (prev, next) {
      if (next.indoorSim &&
          next.points.isNotEmpty &&
          _mapReady &&
          _followUser &&
          (prev == null || prev.points.length != next.points.length)) {
        final last = next.points.last;
        _safeMove(LatLng(last.lat, last.lng), 16.0);
      }
    });

    // Determine live blue/white marker position truthfully:
    // - If Indoor Sim ON and recording: simulated track point
    // - Otherwise: ONLY real hardware GPS coordinate (never fake Jakarta!)
    final TrackPoint? liveMarker = rec.indoorSim && rec.points.isNotEmpty
        ? rec.points.last
        : (gpsState.position != null
            ? TrackPoint(
                lat: gpsState.position!.lat,
                lng: gpsState.position!.lng,
                elevationM: gpsState.position!.elevationM,
                timestampSec: rec.elapsedTimeSec,
                accuracyM: gpsState.position!.accuracyM,
              )
            : null);

    final displayedPace = rec.phase == RecordingPhase.recording &&
            rec.currentPaceSecPerKm > 0
        ? rec.currentPaceSecPerKm
        : rec.avgPaceSecPerKm;

    // Active structured workout cue
    String? activeCueText;
    if (activeWorkout != null && activeWorkout.steps.isNotEmpty) {
      int acc = 0;
      for (final step in activeWorkout.steps) {
        acc += step.durationSec;
        if (rec.movingTimeSec < acc) {
          activeCueText = '${step.label}: ${step.cueText}';
          break;
        }
      }
      activeCueText ??= 'Workout complete — cool down & save!';
    }

    return Scaffold(
      backgroundColor: p.scaffold,
      body: Column(
        children: [
          // Top half: Live CartoDB Dark Matter map centered on real GPS dot
          Expanded(
            flex: 5,
            child: Stack(
              children: [
                Positioned.fill(
                  child: KadenMapView(
                    mapController: _mapController,
                    onMapReady: _onMapReady,
                    autoFitBounds: false,
                    primaryRoute: rec.points,
                    breadcrumbRoute: breadcrumb?.points ?? const [],
                    livePosition: liveMarker,
                    showEndpoints: false,
                    initialZoom: 16.0,
                    fallbackCenter: liveMarker != null
                        ? LatLng(liveMarker.lat, liveMarker.lng)
                        : null,
                    onUserPositionDrag: () {
                      if (_followUser) {
                        setState(() => _followUser = false);
                      }
                    },
                    fitPadding: const EdgeInsets.all(28),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (canPop) ...[
                              Material(
                                color: p.surface.withValues(alpha: 0.94),
                                shape: CircleBorder(
                                  side: BorderSide(color: p.border, width: 1),
                                ),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: () => Navigator.of(context).pop(),
                                  child: SizedBox(
                                    width: 38,
                                    height: 38,
                                    child: Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      size: 22,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Expanded(
                              child: Row(
                                children: [
                                  Flexible(
                                    child: GpsStatusPill(
                                      gpsState: gpsState,
                                      indoorSim: rec.indoorSim,
                                      onTap: () => _recenter(rec, gpsState),
                                    ),
                                  ),
                                  if (rec.autoPausedNow) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: KadenColors.warning,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: const Text(
                                        'AUTO-PAUSED',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.5,
                                          color: Colors.black,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Material(
                              color: p.surface.withValues(alpha: 0.94),
                              shape: CircleBorder(
                                side: BorderSide(color: p.border, width: 1),
                              ),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => _recenter(rec, gpsState),
                                child: SizedBox(
                                  width: 38,
                                  height: 38,
                                  child: Icon(
                                    Icons.my_location_rounded,
                                    size: 18,
                                    color: _followUser
                                        ? KadenColors.locationBlue
                                        : p.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (!rec.indoorSim && gpsState.needsAction) ...[
                          const SizedBox(height: 8),
                          GpsPermissionBanner(
                            gpsState: gpsState,
                            onOpenLocationSettings: () => ref
                                .read(locationProvider.notifier)
                                .openLocationSettings(),
                            onOpenAppSettings: () => ref
                                .read(locationProvider.notifier)
                                .openAppSettings(),
                            onRetry: () =>
                                ref.read(locationProvider.notifier).retry(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (activeCueText != null || breadcrumb != null)
                  Positioned(
                    left: 12,
                    bottom: 10,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: p.surface.withValues(alpha: 0.95),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: activeCueText != null
                              ? KadenColors.workoutBlue
                              : KadenColors.routeGuide,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            activeCueText != null
                                ? Icons.bolt_rounded
                                : Icons.alt_route_rounded,
                            color: activeCueText != null
                                ? KadenColors.workoutLightBlue
                                : KadenColors.routeGuide,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              activeCueText ?? 'Guide: ${breadcrumb!.name}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: () {
                              if (activeCueText != null) {
                                ref
                                    .read(activeWorkoutProvider.notifier)
                                    .select(null);
                              } else {
                                ref
                                    .read(activeBreadcrumbRouteProvider.notifier)
                                    .select(null);
                              }
                            },
                            child: Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: p.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Bottom half: Pure OLED Black Live Telemetry Cockpit
          Expanded(
            flex: 6,
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: p.scaffold,
                border: Border(top: BorderSide(color: p.border, width: 1)),
              ),
              child: SafeArea(
                top: false,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: (constraints.maxHeight - 24).clamp(0, 9999),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (rec.errorMessage != null && !gpsState.needsAction)
                              Container(
                                width: double.infinity,
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: p.accentSoft,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: KadenColors.primaryOrange,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.warning_amber_rounded,
                                      size: 16,
                                      color: KadenColors.primaryOrange,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        rec.errorMessage!,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: p.textPrimary,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      icon: Icon(
                                        Icons.close,
                                        size: 16,
                                        color: p.textSecondary,
                                      ),
                                      onPressed: ctrl.clearError,
                                    ),
                                  ],
                                ),
                              ),
                            // Huge centered MOVING TIME
                            StatBlock(
                              value: KadenFormatters.duration(rec.movingTimeSec),
                              label: 'MOVING TIME',
                              size: StatBlockSize.hero,
                              alignment: CrossAxisAlignment.center,
                            ),
                            const SizedBox(height: 10),
                            // 3-column tabular stats (DISTANCE, AVG PACE, ELEVATION)
                            Row(
                              children: [
                                Expanded(
                                  child: StatBlock(
                                    value: KadenFormatters.distanceValue(
                                      rec.distanceM,
                                      settings.unit,
                                    ),
                                    unit: settings.unit.shortLabel,
                                    label: 'DISTANCE',
                                    size: StatBlockSize.card,
                                    alignment: CrossAxisAlignment.center,
                                  ),
                                ),
                                Expanded(
                                  child: StatBlock(
                                    value: KadenFormatters.pace(
                                      displayedPace,
                                      settings.unit,
                                    ),
                                    unit: '/${settings.unit.shortLabel}',
                                    label: rec.phase == RecordingPhase.recording &&
                                            rec.currentPaceSecPerKm > 0
                                        ? 'CURR PACE'
                                        : 'AVG PACE',
                                    size: StatBlockSize.card,
                                    alignment: CrossAxisAlignment.center,
                                  ),
                                ),
                                Expanded(
                                  child: StatBlock(
                                    value: KadenFormatters.elevation(
                                      rec.elevationGainM,
                                      settings.unit,
                                      signed: true,
                                    ),
                                    label: 'ELEVATION',
                                    size: StatBlockSize.card,
                                    alignment: CrossAxisAlignment.center,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            // Compact toggle pills (Auto-Pause, Audio, Indoor Sim)
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              alignment: WrapAlignment.center,
                              children: [
                                _togglePill(
                                  label: 'Auto-Pause',
                                  icon: Icons.pause_circle_outline_rounded,
                                  active: settings.autoPauseEnabled,
                                  onTap: () => ref
                                      .read(settingsProvider.notifier)
                                      .setAutoPause(!settings.autoPauseEnabled),
                                  p: p,
                                ),
                                _togglePill(
                                  label: 'Audio',
                                  icon: settings.audioCuesEnabled
                                      ? Icons.volume_up_rounded
                                      : Icons.volume_off_rounded,
                                  active: settings.audioCuesEnabled,
                                  onTap: () => ref
                                      .read(settingsProvider.notifier)
                                      .setAudioCues(!settings.audioCuesEnabled),
                                  p: p,
                                ),
                                _togglePill(
                                  label: 'Indoor Sim',
                                  icon: Icons.speed_rounded,
                                  active: rec.indoorSim,
                                  onTap: rec.isActive
                                      ? null
                                      : () => ctrl.setIndoorSim(!rec.indoorSim),
                                  p: p,
                                ),
                                if (rec.laps.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: p.surfaceElevated,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(color: p.border),
                                    ),
                                    child: Text(
                                      'LAPS: ${rec.laps.length}',
                                      style: KadenTypography.tabular(
                                        TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: p.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            // Primary control bar
                            if (!rec.isActive)
                              _circleAction(
                                key: const Key('record_start_button'),
                                diameter: 76,
                                color: KadenColors.primaryOrange,
                                icon: Icons.play_arrow_rounded,
                                iconSize: 38,
                                label: 'START',
                                onTap: ctrl.start,
                              )
                            else
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                children: [
                                  _secondaryCircle(
                                    key: const Key('record_lap_button'),
                                    icon: Icons.flag_outlined,
                                    label: 'LAP',
                                    onTap: ctrl.recordLap,
                                    p: p,
                                  ),
                                  _circleAction(
                                    key: Key(
                                      rec.phase == RecordingPhase.recording
                                          ? 'record_pause_button'
                                          : 'record_resume_button',
                                    ),
                                    diameter: 74,
                                    color: KadenColors.primaryOrange,
                                    icon: rec.phase == RecordingPhase.recording
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    iconSize: 36,
                                    label: rec.phase == RecordingPhase.recording
                                        ? 'PAUSE'
                                        : 'RESUME',
                                    onTap: rec.phase == RecordingPhase.recording
                                        ? ctrl.pause
                                        : ctrl.resume,
                                  ),
                                  _holdToStopControl(p),
                                ],
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _togglePill({
    required String label,
    required IconData icon,
    required bool active,
    required VoidCallback? onTap,
    required KadenPalette p,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? p.accentSoft : p.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active ? KadenColors.primaryOrange : p.buttonBorder,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: active ? KadenColors.primaryOrange : p.textSecondary,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: active ? KadenColors.primaryOrange : p.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _circleAction({
    required Key key,
    required double diameter,
    required Color color,
    required IconData icon,
    required double iconSize,
    required String label,
    required VoidCallback onTap,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: color,
          shape: const CircleBorder(),
          child: InkWell(
            key: key,
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: diameter,
              height: diameter,
              child: Icon(icon, color: Colors.white, size: iconSize),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: KadenTypography.statLabel()),
      ],
    );
  }

  Widget _secondaryCircle({
    required Key key,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required KadenPalette p,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: p.surfaceElevated,
          shape: CircleBorder(side: BorderSide(color: p.buttonBorder, width: 1)),
          child: InkWell(
            key: key,
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 56,
              height: 56,
              child: Icon(icon, color: p.textPrimary, size: 22),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: KadenTypography.statLabel(p.textSecondary)),
      ],
    );
  }

  Widget _holdToStopControl(KadenPalette p) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          key: const Key('hold_to_stop_button'),
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _holdCtrl.forward(from: 0),
          onTapUp: (_) {
            if (_holdCtrl.isAnimating) {
              _holdCtrl.reset();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Hold Stop to finish and save your run.'),
                  duration: Duration(milliseconds: 1100),
                ),
              );
            }
          },
          onTapCancel: () => _holdCtrl.reset(),
          child: AnimatedBuilder(
            animation: _holdCtrl,
            builder: (context, _) {
              return SizedBox(
                width: 60,
                height: 60,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 60,
                      height: 60,
                      child: CircularProgressIndicator(
                        value: _holdCtrl.value,
                        strokeWidth: 3.5,
                        backgroundColor: p.border,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          KadenColors.danger,
                        ),
                      ),
                    ),
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: KadenColors.danger.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: KadenColors.danger,
                          width: 1.5,
                        ),
                      ),
                      child: const Icon(
                        Icons.stop_rounded,
                        color: KadenColors.danger,
                        size: 26,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 4),
        Text('HOLD STOP', style: KadenTypography.statLabel(KadenColors.danger)),
      ],
    );
  }
}

class _SaveRunSheet extends ConsumerStatefulWidget {
  const _SaveRunSheet();

  @override
  ConsumerState<_SaveRunSheet> createState() => _SaveRunSheetState();
}

class _SaveRunSheetState extends ConsumerState<_SaveRunSheet> {
  final _titleCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  ActivityType _type = ActivityType.run;
  String? _shoeId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _type = ref.read(selectedSportProvider);
    final wk = ref.read(activeWorkoutProvider);
    _titleCtrl.text = wk != null ? wk.title : 'Morning ${_type.label}';
    _shoeId = ref.read(settingsProvider).defaultShoeId;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final act = ref
          .read(recordControllerProvider.notifier)
          .buildPendingActivity(
            title: _titleCtrl.text,
            notes: _notesCtrl.text,
            type: _type,
            shoeId: _shoeId,
          );
      await ref.read(activitiesProvider.notifier).save(act);
      if (mounted) Navigator.of(context).pop(act.id);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = KadenPalette.of(context);
    final rec = ref.watch(recordControllerProvider);
    final unit = ref.watch(settingsProvider).unit;
    final shoes = ref.watch(shoesProvider).where((s) => !s.isRetired).toList();
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 14, 16, 20 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: p.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text('Save Workout', style: KadenTypography.cardTitle(p.textPrimary)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: KadenSpacing.flatCard(p, fill: p.surfaceElevated),
              child: Row(
                children: [
                  Expanded(
                    child: StatBlock(
                      value: KadenFormatters.distanceValue(rec.distanceM, unit),
                      unit: unit.shortLabel,
                      label: 'Distance',
                      size: StatBlockSize.compact,
                    ),
                  ),
                  Expanded(
                    child: StatBlock(
                      value: KadenFormatters.duration(rec.movingTimeSec),
                      label: 'Time',
                      size: StatBlockSize.compact,
                    ),
                  ),
                  Expanded(
                    child: StatBlock(
                      value: KadenFormatters.pace(rec.avgPaceSecPerKm, unit),
                      unit: '/${unit.shortLabel}',
                      label: 'Avg Pace',
                      size: StatBlockSize.compact,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final t in ActivityType.values) ...[
                    ChoiceChip(
                      label: Text(t.label),
                      selected: _type == t,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _type = t),
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
            if (shoes.isNotEmpty) ...[
              const SizedBox(height: 10),
              DropdownButtonFormField<String?>(
                initialValue: shoes.any((s) => s.id == _shoeId) ? _shoeId : null,
                decoration: const InputDecoration(labelText: 'Running Shoe'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('None')),
                  for (final s in shoes)
                    DropdownMenuItem(
                      value: s.id,
                      child: Text('${s.brand} ${s.name}'.trim()),
                    ),
                ],
                onChanged: (v) => setState(() => _shoeId = v),
              ),
            ],
            const SizedBox(height: 10),
            TextField(
              controller: _notesCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving
                        ? null
                        : () => Navigator.of(context).pop('discard'),
                    child: const Text('Discard'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    key: const Key('save_run_confirm_button'),
                    onPressed: _saving ? null : _save,
                    child: Text(_saving ? 'Saving...' : 'Save Run'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
