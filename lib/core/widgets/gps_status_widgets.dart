import 'package:material_ui/material_ui.dart';
import '../services/gps_service.dart';
import '../theme/kaden_colors.dart';
import '../theme/kaden_typography.dart';

/// Truthful GPS status pill reflecting real hardware state.
class GpsStatusPill extends StatelessWidget {
  final GpsLocationState gpsState;
  final bool indoorSim;
  final VoidCallback? onTap;

  const GpsStatusPill({
    super.key,
    required this.gpsState,
    this.indoorSim = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = KadenPalette.of(context);
    final String label;
    final Color dotColor;

    if (indoorSim) {
      label = 'Indoor Sim';
      dotColor = KadenColors.warning;
    } else {
      label = gpsState.statusLabel;
      dotColor = switch (gpsState.status) {
        GpsStatus.locked => KadenColors.success,
        GpsStatus.serviceDisabled ||
        GpsStatus.permissionDenied ||
        GpsStatus.permissionDeniedForever =>
          KadenColors.danger,
        GpsStatus.searching || GpsStatus.idle => KadenColors.warning,
      };
    }

    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: p.surface.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: p.border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: KadenTypography.tabular(
                TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return pill;
    return GestureDetector(onTap: onTap, child: pill);
  }
}

/// Inline action banner when GPS service is disabled or permission is denied.
class GpsPermissionBanner extends StatelessWidget {
  final GpsLocationState gpsState;
  final VoidCallback onOpenLocationSettings;
  final VoidCallback onOpenAppSettings;
  final VoidCallback onRetry;

  const GpsPermissionBanner({
    super.key,
    required this.gpsState,
    required this.onOpenLocationSettings,
    required this.onOpenAppSettings,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final p = KadenPalette.of(context);
    final isServiceOff = gpsState.status == GpsStatus.serviceDisabled;
    final isForever = gpsState.status == GpsStatus.permissionDeniedForever;
    final message = gpsState.errorMessage ??
        (isServiceOff
            ? 'GPS is turned off on your device.'
            : 'Location permission is needed to show your live position.');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: p.surface.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: KadenColors.danger.withValues(alpha: 0.6),
          width: 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.location_off_rounded,
                size: 16,
                color: KadenColors.danger,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (isServiceOff)
                _actionPill(
                  label: 'Location Settings',
                  primary: true,
                  onTap: onOpenLocationSettings,
                  p: p,
                )
              else if (isForever)
                _actionPill(
                  label: 'App Settings',
                  primary: true,
                  onTap: onOpenAppSettings,
                  p: p,
                )
              else
                _actionPill(
                  label: 'Grant GPS',
                  primary: true,
                  onTap: onRetry,
                  p: p,
                ),
              _actionPill(
                label: 'Retry',
                primary: false,
                onTap: onRetry,
                p: p,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actionPill({
    required String label,
    required bool primary,
    required VoidCallback onTap,
    required KadenPalette p,
  }) {
    return Material(
      color: primary ? KadenColors.primaryOrange : p.surfaceElevated,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: primary ? Colors.white : p.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
