import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/providers/kaden_providers.dart';
import '../../core/providers/update_provider.dart';
import '../../core/theme/kaden_colors.dart';
import '../../core/widgets/app_update_sheet.dart';
import '../../core/widgets/kaden_bottom_nav.dart';
import '../feed/feed_screen.dart';
import '../maps/maps_screen.dart';
import '../record/record_controller.dart';
import '../record/record_screen.dart';
import '../record/workout_hub_screen.dart';
import '../you/you_screen.dart';

class KadenShell extends ConsumerStatefulWidget {
  const KadenShell({super.key});

  @override
  ConsumerState<KadenShell> createState() => _KadenShellState();
}

class _KadenShellState extends ConsumerState<KadenShell> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(appUpdateProvider.notifier).checkForUpdate(manual: false);
      }
    });
  }

  void _openUpdateSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const AppUpdateSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = KadenPalette.of(context);
    final tab = ref.watch(selectedTabProvider);
    final draft = ref.watch(draftSessionProvider);
    final recState = ref.watch(recordControllerProvider);
    final updateState = ref.watch(appUpdateProvider);
    final showRecovery = draft != null && !recState.isActive;
    final showUpdateBanner = updateState.showBanner;

    return Scaffold(
      body: Column(
        children: [
          if (showRecovery)
            SafeArea(
              bottom: false,
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                color: KadenColors.primaryOrange,
                child: Row(
                  children: [
                    const Icon(
                      Icons.restore_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Unfinished run recovered',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () {
                        ref
                            .read(recordControllerProvider.notifier)
                            .restoreFromDraft(draft);
                        ref.read(draftSessionProvider.notifier).clear();
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            fullscreenDialog: true,
                            builder: (_) => const RecordScreen(),
                          ),
                        );
                      },
                      child: const Text('Resume'),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white70,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () =>
                          ref.read(draftSessionProvider.notifier).clear(),
                      child: const Text('Discard'),
                    ),
                  ],
                ),
              ),
            ),
          if (showUpdateBanner)
            SafeArea(
              bottom: false,
              top: !showRecovery,
              child: Container(
                key: const Key('app_update_banner'),
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: p.surfaceElevated,
                  border: Border(
                    bottom: BorderSide(
                      color: KadenColors.primaryOrange.withValues(alpha: 0.65),
                      width: 1,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.system_update_rounded,
                      color: KadenColors.primaryOrange,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        updateState.phase == UpdatePhase.downloading
                            ? 'Downloading Kaden v${updateState.info!.latestVersion}...'
                            : 'Kaden v${updateState.info!.latestVersion} available',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    TextButton(
                      style: TextButton.styleFrom(
                        backgroundColor: KadenColors.primaryOrange,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: const StadiumBorder(),
                      ),
                      onPressed: _openUpdateSheet,
                      child: const Text(
                        'Update',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 26,
                        minHeight: 26,
                      ),
                      tooltip: 'Dismiss',
                      icon: Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: p.textSecondary,
                      ),
                      onPressed: () => ref
                          .read(appUpdateProvider.notifier)
                          .dismissCurrentUpdate(),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: IndexedStack(
              index: tab,
              children: const [
                FeedScreen(),
                MapsScreen(),
                WorkoutHubScreen(),
                YouScreen(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: KadenBottomNav(
        currentIndex: tab,
        onTap: (i) => ref.read(selectedTabProvider.notifier).select(i),
      ),
    );
  }
}
