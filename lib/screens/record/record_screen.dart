import 'dart:async';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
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

class _RecordScreenState extends State<RecordScreen> {
  final _mapCtrl = MapController();
  _RecordPhase _phase = _RecordPhase.idle;
  SportType _sport = SportType.run;
  SavedRoute? _activeRoute;
  MapTileStyle? _tileStyle;
  bool _expandStats = false;

  // Indoor demo simulator is tucked cleanly inside Record Settings (⚙)
  bool _useSimulator = true;
  int _simSpeed = 5;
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

  @override
  void initState() {
    super.initState();
    _simTrack = LocationService.buildGbkSimulatorTrack();
    _activeRoute = widget.targetRoute;
    if (_activeRoute != null) {
      _sport = _activeRoute!.sportType;
    }
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    _gpsSub?.cancel();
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
            content: Text('Location permission unavailable — check Record Settings.'),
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
      final src = _simTrack.take(14).toList();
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

  void _openSportPicker() {
    final p = VoltPalette.of(context);
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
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
              const Text(
                'Choose a Sport',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              for (final s in SportType.values)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: Icon(s.icon, color: _sport == s ? p.accent : p.textSecondary),
                  title: Text(
                    s.label,
                    style: TextStyle(
                      fontWeight: _sport == s ? FontWeight.w800 : FontWeight.w600,
                      color: _sport == s ? p.accent : p.textPrimary,
                    ),
                  ),
                  trailing: _sport == s ? Icon(Icons.check_rounded, color: p.accent) : null,
                  onTap: () {
                    setState(() => _sport = s);
                    Navigator.pop(context);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _openRoutesPicker() {
    final state = VoltRunScope.of(context);
    final p = VoltPalette.of(context);
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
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
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Load Route',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                  ),
                  if (_activeRoute != null)
                    TextButton(
                      onPressed: () {
                        setState(() => _activeRoute = null);
                        Navigator.pop(context);
                      },
                      child: const Text('Clear'),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              for (final r in state.routes.take(5))
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: Icon(Icons.route_rounded, color: p.accent),
                  title: Text(r.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    '${Formatters.distance(r.distanceM, state.units, decimals: 1)} · ${r.location}',
                  ),
                  trailing: _activeRoute?.id == r.id
                      ? Icon(Icons.check_rounded, color: p.accent)
                      : null,
                  onTap: () {
                    setState(() {
                      _activeRoute = r;
                      _sport = r.sportType;
                    });
                    Navigator.pop(context);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _openRecordSettings() {
    final state = VoltRunScope.of(context);
    final p = VoltPalette.of(context);
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModal) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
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
                const Text(
                  'Record Settings',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Auto-Pause', style: TextStyle(fontWeight: FontWeight.w600)),
                  value: state.settings.autoPause,
                  activeThumbColor: p.accent,
                  onChanged: (v) {
                    state.updateSettings(state.settings.copyWith(autoPause: v));
                    setModal(() {});
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Audio Split Cues', style: TextStyle(fontWeight: FontWeight.w600)),
                  value: state.settings.audioCues,
                  activeThumbColor: p.accent,
                  onChanged: (v) {
                    state.updateSettings(state.settings.copyWith(audioCues: v));
                    setModal(() {});
                  },
                ),
                const SizedBox(height: 8),
                Text('Map Style', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.textSecondary)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _mapStyleBtn('Standard', MapTileStyle.light, p, setModal),
                    const SizedBox(width: 8),
                    _mapStyleBtn('Dark', MapTileStyle.dark, p, setModal),
                    const SizedBox(width: 8),
                    _mapStyleBtn('Topo', MapTileStyle.topo, p, setModal),
                  ],
                ),
                Divider(height: 24, color: p.border),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Indoor GPS Simulator', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('Simulates GBK Ring Road when testing indoors'),
                  value: _useSimulator,
                  activeThumbColor: p.accent,
                  onChanged: _phase == _RecordPhase.idle
                      ? (v) {
                          setModal(() => _useSimulator = v);
                          setState(() => _useSimulator = v);
                        }
                      : null,
                ),
                if (_useSimulator)
                  Row(
                    children: [
                      const Text('Sim Speed:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(width: 10),
                      for (final sp in [1, 5, 15])
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(
                              '${sp}x',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: _simSpeed == sp
                                    ? p.onAccentFill
                                    : p.textPrimary,
                              ),
                            ),
                            selected: _simSpeed == sp,
                            showCheckmark: false,
                            selectedColor: p.accentFill,
                            backgroundColor: p.elevated,
                            side: BorderSide(
                              color: _simSpeed == sp ? p.accentFill : p.border,
                            ),
                            onSelected: (_) {
                              setModal(() => _simSpeed = sp);
                              setState(() => _simSpeed = sp);
                            },
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _mapStyleBtn(
    String label,
    MapTileStyle style,
    VoltPalette p,
    StateSetter setModal,
  ) {
    final current = _tileStyle ?? (p.isDark ? MapTileStyle.dark : MapTileStyle.light);
    final active = current == style;
    return Expanded(
      child: InkWell(
        onTap: () {
          setModal(() => _tileStyle = style);
          setState(() => _tileStyle = style);
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? p.accentFill : p.elevated,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: active ? p.accentFill : p.border),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: active ? p.onAccentFill : p.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _floatCircle(
    IconData icon,
    String tooltip,
    VoidCallback onTap,
    VoltPalette p,
  ) {
    return Material(
      color: p.card,
      elevation: 2,
      shadowColor: Colors.black.withValues(alpha: 0.16),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(icon, color: p.textPrimary, size: 21),
          ),
        ),
      ),
    );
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

    final mapFocus = _recorded.isNotEmpty
        ? _recorded
        : (_useSimulator ? [_simTrack.first] : const <TrackPoint>[]);

    return Scaffold(
      backgroundColor: p.scaffold,
      body: _expandStats && _phase != _RecordPhase.idle
          ? _buildFullStatsView(state, p, paceSec, zoneIdx)
          : Stack(
              children: [
                // Full-bleed Strava Map
                Positioned.fill(
                  child: RouteMapWidget(
                    mapController: _mapCtrl,
                    points: mapFocus,
                    ghostPoints: _activeRoute?.points ?? const [],
                    tileStyleOverride: _tileStyle,
                    interactive: true,
                    showStartEndPins: false,
                    showReadyPuck: true,
                    initialCenterOverride: _recorded.isNotEmpty
                        ? null
                        : const LatLng(-6.2186, 106.8025),
                    initialZoomOverride: 15.8,
                    height: MediaQuery.sizeOf(context).height,
                  ),
                ),

                // Floating Top Controls (clean Strava chrome)
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _floatCircle(
                          Icons.close_rounded,
                          'Close',
                          () => Navigator.pop(context),
                          p,
                        ),
                        const SizedBox(width: 10),
                        Material(
                          color: p.card,
                          elevation: 2,
                          shadowColor: Colors.black.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: AppColors.emerald,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _phase == _RecordPhase.paused ? 'PAUSED' : 'GPS',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: _phase == _RecordPhase.paused
                                        ? AppColors.amber
                                        : p.textPrimary,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        Column(
                          children: [
                            _floatCircle(
                              Icons.settings_outlined,
                              'Record Settings',
                              _openRecordSettings,
                              p,
                            ),
                            const SizedBox(height: 10),
                            _floatCircle(
                              Icons.my_location_rounded,
                              'Re-center GPS',
                              () {
                                final target = mapFocus.isNotEmpty
                                    ? LatLng(mapFocus.last.lat, mapFocus.last.lng)
                                    : const LatLng(-6.2186, 106.8025);
                                _mapCtrl.move(target, 16.0);
                              },
                              p,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                if (_lapToast != null)
                  Positioned(
                    top: 112,
                    left: 36,
                    right: 36,
                    child: Material(
                      color: const Color(0xFF18181B),
                      elevation: 4,
                      borderRadius: BorderRadius.circular(999),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                        child: Text(
                          _lapToast!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ),
                  ),

                // Signature Strava Rounded Record Drawer
                Align(
                  alignment: Alignment.bottomCenter,
                  child: _buildBottomDrawer(state, p, paceSec, zoneIdx),
                ),
              ],
            ),
    );
  }

  Widget _buildBottomDrawer(
    VoltRunState state,
    VoltPalette p,
    double paceSec,
    int zoneIdx,
  ) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: p.isDark ? 0.5 : 0.12),
            blurRadius: 18,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: p.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              if (_activeRoute != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: p.accentSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.route_rounded, size: 14, color: p.accent),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          'Following: ${_activeRoute!.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: p.accentText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              // Clean 3-column Strava telemetry bar
              Row(
                children: [
                  Expanded(
                    child: _drawerStat(
                      'Time',
                      Formatters.duration(_elapsedSec),
                      p,
                    ),
                  ),
                  Container(width: 0.75, height: 34, color: p.border),
                  Expanded(
                    child: _drawerStat(
                      'Avg Pace',
                      paceSec > 0
                          ? Formatters.pace(paceSec, state.units, withUnit: false)
                          : '--:--',
                      p,
                    ),
                  ),
                  Container(width: 0.75, height: 34, color: p.border),
                  Expanded(
                    child: _drawerStat(
                      'Distance (${Formatters.distanceUnit(state.units)})',
                      Formatters.distanceValueOnly(_distanceM, state.units),
                      p,
                    ),
                  ),
                ],
              ),
              if (_phase != _RecordPhase.idle) ...[
                const SizedBox(height: 10),
                Divider(height: 1, color: p.border),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Text(
                      'HR $_liveHr · Z$zoneIdx',
                      style: AppTheme.tabular(
                        TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.coral),
                      ),
                    ),
                    Text(
                      'Cadence $_liveCadence',
                      style: AppTheme.tabular(
                        TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.textSecondary),
                      ),
                    ),
                    Text(
                      'Laps $_lapCount',
                      style: AppTheme.tabular(
                        TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.textSecondary),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 22),
              _buildControls(p),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFullStatsView(
    VoltRunState state,
    VoltPalette p,
    double paceSec,
    int zoneIdx,
  ) {
    return SafeArea(
      child: Container(
        color: p.card,
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Row(
              children: [
                Text(
                  _sport.label.toUpperCase(),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                    color: p.textSecondary,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.map_outlined),
                  onPressed: () => setState(() => _expandStats = false),
                ),
              ],
            ),
            const Spacer(),
            _bigStat('TIME', Formatters.duration(_elapsedSec), 56, p.textPrimary),
            Divider(height: 36, color: p.border),
            _bigStat(
              'AVERAGE PACE (/${Formatters.distanceUnit(state.units).toUpperCase()})',
              paceSec > 0
                  ? Formatters.pace(paceSec, state.units, withUnit: false)
                  : '--:--',
              54,
              p.textPrimary,
            ),
            Divider(height: 36, color: p.border),
            _bigStat(
              'DISTANCE (${Formatters.distanceUnit(state.units).toUpperCase()})',
              Formatters.distanceValueOnly(_distanceM, state.units),
              56,
              p.accent,
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Text('HR $_liveHr (Z$zoneIdx)', style: TextStyle(color: AppColors.coral, fontWeight: FontWeight.w700)),
                Text('Cadence $_liveCadence', style: TextStyle(color: p.textSecondary, fontWeight: FontWeight.w700)),
                Text('Laps $_lapCount', style: TextStyle(color: p.textSecondary, fontWeight: FontWeight.w700)),
              ],
            ),
            const Spacer(),
            _buildControls(p),
          ],
        ),
      ),
    );
  }

  Widget _bigStat(String label, String value, double size, Color color) =>
      Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: VoltPalette.of(context).textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTheme.tabular(
              TextStyle(fontSize: size, fontWeight: FontWeight.w800, color: color, height: 1.05),
            ),
          ),
        ],
      );

  Widget _drawerStat(String label, String value, VoltPalette p) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: p.textSecondary,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: AppTheme.tabular(
            TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: p.textPrimary,
              letterSpacing: -0.4,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildControls(VoltPalette p) {
    if (_phase == _RecordPhase.idle) {
      // Exact Strava 3-circle row: Sport | Start | Routes
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _sideActionCircle(_sport.icon, _sport.label, _openSportPicker, p),
          GestureDetector(
            onTap: _start,
            child: Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: p.accentFill,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                'Start',
                style: TextStyle(
                  color: p.onAccentFill,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
            ),
          ),
          _sideActionCircle(Icons.route_rounded, 'Routes', _openRoutesPicker, p),
        ],
      );
    }

    if (_phase == _RecordPhase.recording) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _sideActionCircle(Icons.flag_outlined, 'Lap', _recordLap, p),
          GestureDetector(
            onTap: _pause,
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: p.accentFill,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.pause_rounded,
                color: p.onAccentFill,
                size: 36,
              ),
            ),
          ),
          _sideActionCircle(
            _expandStats ? Icons.map_outlined : Icons.open_in_full_rounded,
            _expandStats ? 'Map' : 'Stats',
            () => setState(() => _expandStats = !_expandStats),
            p,
          ),
        ],
      );
    }

    // Paused — Strava Resume + Finish pills
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: _resume,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
            child: const Text('Resume', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: ElevatedButton(
            onPressed: _finish,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
            child: const Text('Finish', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
          ),
        ),
      ],
    );
  }

  Widget _sideActionCircle(
    IconData icon,
    String label,
    VoidCallback onTap,
    VoltPalette p,
  ) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 74,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: p.elevated,
                shape: BoxShape.circle,
                border: Border.all(color: p.border, width: 0.9),
              ),
              child: Icon(icon, color: p.textPrimary, size: 22),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
