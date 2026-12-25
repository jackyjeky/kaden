import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'app.dart';
import 'core/database/kaden_database.dart';
import 'core/providers/kaden_providers.dart';
import 'core/services/foreground_tracker.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  ForegroundTrackerService.initializeIfSupported();

  final repo = createPlatformRepository();
  await repo.init();

  final container = ProviderContainer(
    overrides: [
      repositoryProvider.overrideWithValue(repo),
    ],
  );
  await KadenDataActions.hydrateAll(container);

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const KadenApp(),
    ),
  );
}
