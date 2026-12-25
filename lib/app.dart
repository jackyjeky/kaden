import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'core/models/app_settings.dart';
import 'core/providers/kaden_providers.dart';
import 'core/theme/kaden_theme.dart';
import 'features/shell/kaden_shell.dart';

class KadenApp extends ConsumerWidget {
  const KadenApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return MaterialApp(
      title: 'Kaden',
      debugShowCheckedModeBanner: false,
      theme: KadenTheme.light(),
      darkTheme: KadenTheme.dark(),
      themeMode: settings.themeMode == KadenThemeMode.light
          ? ThemeMode.light
          : ThemeMode.dark,
      home: const KadenShell(),
    );
  }
}
