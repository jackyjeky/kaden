import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../models/activity.dart';
import '../../models/route_model.dart';
import '../../services/analytics_engine.dart';
import '../../services/formatters.dart';
import '../../services/location_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../widgets/route_map_widget.dart';
import 'save_activity_screen.dart';

enum _RecordPhase { idle, recording, paused }

class RecordScreen extends StatefulWidget {
  final SavedRoute? targetRoute;
  const RecordScreen({super.key, this.targetRoute});

  @override
  State<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends State<RecordScreen>
    with SingleTickerProviderStateMixin {
  _RecordPhase _phase = _RecordPhase.idle;
  SportType _sport = SportType.run;
  bool _useSimulator = true;
  int _simSpeed = 5; // 1x, 5x, 15x
  int _elapsedSec = 0;
  double _distanceM = 0;
  int _liveHr = 144;
  int _liveCadence = 176;
  int _lapCount = 0;
  String? _lapToast;

  final List<TrackPoint> _recorded = [];
  late final List<TrackPoint> _simTrack;
  int _simIdx = 0;
  Timer? _tickTimer;
  StreamSubscription<LocationFix>? _gpsSub;
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _simTrack = LocationService.buildGbkSimulatorTrack();
    if (widget.targetRoute != null) {
      _sport = widget.targetRoute!.sportType;
    }
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    _gpsSub?.cancel();
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    HapticFeedback.mediumImpact();
    setState(() => _phase = _RecordPhase.recording);

    if (!_useSimulator) {
      final ok = await LocationService.ensurePermission();
      if (!ok) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('GPS unavailable — switched to Demo GPS Simulator.'),
          ),
        );
        setState(() => _useSimulator = true);
      } else {
        _gpsSub?.cancel();
        _gpsSub = LocationService.realPositionStream().listen(_onRealFix);
      }
    }

    _startTimer();
  }

  void _startTimer() {
    _tickTimer?.cancel();
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _phase != _RecordPhase.recording) return;
      setState(() {
        _elapsedSec += _useSimulator ? _simSpeed : 1;
        if (_useSimulator) {
          final step = (_simSpeed / 4).ceil().clamp(1, 5);
          for (int k = 0; k < step; k++) {
            final src = _simTrack[_simIdx % _simTrack.length];
            final pt = TrackPoint(
              lat: src.lat,
              lng: src.lng,
              elevationM: src.elevationM,
              timestampSec: _elapsedSec,
              heartRate: src.heartRate,
              cadence: src.cadence,
            );
            if (_recorded.isNotEmpty) {
              _distanceM += AnalyticsEngine.distanceMeters(
                _recorded.last.lat,
                _recorded.last.lng,
                pt.lat,
                pt.lng,
              );
            }
            _recorded.add(pt);
            _liveHr = pt.heartRate;
            _liveCadence = pt.cadence;
            _simIdx++;
          }
        }
      });
    });
  }

  void _onRealFix(LocationFix fix) {
    if (_phase != _RecordPhase.recording) return;
    final pt = TrackPoint(
      lat: fix.lat,
      lng: fix.lng,
      elevationM: fix.elevationM,
      timestampSec: _elapsedSec,
      heartRate: _liveHr,
      cadence: _liveCadence,
    );
    setState(() {
      if (_recorded.isNotEmpty) {
        _distanceM += AnalyticsEngine.distanceMeters(
          _recorded.last.lat,
          _recorded.last.lng,
          pt.lat,
          pt.lng,
        );
      }
      _recorded.add(pt);
    });
  }

  void _pause() {
    HapticFeedback.lightImpact();
    _tickTimer?.cancel();
    setState(() => _phase = _RecordPhase.paused);
  }

  void _resume() {
    HapticFeedback.lightImpact();
    setState(() => _phase = _RecordPhase.recording);
    _startTimer();
  }

  void _recordLap() {
    HapticFeedback.selectionClick();
    setState(() {
      _lapCount++;
      final pace = _distanceM > 0 ? (_elapsedSec / _distanceM) * 1000.0 : 0.0;
      _lapToast =
          'Lap $_lapCount · ${Formatters.pace(pace, VoltRunScope.of(context).units)}';
    });
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _lapToast = null);
    });
  }

  Future<void> _finish() async {
    _tickTimer?.cancel();
    _gpsSub?.cancel();
    if (_recorded.length < 2 && _distanceM < 50) {
      // Seed at least a quick lap if user taps finish instantly
      final src = _simTrack.take(12).toList();
      _recorded
        ..clear()
        ..addAll(src);
      _distanceM = AnalyticsEngine.totalDistance(_recorded);
      if (_elapsedSec < 30) _elapsedSec = 240;
    }
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => SaveActivityScreen(
          sportType: _sport,
          points: List.of(_recorded),
          distanceM: _distanceM,
          movingTimeSec: _elapsedSec,
          avgHr: _liveHr,
          avgCadence: _liveCadence,
        ),
      ),
    );
    if (saved == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = VoltRunScope.of(context);
    final p = VoltPalette.of(context);
    final paceSec = _distanceM >= 15 ? (_elapsedSec / _distanceM) * 1000.0 : 0.0;
    final hrRatio = (_liveHr / state.settings.maxHr).clamp(0.0, 1.0);
    final zoneIdx = hrRatio < 0.6
        ? 1
        : hrRatio < 0.72
            ? 2
            : hrRatio < 0.82
                ? 3
                : hrRatio < 0.91
                    ? 4
                    : 5;

    return Scaffold(
      backgroundColor: AppColors.darkScaffold,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.emerald.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.emerald.withValues(alpha: 0.5)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: AppColors.emerald,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _useSimulator ? 'GPS SIM READY' : 'GPS LOCKED',
                          style: const TextStyle(
                            color: AppColors.emerald,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  if (_useSimulator)
                    InkWell(
                      onTap: () => setState(() {
                        _simSpeed = switch (_simSpeed) { 1 => 5, 5 => 15, _ => 1 };
                      }),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.volt.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppColors.volt.withValues(alpha: 0.6)),
                        ),
                        child: Text(
                          '${_simSpeed}x',
                          style: const TextStyle(
                            color: AppColors.volt,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(width: 6),
                  IconButton(
                    tooltip: 'Toggle Demo GPS Simulator',
                    icon: Icon(
                      _useSimulator ? Icons.smart_toy_rounded : Icons.gps_fixed_rounded,
                      color: AppColors.volt,
                    ),
                    onPressed: _phase == _RecordPhase.idle
                        ? () => setState(() => _useSimulator = !_useSimulator)
                        : null,
                  ),
                ],
              ),
            ),

            // Live Route Map
            Expanded(
              flex: 5,
              child: Stack(
                children: [
                  RouteMapWidget(
                    points: _recorded.isNotEmpty
                        ? _recorded
                        : (_useSimulator ? [_simTrack.first] : const []),
                    ghostPoints: widget.targetRoute?.points ?? const [],
                    interactive: true,
                    height: double.infinity,
                    tileStyleOverride: MapTileStyle.dark,
                  ),
                  if (_lapToast != null)
                    Positioned(
                      top: 14,
                      left: 24,
                      right: 24,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                        decoration: BoxDecoration(
                          color: AppColors.volt,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          _lapToast!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.darkScaffold,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Telemetry HUD
            Expanded(
              flex: 5,
              child: Container(
                width: double.infinity,
                color: AppColors.darkCard,
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                child: Column(
                  children: [
                    // Sport selector strip
                    if (_phase == _RecordPhase.idle)
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final s in [
                              SportType.run,
                              SportType.trailRun,
                              SportType.ride,
                              SportType.walk,
                              SportType.hike,
                            ])
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  avatar: Icon(
                                    s.icon,
                                    size: 16,
                                    color: _sport == s ? AppColors.darkScaffold : Colors.white70,
                                  ),
                                  label: Text(s.label),
                                  selected: _sport == s,
                                  selectedColor: AppColors.volt,
                                  labelStyle: TextStyle(
                                    color: _sport == s ? AppColors.darkScaffold : Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                  ),
                                  onSelected: (_) => setState(() => _sport = s),
                                ),
                              ),
                          ],
                        ),
                      ),
                    const Spacer(),
                    // Big Strava Tabular Metrics
                    Row(
                      children: [
                        Expanded(
                          child: _hudStat('TIME', Formatters.duration(_elapsedSec), Colors.white, 34),
                        ),
                        Expanded(
                          child: _hudStat(
                            'DISTANCE',
                            Formatters.distanceValueOnly(_distanceM, state.units),
                            AppColors.volt,
                            34,
                            sub: Formatters.distanceUnit(state.units).toUpperCase(),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _hudStat(
                          'AVG PACE',
                          paceSec > 0 ? Formatters.pace(paceSec, state.units, withUnit: false) : '--:--',
                          Colors.white,
                          20,
                        ),
                        _hudStat(
                          _phase == _RecordPhase.idle ? 'HR' : 'HR · Z$zoneIdx',
                          _phase == _RecordPhase.idle ? '--' : '$_liveHr',
                          _phase == _RecordPhase.idle
                              ? Colors.white70
                              : AppColors.zoneColor(zoneIdx - 1),
                          20,
                        ),
                        _hudStat(
                          'CADENCE',
                          _phase == _RecordPhase.idle ? '--' : '$_liveCadence',
                          Colors.white70,
                          20,
                        ),
                        _hudStat('LAPS', '$_lapCount', p.textSecondary, 20),
                      ],
                    ),
                    const Spacer(),
                    // Action Controls
                    _buildControls(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hudStat(String label, String value, Color color, double size, {String? sub}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.darkTextTertiary,
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              value,
              style: AppTheme.tabular(
                TextStyle(
                  color: color,
                  fontSize: size,
                  fontWeight: FontWeight.w900,
                  height: 1.08,
                ),
              ),
            ),
            if (sub != null) ...[
              const SizedBox(width: 4),
              Text(
                sub,
                style: TextStyle(
                  color: color.withValues(alpha: 0.7),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildControls() {
    if (_phase == _RecordPhase.idle) {
      return AnimatedBuilder(
        animation: _pulseCtrl,
        builder: (_, child) {
          final scale = 1.0 + _pulseCtrl.value * 0.08;
          return Stack(
            alignment: Alignment.center,
            children: [
              Transform.scale(
                scale: scale,
                child: Container(
                  width: 92,
                  height: 92,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.volt.withValues(alpha: 0.16),
                  ),
                ),
              ),
              child!,
            ],
          );
        },
        child: GestureDetector(
          onTap: _start,
          child: Container(
            width: 74,
            height: 74,
            decoration: const BoxDecoration(
              color: AppColors.volt,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Text(
              'START',
              style: TextStyle(
                color: AppColors.darkScaffold,
                fontSize: 14,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.1,
              ),
            ),
          ),
        ),
      );
    }

    if (_phase == _RecordPhase.recording) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          OutlinedButton.icon(
            onPressed: _recordLap,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white30),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
            ),
            icon: const Icon(Icons.flag_rounded),
            label: const Text('LAP'),
          ),
          const SizedBox(width: 16),
          GestureDetector(
            onTap: _pause,
            child: Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.volt,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.pause_rounded, color: AppColors.darkScaffold, size: 36),
            ),
          ),
        ],
      );
    }

    // Paused
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ElevatedButton.icon(
          onPressed: _resume,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.volt,
            foregroundColor: AppColors.darkScaffold,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
          ),
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('RESUME'),
        ),
        const SizedBox(width: 14),
        ElevatedButton.icon(
          onPressed: _finish,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: AppColors.darkScaffold,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
          ),
          icon: const Icon(Icons.check_rounded),
          label: const Text('FINISH'),
        ),
      ],
    );
  }
}
