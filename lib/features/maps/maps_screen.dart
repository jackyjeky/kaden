import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';
import '../../core/models/activity.dart';
import '../../core/models/saved_route.dart';
import '../../core/providers/kaden_providers.dart';
import '../../core/services/formatters.dart';
import '../../core/services/gpx_service.dart';
import '../../core/theme/kaden_colors.dart';
import '../../core/theme/kaden_theme.dart';
import '../../core/theme/kaden_typography.dart';
import '../../core/widgets/kaden_map_view.dart';

class MapsScreen extends ConsumerStatefulWidget {
  const MapsScreen({super.key});

  @override
  ConsumerState<MapsScreen> createState() => _MapsScreenState();
}

class _MapsScreenState extends ConsumerState<MapsScreen> {
  final MapController _mapController = MapController();
  bool _showHeatmap = true;
  bool _showSavedRoutes = true;
  KadenMapStyle _mapStyle = KadenMapStyle.standard;
  SavedRoute? _selectedRoute;

  Future<void> _importGpxRoute() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['gpx', 'xml'],
      );
      if (files.isEmpty) return;
      final bytes = await files.first.readAsBytes();
      final xml = utf8.decode(bytes);
      final route = GpxService.importRouteGpx(
        xml,
        fallbackName: files.first.name.replaceAll('.gpx', ''),
      );
      await ref.read(savedRoutesProvider.notifier).save(route);
      if (mounted) {
        setState(() {
          _selectedRoute = route;
          _showSavedRoutes = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Imported GPX route: ${route.name}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not import GPX: $e')),
        );
      }
    }
  }

  void _navigateWithRoute(SavedRoute route) {
    ref.read(activeBreadcrumbRouteProvider.notifier).select(route);
    ref.read(selectedTabProvider.notifier).select(2);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Loaded "${route.name}" for breadcrumb navigation.')),
    );
  }

  void _recenter(List<List<TrackPoint>> heatmap, List<SavedRoute> routes) {
    LatLng? target;
    if (_selectedRoute != null && _selectedRoute!.points.isNotEmpty) {
      final first = _selectedRoute!.points.first;
      target = LatLng(first.lat, first.lng);
    } else if (heatmap.isNotEmpty && heatmap.first.isNotEmpty) {
      final first = heatmap.first.first;
      target = LatLng(first.lat, first.lng);
    } else if (routes.isNotEmpty && routes.first.points.isNotEmpty) {
      final first = routes.first.points.first;
      target = LatLng(first.lat, first.lng);
    }
    if (target != null) {
      _mapController.move(target, 13.5);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = KadenPalette.of(context);
    final activities = ref.watch(activitiesProvider);
    final routes = ref.watch(savedRoutesProvider);
    final settings = ref.watch(settingsProvider);

    final heatmapRoutes = _showHeatmap
        ? activities
            .where((a) => a.trackPoints.length >= 2)
            .map((a) => a.trackPoints)
            .toList()
        : const <List<TrackPoint>>[];

    final previewPoints = _showSavedRoutes
        ? (_selectedRoute?.points ??
            (routes.isNotEmpty ? routes.first.points : const []))
        : const <TrackPoint>[];

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: KadenMapView(
              mapController: _mapController,
              heatmapRoutes: heatmapRoutes,
              savedRoutePreview: previewPoints,
              mapStyle: _mapStyle,
              showEndpoints: false,
              fitPadding: const EdgeInsets.fromLTRB(28, 120, 28, 220),
            ),
          ),
          // Top floating pill toggles
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _floatingPill(
                      icon: Icons.local_fire_department_rounded,
                      label: 'Personal Heatmap',
                      active: _showHeatmap,
                      onTap: () => setState(() => _showHeatmap = !_showHeatmap),
                      p: p,
                    ),
                    const SizedBox(width: 8),
                    _floatingPill(
                      icon: Icons.route_rounded,
                      label: 'Saved Routes',
                      active: _showSavedRoutes,
                      onTap: () =>
                          setState(() => _showSavedRoutes = !_showSavedRoutes),
                      p: p,
                    ),
                    const SizedBox(width: 8),
                    _floatingPill(
                      icon: Icons.upload_file_rounded,
                      label: 'Import .gpx',
                      active: false,
                      onTap: _importGpxRoute,
                      p: p,
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Floating circular map controls
          Positioned(
            right: 12,
            top: 98,
            child: Column(
              children: [
                _circleButton(
                  icon: _mapStyle == KadenMapStyle.topo
                      ? Icons.terrain_rounded
                      : Icons.layers_outlined,
                  tooltip: 'Toggle map style',
                  onTap: () => setState(() {
                    _mapStyle = _mapStyle == KadenMapStyle.standard
                        ? KadenMapStyle.topo
                        : KadenMapStyle.standard;
                  }),
                  p: p,
                ),
                const SizedBox(height: 8),
                _circleButton(
                  icon: Icons.my_location_rounded,
                  tooltip: 'Recenter map',
                  onTap: () => _recenter(heatmapRoutes, routes),
                  p: p,
                ),
              ],
            ),
          ),
          // Bottom saved routes panel
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              constraints: const BoxConstraints(maxHeight: 220),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
                border: Border(top: BorderSide(color: p.border, width: 1)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 8),
                  Container(
                    width: 34,
                    height: 4,
                    decoration: BoxDecoration(
                      color: p.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'GPX Routes (${routes.length})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KadenTypography.sectionTitle(p.textPrimary),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${heatmapRoutes.length} runs',
                          style: KadenTypography.bodyMuted(p.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  if (routes.isEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
                      child: Text(
                        'Import a .gpx file or load sample runs in Settings to enable breadcrumb navigation.',
                        style: KadenTypography.bodyMuted(p.textSecondary),
                        textAlign: TextAlign.center,
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(
                          horizontal: KadenSpacing.screenH,
                          vertical: 8,
                        ),
                        itemCount: routes.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final route = routes[index];
                          final isSelected = _selectedRoute?.id == route.id;
                          return Material(
                            type: MaterialType.transparency,
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              onTap: () => setState(() => _selectedRoute = route),
                              leading: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? p.accentSoft
                                      : p.surfaceElevated,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isSelected
                                        ? KadenColors.primaryOrange
                                        : p.border,
                                  ),
                                ),
                                child: Icon(
                                  Icons.alt_route_rounded,
                                  size: 18,
                                  color: isSelected
                                      ? KadenColors.primaryOrange
                                      : p.textSecondary,
                                ),
                              ),
                              title: Text(
                                route.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: p.textPrimary,
                                ),
                              ),
                              subtitle: Text(
                                '${KadenFormatters.distanceWithUnit(route.distanceM, settings.unit)} · ${KadenFormatters.elevation(route.elevationGainM, settings.unit, signed: true)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: KadenTypography.tabular(
                                  TextStyle(
                                    fontSize: 12,
                                    color: p.textSecondary,
                                  ),
                                ),
                              ),
                              trailing: TextButton(
                                onPressed: () => _navigateWithRoute(route),
                                child: const Text('Navigate'),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _floatingPill({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
    required KadenPalette p,
  }) {
    return Material(
      color: active ? KadenColors.primaryOrange : p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(
          color: active ? KadenColors.primaryOrange : p.border,
          width: 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: active ? Colors.white : p.textPrimary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: active ? Colors.white : p.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _circleButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    required KadenPalette p,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: p.surface,
        shape: CircleBorder(side: BorderSide(color: p.border, width: 1)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, size: 19, color: p.textPrimary),
          ),
        ),
      ),
    );
  }
}
