import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/providers/kaden_providers.dart';
import '../../core/theme/kaden_colors.dart';
import '../../core/widgets/kaden_bottom_nav.dart';
import '../feed/feed_screen.dart';
import '../maps/maps_screen.dart';
import '../record/record_controller.dart';
import '../record/record_screen.dart';
import '../record/workout_hub_screen.dart';
import '../you/you_screen.dart';

class KadenShell extends ConsumerWidget {
  const KadenShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(selectedTabProvider);
    final draft = ref.watch(draftSessionProvider);
    final recState = ref.watch(recordControllerProvider);
    final showRecovery = draft != null && !recState.isActive;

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
